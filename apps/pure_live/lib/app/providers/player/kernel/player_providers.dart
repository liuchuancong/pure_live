import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:live_sites/live_sites.dart';
import 'package:media_core/media_core.dart';
import 'package:media_core_better_player/media_core_better_player.dart';
import 'package:media_core_ijk_player/media_core_ijk_player.dart';
import 'package:media_core_live/media_core_live.dart';
import 'package:media_core_media_kit/media_core_media_kit.dart' hide PlayerConfiguration;
import 'package:media_core_mediasession/media_core_mediasession.dart' show mediaSessionArtUriKey, mediaSessionArtistKey;
import 'package:media_core_mpv_audio/media_core_mpv_audio.dart' show MpvAudioAdapterFactory;
import 'package:pure_live/app/providers/navigation/module/module_providers.dart'
    show SelectedModuleController, SelectedModuleControllerProvider, selectedModuleProvider;
import 'package:pure_live/app/providers/window/presentation/presentation_providers.dart'
    show presentationDriverProvider;
import 'package:pure_live/features/settings/playback/tuning/better_player_tuning.dart' show betterPlayerTuningProvider;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'player_providers.g.dart';

/// The module's player kernel: the mpv backend registered, the presentation
/// chain attached (fullscreen, window fullscreen and PiP), ready to hand a
/// controller to any page of the module on screen.
///
/// `MediaKitPlayerAdapter.ensureInitialized` runs once at boot (the app's
/// bootstrap calls [primePlayerEngine] before the first frame). The kernel
/// itself is rebuilt when the shell moves to another module: the outgoing
/// kernel is disposed with every handle it owns, so no player survives the
/// sandbox wall, and the incoming module starts a fresh one.
@Riverpod(keepAlive: true, dependencies: [SelectedModuleController])
PlayerKernel playerKernel(Ref ref) => createPlayerKernel(ref);

/// The Better Player registration carrying the kernel page's tunables.
///
/// The buffering recipe and the disk-cache switch ride the data source the
/// adapter builds for each open, so a change reaches the next video without
/// touching a running engine; the rotation value is read when the kernel is
/// built — a module switch or an app start — because the engine's own
/// player-level configuration is fixed at adapter construction.
BetterPlayerAdapterFactory betterPlayerAdapterFactory(Ref ref) {
  final tuning = ref.read(betterPlayerTuningProvider);
  return BetterPlayerAdapterFactory(
    // A custom configuration replaces the adapter's default whole, and the
    // default is what keeps the engine's own controls off — the app draws
    // its chrome over the picture, and the native bar above it read as a
    // second player. Carry the switch explicitly.
    configuration: PlayerConfiguration(
      rotation: tuning.rotation.toDouble(),
      controlsConfiguration: const PlayerControlsConfiguration(showControls: false),
    ),
    configureDataSource: (source, dataSource) => dataSource.copyWith(
      bufferingConfiguration: ref.read(betterPlayerTuningProvider).buffering.configuration,
      cacheConfiguration: ref.read(betterPlayerTuningProvider).cache ? const CacheConfiguration(useCache: true) : null,
    ),
  );
}

