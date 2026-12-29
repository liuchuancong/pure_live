import 'dart:async' show StreamSubscription, Timer, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_iptv/live_iptv.dart' show IptvChannel;
import 'package:media_core/media_core.dart';
import 'package:media_core_live/media_core_live.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/iptv/user_agent/iptv_user_agent.dart'
    show iptvHeadersWithUserAgent, iptvUserAgentProvider;
import 'package:pure_live/shared/player/teardown/player_teardown.dart' show silencePlayer;

/// A channel row's hover preview: resting on the row half a second floats a
/// small window under it playing the channel itself, muted, and leaving the
/// row takes it back. The browser is a table of names — there is no cover to
/// play on — so the glance hangs off the row instead.
final class IptvChannelHoverPreview extends ConsumerStatefulWidget {
  /// Floats [channel]'s stream beside [child] while the pointer rests.
  const IptvChannelHoverPreview({required this.channel, required this.child, super.key});

  /// The channel whose stream plays.
  final IptvChannel channel;

  /// The row content the preview hangs from.
  final Widget child;

  @override
  ConsumerState<IptvChannelHoverPreview> createState() => _IptvChannelHoverPreviewState();
}

class _IptvChannelHoverPreviewState extends ConsumerState<IptvChannelHoverPreview> with RouteAware {
  final DsOverlayController _controller = DsOverlayController();

  /// The dwell between arriving and floating: a walk down the table must not
  /// open a stream under every row the pointer crosses.
  static const Duration _dwellBefore = Duration(milliseconds: 500);

  /// The window's route observer, read once and kept so [dispose] can detach
  /// without reaching for the already-dead ref.
  RouteObserver<ModalRoute<void>>? _routeObserver;

  Timer? _dwell;
  bool _pointerInside = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The glance lives under its row's route. A page pushed over the list —
    // the play page a press on this very row opens — covers it, and a stream
    // the viewer cannot see is a connection the channel's relay is paying
    // for twice: the play page dials the same address a moment later, and
    // single-upstream relays answer the pair by cutting both. Ending the
    // glance the moment its route is covered keeps the duplicate from ever
    // standing.
    _routeObserver ??= ref.read(routeObserverProvider);
    final route = ModalRoute.of(context);
    if (route != null) _routeObserver!.subscribe(this, route);
  }

  @override
  void didPushNext() {
    // A route arrived above this row's page: the glance is invisible, end it.
    _dwell?.cancel();
    _dwell = null;
    _pointerInside = false;
    if (_controller.isOpen) _controller.close();
  }

  void _enter() {
    _pointerInside = true;
    _dwell ??= Timer(_dwellBefore, () {
      _dwell = null;
      if (_pointerInside && mounted) _controller.open();
    });
  }

  void _exit() {
    // The tracker walks the lost region's exit after dispose: a dead state
    // must not reach the overlay controller.
    if (!mounted) return;
    _pointerInside = false;
    _dwell?.cancel();
    _dwell = null;
    if (_controller.isOpen) _controller.close();
  }

  @override
  void dispose() {
    _routeObserver?.unsubscribe(this);
    _dwell?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DsPopover(
      controller: _controller,
      // Under the row, centred on it — never beside it: the rows fill the
      // page's width, so neither side has the window's 320 to give, and an
      // anchored layer with no room on its side is squeezed into what there
      // is (a thumb-wide sliver over the navigation rail). Below the row the
      // layer has the list's height to sit in, and near the window's foot it
      // flips above the row.
      align: DsAlign.center,
      contentBuilder: (context) => SizedBox(
        width: 320,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(DsTheme.of(context).radii.card),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: IptvChannelPreviewVideo(channel: widget.channel),
          ),
        ),
      ),
      child: MouseRegion(onEnter: (_) => _enter(), onExit: (_) => _exit(), child: widget.child),
    );
  }
}

/// The floating window's inside: the channel's own stream, played muted on
/// the app's preview kernel for as long as this widget is mounted. The
/// playlist line's addresses play directly — no plan to resolve — so the
/// lines travel together and the sweep walks them on a dead one. The engine
/// hunt stays off, though (the play request's own note below): the glance
/// takes the first address or ends, where the channel's page would keep
/// walking.
final class IptvChannelPreviewVideo extends ConsumerStatefulWidget {
  /// Plays [channel] muted.
  const IptvChannelPreviewVideo({required this.channel, super.key});

  /// The channel whose stream plays.
  final IptvChannel channel;

  @override
  ConsumerState<IptvChannelPreviewVideo> createState() => _IptvChannelPreviewVideoState();
}

