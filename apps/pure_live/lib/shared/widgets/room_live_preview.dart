import 'dart:async' show StreamSubscription, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_sites/live_sites.dart';
// The whole library, not a `show`: the handle's volume and mute live in an
// extension the barrel exports, and a show list that names only the handle
// leaves them out of scope.
import 'package:media_core/media_core.dart';
import 'package:media_core_live/media_core_live.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/player/teardown/player_teardown.dart' show silencePlayer;

/// A card's hover preview: the room's own live picture, played on the card
/// the cover stood in for.
///
/// The widget mounts when a pointer has rested on a card and unmounts when it
/// leaves, and its whole life is that one preview: it resolves the room's
/// plan at the lowest tier the site spells (a hover trades picture for the
/// bandwidth the real room will spend), opens a playback over the module's
/// own kernel, mutes it whatever the room's audio rules say, and releases the
/// engine the moment it is taken out of the tree. A room that turns out to
/// have nothing to play leaves the cover where it was.
final class RoomLivePreview extends ConsumerStatefulWidget {
  /// Plays [room]'s live stream for as long as this widget is mounted.
  const RoomLivePreview({required this.room, super.key});

  /// The room whose stream plays.
  final LiveRoom room;

  @override
  ConsumerState<RoomLivePreview> createState() => _RoomLivePreviewState();
}