/// Builds one window's player kernel.
///
/// The per-window scope overrides [playerKernelProvider] with this factory so
/// two room windows never share a controller. The native engine itself is
/// primed once at boot and is safe to attach several kernels to.
PlayerKernel createPlayerKernel(Ref ref) {
  // One kernel per module: switching the shell disposes this one (its
  // `onDispose` releases every handle) and the next module builds its own.
  ref.watch(selectedModuleProvider);
  // The kernel's own background pause stops every playing handle when the app
  // leaves the foreground — including the player a system picture-in-picture
  // window (iOS) is showing. That platform keeps its own rule instead
  // (`systemPipBackgroundPauseProvider`), with the window exempt.
  final systemPip = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  final kernel = PlayerKernel(options: KernelOptions(pauseWhenBackgrounded: !systemPip))
    ..registerBackend(const MediaKitAdapterFactory().registration())
    // The music module's audio-only engine: patched libmpv with the PCM/FFT
    // taps, the typed effects chain and its own media session. Registered
    // for every platform (the hook bundles five); nothing selects it unless
    // a creator names it as its preferred backend.
    ..registerBackend(const MpvAudioAdapterFactory().registration());
  // The IJK (flv_lzc) engine only ships native mobile builds. BetterPlayer's
  // federated desktop implementations make it a second real engine beside
  // mpv there; the web build keeps mpv alone.
  if (!kIsWeb) {
    if (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS) {
      kernel.registerBackend(const FlvLzcPlayerAdapterFactory().registration());
    }
    kernel.registerBackend(betterPlayerAdapterFactory(ref).registration());
  }
  kernel.presentationDriver = ref.watch(presentationDriverProvider);
  ref.onDispose(() => unawaited(kernel.dispose()));
  return kernel;
}

/// The one-time native engine prime the boot path calls. Safe to call
/// twice; the adapter ignores repeats.
void primePlayerEngine() => MediaKitPlayerAdapter.ensureInitialized();

/// The hover previews' own player kernel: one per module, over the same
/// primed engine, deliberately kept apart from the module's room kernel.
///
/// A card's preview plays on [previewKernelProvider] rather than
/// [playerKernelProvider] for two reasons. A playing handle attaches to the
/// process's system media session, so a preview would take the smtc over
/// from what the viewer is actually listening to; this kernel opts out.
/// And the room kernel refuses a create while earlier releases are still
/// draining, so a pointer walked fast across a wall of cards could leave the
/// very player the viewer was about to open waiting on previews it never
/// watched. No pool, no recovery either: a preview that failed has a cover
/// to fall back to, and the next hover starts fresh.
@Riverpod(keepAlive: true, dependencies: [SelectedModuleController])
PlayerKernel previewKernel(Ref ref) => createPreviewKernel(ref);

/// Builds one window's preview kernel.
PlayerKernel createPreviewKernel(Ref ref) {
  // One kernel per module, the room kernel's own lifecycle: leaving the
  // module disposes it with every preview it might still hold.
  ref.watch(selectedModuleProvider);
  // The same registry the room kernel carries: a preview names the viewer's
  // own engine and the registry answers with it, so the glance plays on the
  // engine the page would open. No pool, no recovery, no media session —
  // those stay the room kernel's alone.
  final kernel =
      PlayerKernel(options: const KernelOptions(autoAttachAudio: false, enablePool: false, enableRecovery: false))
        ..registerBackend(const MediaKitAdapterFactory().registration())
        ..registerBackend(const MpvAudioAdapterFactory().registration());
  if (!kIsWeb) {
    if (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS) {
      kernel.registerBackend(const FlvLzcPlayerAdapterFactory().registration());
    }
    kernel.registerBackend(betterPlayerAdapterFactory(ref).registration());
  }
  ref.onDispose(() => unawaited(kernel.dispose()));
  return kernel;
}

/// The floating mini window's own player kernel: one for the whole app,
/// deliberately outside the module wall.
///
/// A handoff (小窗播放) has to outlive the page that handed its picture
/// over — and that page's module kernel dies the moment the shell moves to
/// another module, taking every handle it owns with it. This kernel watches
/// nothing, so it stands for as long as the app does; the floating window
/// opens its handle here, releases it when it closes, and the provider's
/// `onDispose` sweeps whatever a crash left behind. No presentation chain:
/// the mini window owns no fullscreen modes.
@Riverpod(keepAlive: true)
PlayerKernel floatingVideoKernel(Ref ref) {
  // The background rule is the module kernel's own: the picture pauses when
  // the app leaves the foreground, except where the system picture-in-picture
  // window keeps its own rule.
  final systemPip = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  final kernel = PlayerKernel(options: KernelOptions(pauseWhenBackgrounded: !systemPip))
    ..registerBackend(const MediaKitAdapterFactory().registration())
    ..registerBackend(const MpvAudioAdapterFactory().registration());
  if (!kIsWeb) {
    if (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS) {
      kernel.registerBackend(const FlvLzcPlayerAdapterFactory().registration());
    }
    kernel.registerBackend(betterPlayerAdapterFactory(ref).registration());
  }
  ref.onDispose(() => unawaited(kernel.dispose()));
  return kernel;
}