final class _IptvChannelPreviewVideoState extends ConsumerState<IptvChannelPreviewVideo> {
  LivePlaybackController? _playback;
  PlayerHandle? _handle;
  StreamSubscription<PlayerHandle>? _handles;
  StreamSubscription<PlayerFailure>? _errors;
  int _epoch = 0;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_open());
  }

  @override
  void dispose() {
    _epoch++;
    unawaited(_handles?.cancel() ?? Future<void>.value());
    _handles = null;
    unawaited(_errors?.cancel() ?? Future<void>.value());
    _errors = null;
    // The last handle speaks until its controller's disposal reaches it:
    // silencing it here keeps the unmount gap quiet.
    final handle = _handle;
    _handle = null;
    if (handle != null && !handle.disposed) unawaited(silencePlayer(handle));
    final playback = _playback;
    _playback = null;
    unawaited(playback?.dispose() ?? Future<void>.value());
    super.dispose();
  }

  /// Mutes a fresh glance handle before its first frame: a refused audio
  /// preference is not a preview failure (the play page's _applyAudio rule),
  /// and a gone handle has nothing to silence.
  Future<void> _silence(PlayerHandle handle) async {
    try {
      await handle.setVolume(0);
      await handle.setMute(muted: true);
    } on Object {
      // The glance never speaks either way.
    }
  }

  Future<void> _open() async {
    final epoch = ++_epoch;
    final channel = widget.channel;
    final urls = <String>[
      if (channel.entry.url.trim().isNotEmpty) channel.entry.url.trim(),
      for (final alternative in channel.entry.alternatives)
        if (alternative.trim().isNotEmpty) alternative.trim(),
    ];
    if (urls.isEmpty) {
      setState(() => _failed = true);
      return;
    }
    // The playlist line's own User-Agent wins; otherwise the viewer's custom
    // one is sent, matching what the channel's own player sends.
    final playbackHeaders = iptvHeadersWithUserAgent(channel.entry.headers.asMap(), ref.read(iptvUserAgentProvider));
    final headers = playbackHeaders.isEmpty ? null : SourceHeaders(playbackHeaders);
    final sources = [
      for (final (index, url) in urls.indexed)
        PlayerSource.of(
          id: SourceId('iptv-preview:${channel.id}:$index'),
          uri: Uri.parse(url),
          type: SourceType.live,
          protocol: SourceProtocol.fromScheme(Uri.parse(url).scheme),
          format: SourceFormat.fromUri(Uri.parse(url)),
          headers: headers,
          title: channel.entry.name,
        ),
    ];
    final playback = _playback ??= LivePlaybackController(ref.read(previewKernelProvider));
    _errors = playback.onError.listen(
      (_) {
        if (!mounted || epoch != _epoch) return;
        if (_handle == null) setState(() => _failed = true);
      },
      onError: (Object _) {
        // A dead failure stream would retire the glance's honest failed word
        // for the rest of the hover (the handle stream's rule below); the
        // next open rebinds.
      },
    );
    _handles = playback.onHandleChanged.listen(
      (handle) {
        if (epoch != _epoch || handle.disposed) return;
        // Muted before the open below lets a frame play: the preview never
        // speaks, whatever the channel carries. The mute runs ahead of the
        // mounted guard — a handle landing while the pane unmounts must not
        // speak in the gap before its controller's disposal lands.
        unawaited(_silence(handle));
        if (!mounted) return;
        setState(() => _handle = handle);
      },
      onError: (Object _) {
        // A dead handle stream would pin the glance on its last frame — the
        // engine's failure voice above still owns the honest failed state
        // (the pip mirror's rule; the hover teardown owns the exit either
        // way).
      },
    );
    try {
      await playback.play(
        LiveSourceRequest(
          sources: sources,
          title: channel.entry.name,
          // The preview is a glance, not a hunt: the first address plays
          // or the glance ends. A full engine sweep behind a resting
          // pointer raced the main picture for its decoder, and the
          // switching that followed paid for both.
          allowEngineFallback: false,
          engineOptions: playerStoredEngineOptions(
            hardwareDecoding: ref.read(playbackSettingsProvider).hardwareDecoding,
            tuning: ref.read(playerTuningProvider),
            proxy: ref.read(playerProxyProvider),
            preset: ref.read(modulePlayerPresetsProvider)[PlayerModuleScope.iptv],
          ),
        ),
        // The viewer's own engine answers the glance: the preview kernel
        // carries the room kernel's registry, so the pick selects instead
        // of refusing.
        preferredBackend: ref.read(playerKernelBackendProvider).id,
      );
    } on Object {
      if (!mounted || epoch != _epoch) return;
      if (_handle == null) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final handle = _handle;
    if (handle == null) {
      // A failed glance says so instead of leaving the held-open frame blank:
      // the popover keeps its 16:9 box until the pointer leaves either way.
      final colors = DsTheme.colorsOf(context);
      return _failed
          ? Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s4,
                children: [
                  DsIcon(DsIcons.cloudOff, size: 14, color: colors.textMuted),
                  Flexible(
                    child: Text(
                      context.t.iptv.playerOpenFailed,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DsTheme.of(context).typography.caption.copyWith(color: colors.textMuted),
                    ),
                  ),
                ],
              ),
            )
          : const Center(
              child: IgnorePointer(child: DsSpinner(style: DsSpinnerStyle(size: 20))),
            );
    }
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