final class _RoomLivePreviewState extends ConsumerState<RoomLivePreview> {
  LivePlaybackController? _playback;
  PlayerHandle? _handle;
  LiveIngestSession? _ingest;
  LivePlayQuality? _quality;
  StreamSubscription<PlayerHandle>? _handles;
  int _epoch = 0;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_open(widget.room));
  }

  @override
  void didUpdateWidget(RoomLivePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.room, widget.room)) unawaited(_reopen());
  }

  @override
  void dispose() {
    _epoch++;
    unawaited(_handles?.cancel() ?? Future<void>.value());
    final handle = _handle;
    _handle = null;
    if (handle != null && !handle.disposed) unawaited(silencePlayer(handle));
    unawaited(_ingest?.close() ?? Future<void>.value());
    unawaited(_playback?.dispose() ?? Future<void>.value());
    super.dispose();
  }

  /// Whether this mount is still the one whose work is wanted.
  bool _stale(int epoch) => !mounted || epoch != _epoch;

  /// Drops whatever is playing and opens the room again — the caller swapped
  /// the room under a mounted preview.
  Future<void> _reopen() async {
    final epoch = ++_epoch;
    final playback = _playback;
    final ingest = _ingest;
    final handle = _handle;
    _playback = null;
    _ingest = null;
    _handle = null;
    if (handle != null && !handle.disposed) unawaited(silencePlayer(handle));
    _failed = false;
    unawaited(_handles?.cancel() ?? Future<void>.value());
    _handles = null;
    unawaited(ingest?.close() ?? Future<void>.value());
    unawaited(playback?.dispose() ?? Future<void>.value());
    if (mounted) setState(() {});
    await _open(widget.room, epoch: epoch);
  }

  /// Resolves [room]'s plan and opens its lowest tier.
  Future<void> _open(LiveRoom room, {int? epoch}) async {
    final at = epoch ?? ++_epoch;
    try {
      final site = ref.read(sitesProvider).getById(room.ref.platform);
      final capability = site?.capability<LivePlaybackProvider>();
      if (capability == null) return _giveUp();
      final qualities = await capability
          .getQualities(room: room)
          .then((answer) => answer.fold((_) => <LivePlayQuality>[], (qualities) => qualities));
      if (_stale(at)) return;
      // The lowest tier the site spells: the preview's picture is a glance,
      // not a viewing.
      final quality = qualities.isEmpty
          ? null
          : qualities[preferredQualityIndex(qualities.map((entry) => entry.label), kPreferredResolutionChoices.last)];
      _quality = quality;
      final lines = await _resolveLines(room, quality, epoch: at);
      if (_stale(at)) return;
      if (lines.isEmpty) return _giveUp();
      final playback = createRoomPlayback(kernel: ref.read(previewKernelProvider), onLinesNeeded: _refreshLines);
      _playback = playback;
      _handles = playback.onHandleChanged.listen(
        (handle) {
          if (_stale(at) || handle.disposed) return;
          _handle = handle;
          // A preview never speaks, whatever the room's own audio rules say.
          unawaited(handle.setVolume(0));
          unawaited(handle.setMute(muted: true));
          if (mounted) setState(() {});
        },
        onError: (Object _) {
          // A dead handle stream would leave the mirror on its last frame —
          // no silence hand-off for the next engine, no repaint (the room
          // controller's own _handles subscription carries the same net; the
          // hover teardown still owns the exit either way).
        },
      );
      await playback.play(
        LiveSourceRequest(
          sources: roomSourcesOf(lines, title: room.content.title, artist: room.anchor?.name),
          title: room.content.title,
          allowEngineFallback: true,
          engineOptions: playerLightweightEngineOptions(
            hardwareDecoding: ref.read(playbackSettingsProvider).hardwareDecoding,
            tuning: ref.read(playerTuningProvider),
            proxy: ref.read(playerProxyProvider),
          ),
        ),
        // The viewer's own engine answers the hover: the preview kernel
        // carries the room kernel's registry, so the pick selects instead
        // of refusing.
        preferredBackend: ref.read(playerKernelBackendProvider).id,
      );
    } on Object {
      if (_stale(at)) return;
      // A play that throws while this mount is still current strands the
      // controller and its subscription until the hover ends — every other
      // exit tears them down, and a late engine event on the still-attached
      // subscription could repaint the preview this give-up just folded.
      unawaited(_handles?.cancel() ?? Future<void>.value());
      _handles = null;
      final handle = _handle;
      _handle = null;
      if (handle != null && !handle.disposed) unawaited(silencePlayer(handle));
      unawaited(_ingest?.close() ?? Future<void>.value());
      _ingest = null;
      unawaited(_playback?.dispose() ?? Future<void>.value());
      _playback = null;
      _giveUp();
    }
  }

  /// The site's lines for [quality], with a site-declared ingest relay in
  /// front of them (Bigo's scrambled HLS); the previous relay, if any, is
  /// closed once the new one stands. A caller mid-[_reopen] passes its
  /// [epoch]: a relay standing up for a room the preview already left is
  /// closed here instead of being assigned over the current one.
  Future<List<LivePlayLine>> _resolveLines(LiveRoom room, LivePlayQuality? quality, {int? epoch}) async {
    // The container, captured before any await: the relay can outlive this
    // preview — its per-request findProxy keeps calling back through the
    // closing handshake, after dispose has retired the element this ref
    // belongs to — and the container itself survives, so the proxy route is
    // read through it instead of the widget's ref.
    final container = ProviderScope.containerOf(context, listen: false);
    final site = ref.read(sitesProvider).getById(room.ref.platform);
    final capability = site?.capability<LivePlaybackProvider>();
    if (capability == null) return const <LivePlayLine>[];
    final answer = await capability.getLines(room: room, quality: quality);
    final lines = answer.fold((_) => <LivePlayLine>[], (lines) => lines);
    if (lines.isEmpty || site == null || site.runtimeInfo.ingest == null) return lines;
    final ingest = await startLiveIngest(
      proxyRoute: () => container.read(appProxyRouteProvider),
      site: site,
      line: lines.first,
    );
    if (ingest == null) return lines;
    // The relay standing up outlived the preview (dispose ran under the
    // await), or belongs to a room this preview already left (a reopen
    // bumped the epoch under the await): assigning it now would orphan it
    // past the teardown that already emptied _ingest — or hand the new room
    // a relay the stale call closes one line below — so close it here.
    if (!mounted || (epoch != null && epoch != _epoch)) {
      unawaited(ingest.close());
      return lines;
    }
    final previous = _ingest;
    _ingest = ingest;
    unawaited(previous?.close() ?? Future<void>.value());
    return [ingestedLine(lines.first, ingest.inputUri), ...lines.skip(1)];
  }

  /// Fresh lines for a recovery or an engine fallback: the same room, the
  /// same tier.
  Future<List<LivePlayLine>> _refreshLines() async {
    if (!mounted) return const <LivePlayLine>[];
    // The recovery's lines answer the epoch they were asked under: a reopen
    // mid-refresh must not hand the old room's relay to the assignment.
    final epoch = _epoch;
    try {
      return await _resolveLines(widget.room, _quality, epoch: epoch);
    } on Object {
      return const <LivePlayLine>[];
    }
  }

  /// Nothing to play: the cover carries the card alone again.
  void _giveUp() {
    _failed = true;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final handle = _handle;
    if (handle == null) {
      // Resolving: the cover stays under a small spinner. A room that could
      // not be opened leaves the cover alone.
      return _failed
          ? const SizedBox.shrink()
          : Center(
              // A named spinner: the resolving state is a wait the reader
              // should hear named (the buffering spinner's same label).
              child: IgnorePointer(
                child: DsSpinner(style: const DsSpinnerStyle(size: 20), semanticLabel: context.t.common.loading),
              ),
            );
    }
    // The card's tap opens the room: the preview is a picture only, never a
    // pointer's stop.
    return IgnorePointer(
      child: MediaPlayerView(
        handle: handle,
        fit: BoxFit.cover,
        backgroundColor: const Color(0x00000000),
        captureBoundary: false,
      ),
    );
  }
}