/// One live playback controller per open room: the kernel's single-slot
/// live orchestration (line × engine sweeps, watchdogs, recovery) over
/// one site's lines.
///
/// [onLinesNeeded] is the re-resolution seam: when the controller wants
/// fresh URLs (a recovery re-open, an engine fallback), it calls back and
/// the room controller asks the site again — the playback never talks to
/// a site itself.
LivePlaybackController createRoomPlayback({
  required PlayerKernel kernel,
  required Future<List<LivePlayLine>> Function() onLinesNeeded,
}) {
  return LivePlaybackController(
    kernel,
    onEngineFallbackSources: (nextEngine, current) => onLinesNeeded().then((lines) => roomSourcesLike(lines, current)),
    onRecoverySources: (current) => onLinesNeeded().then((lines) => roomSourcesLike(lines, current)),
  );
}

/// The room cover the media surfaces should show, as the sources carry it.
///
/// A fallback or a recovery rebuilds the sources from fresh lines, which know
/// nothing about the room's picture — the artwork is read back off the sources
/// that were playing so a line switch never costs the notification its image.
String? roomArtUriOf(List<PlayerSource> sources) {
  for (final source in sources) {
    final art = source.metadataValue(mediaSessionArtUriKey);
    if (art is String && art.isNotEmpty) return art;
  }
  return null;
}

/// The site's playable lines as the player's source list, in the site's
/// own order: each line's own headers ride along, its identity names the
/// line so the pool and the recovery can tell sources apart.
///
/// [title], [artist] and [artUri] are what the system media surfaces show
/// (room title, streamer name, room cover): a stream carries none of them,
/// and without a title the surfaces fall back to the URL's file name.
List<PlayerSource> roomSourcesOf(List<LivePlayLine> lines, {String? title, String? artist, String? artUri}) {
  final metadata = <String, Object?>{
    if (artUri != null && artUri.isNotEmpty) mediaSessionArtUriKey: artUri,
    if (artist != null && artist.isNotEmpty) mediaSessionArtistKey: artist,
  };
  return [
    for (final line in lines)
      if (Uri.tryParse(line.url) case final uri? when uri.host.isNotEmpty)
        PlayerSource.of(
          id: SourceId('live:${line.lineLabel ?? ''}:${line.url.hashCode}'),
          uri: uri,
          type: SourceType.live,
          protocol: SourceProtocol.fromScheme(uri.scheme),
          format: _sourceFormatOf(line, uri),
          headers: line.headers.isEmpty ? null : SourceHeaders(line.headers.toMap()),
          title: title == null || title.isEmpty ? null : title,
          metadata: metadata.isEmpty ? null : metadata,
        ),
  ];
}

/// The line's container for the engine. The URL's extension is the first
/// answer; a platform whose CDN address has none (FC2's playlist, YouTube's
/// `videoplayback`) still declared its format on the line, and that
/// declaration is what lets the selector and the engine treat it as HLS/FLV
/// rather than as an unknown blob.
SourceFormat _sourceFormatOf(LivePlayLine line, Uri uri) {
  final byUri = SourceFormat.fromUri(uri);
  if (byUri.isKnown) return byUri;
  return switch (line.format) {
    LiveStreamFormat.hls => SourceFormat.m3u8,
    LiveStreamFormat.dash => SourceFormat.mpd,
    LiveStreamFormat.flv => SourceFormat.flv,
    LiveStreamFormat.mpegts => SourceFormat.mpegTs,
    LiveStreamFormat.mp4 => SourceFormat.mp4,
    LiveStreamFormat.rtmp ||
    LiveStreamFormat.rtsp ||
    LiveStreamFormat.udp ||
    LiveStreamFormat.rtp ||
    LiveStreamFormat.webrtc ||
    LiveStreamFormat.other => SourceFormat.unknown,
  };
}

/// The sources for a line switch: fresh lines, the room's surface identity
/// (title, streamer, cover) read back off the sources that were playing.
List<PlayerSource> roomSourcesLike(List<LivePlayLine> lines, List<PlayerSource> current) {
  String? title;
  String? artist;
  for (final source in current) {
    title ??= source.hasTitle ? source.title : null;
    final value = source.metadataValue(mediaSessionArtistKey);
    if (value is String && value.isNotEmpty) artist ??= value;
  }
  return roomSourcesOf(lines, title: title, artist: artist, artUri: roomArtUriOf(current));
}

/// One room's live playback controller, keepable between rooms.
///
/// A stopped session is what the reference's "force-destroy player" off
/// state leaves behind: the next room takes it back instead of building a
/// second controller. Line recovery is delegated through [lineResolver], so a
/// reused controller asks the room that is playing now, never the room that
/// parked it.
final class RoomPlaybackSession {
  RoomPlaybackSession({required PlayerKernel kernel, required this.backendId}) {
    playback = LivePlaybackController(
      kernel,
      onEngineFallbackSources: (_, current) => lineResolver().then((lines) => roomSourcesLike(lines, current)),
      onRecoverySources: (current) => lineResolver().then((lines) => roomSourcesLike(lines, current)),
    );
  }

  /// The kernel backend the session was built for; a parked session is only
  /// reused while the viewer keeps the same engine.
  final String backendId;

  late final LivePlaybackController playback;

  /// The lines of the room that is playing now; a parked session is pointed
  /// at its new room before it is reused.
  Future<List<LivePlayLine>> Function() lineResolver = () async => const <LivePlayLine>[];

  Future<void> dispose() => playback.dispose();
}

/// The stopped live session a closed room leaves for the next one.
///
/// Holds at most one session, like the reference's `PlayerStandby`; keeping a
/// second disposes the first. Disposed with the provider tree, after which a
/// late [keep] releases its session instead of holding it.
final class RoomPlaybackStandby {
  RoomPlaybackSession? _held;
  bool _disposed = false;

  /// The parked session when it was built for [backendId]; a session built
  /// for another engine is released. Null when none fits.
  RoomPlaybackSession? take({required String backendId}) {
    final held = _held;
    if (held == null) {
      return null;
    }
    _held = null;
    if (held.backendId == backendId) {
      return held;
    }
    unawaited(held.dispose());
    return null;
  }

  /// Parks [session] for the next room.
  void keep(RoomPlaybackSession session) {
    if (_disposed) {
      unawaited(session.dispose());
      return;
    }
    final previous = _held;
    _held = session;
    if (previous != null && !identical(previous, session)) {
      unawaited(previous.dispose());
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    final held = _held;
    _held = null;
    await held?.dispose();
  }
}

/// The app's one [RoomPlaybackStandby] (one per provider scope, so tests
/// never share one).
@Riverpod(keepAlive: true, dependencies: [SelectedModuleController])
RoomPlaybackStandby roomPlaybackStandby(Ref ref) => createRoomPlaybackStandby(ref);

/// Builds one window's parked-playback slot.
RoomPlaybackStandby createRoomPlaybackStandby(Ref ref) {
  // A parked room session is this module's: leaving the module disposes it
  // with the kernel, so the next module never inherits a player.
  ref.watch(selectedModuleProvider);
  final standby = RoomPlaybackStandby();
  ref.onDispose(() => unawaited(standby.dispose()));
  return standby;
}
