// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bilimusic_playback.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// One-shot handoff from the shell's inline search bar into BiliMusicPage.

@ProviderFor(BiliMusicSearchHandoffController)
final biliMusicSearchHandoffProvider =
    BiliMusicSearchHandoffControllerProvider._();

/// One-shot handoff from the shell's inline search bar into BiliMusicPage.
final class BiliMusicSearchHandoffControllerProvider
    extends $NotifierProvider<BiliMusicSearchHandoffController, String?> {
  /// One-shot handoff from the shell's inline search bar into BiliMusicPage.
  BiliMusicSearchHandoffControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'biliMusicSearchHandoffProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$biliMusicSearchHandoffControllerHash();

  @$internal
  @override
  BiliMusicSearchHandoffController create() =>
      BiliMusicSearchHandoffController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$biliMusicSearchHandoffControllerHash() =>
    r'5a6e46f38fbc0c1617a591d4ee2dd87062c5dfec';

/// One-shot handoff from the shell's inline search bar into BiliMusicPage.

abstract class _$BiliMusicSearchHandoffController extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Per-window backend arbiter. Both engines use `AudioOwnerKind.music` on the
/// global `audioArbiterProvider`, which therefore never pauses one for the
/// other — this controller explicitly pauses whichever engine did NOT start
/// last and keeps `BiliMusicNowPlayingBar` bound to the live one.

@ProviderFor(BiliMusicActiveBackendController)
final biliMusicActiveBackendProvider =
    BiliMusicActiveBackendControllerProvider._();

/// Per-window backend arbiter. Both engines use `AudioOwnerKind.music` on the
/// global `audioArbiterProvider`, which therefore never pauses one for the
/// other — this controller explicitly pauses whichever engine did NOT start
/// last and keeps `BiliMusicNowPlayingBar` bound to the live one.
final class BiliMusicActiveBackendControllerProvider
    extends
        $NotifierProvider<BiliMusicActiveBackendController, BiliMusicBackend> {
  /// Per-window backend arbiter. Both engines use `AudioOwnerKind.music` on the
  /// global `audioArbiterProvider`, which therefore never pauses one for the
  /// other — this controller explicitly pauses whichever engine did NOT start
  /// last and keeps `BiliMusicNowPlayingBar` bound to the live one.
  BiliMusicActiveBackendControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'biliMusicActiveBackendProvider',
        isAutoDispose: false,
        dependencies: <ProviderOrFamily>[
          musicPlayerProvider,
          biliMusicPlaybackProvider,
        ],
        $allTransitiveDependencies: <ProviderOrFamily>{
          BiliMusicActiveBackendControllerProvider.$allTransitiveDependencies0,
          BiliMusicActiveBackendControllerProvider.$allTransitiveDependencies1,
          BiliMusicActiveBackendControllerProvider.$allTransitiveDependencies2,
          BiliMusicActiveBackendControllerProvider.$allTransitiveDependencies3,
          BiliMusicActiveBackendControllerProvider.$allTransitiveDependencies4,
        },
      );

  static final $allTransitiveDependencies0 = musicPlayerProvider;
  static final $allTransitiveDependencies1 =
      MusicPlayerControllerProvider.$allTransitiveDependencies0;
  static final $allTransitiveDependencies2 =
      MusicPlayerControllerProvider.$allTransitiveDependencies1;
  static final $allTransitiveDependencies3 =
      MusicPlayerControllerProvider.$allTransitiveDependencies2;
  static final $allTransitiveDependencies4 = biliMusicPlaybackProvider;

  @override
  String debugGetCreateSourceHash() => _$biliMusicActiveBackendControllerHash();

  @$internal
  @override
  BiliMusicActiveBackendController create() =>
      BiliMusicActiveBackendController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BiliMusicBackend value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BiliMusicBackend>(value),
    );
  }
}

String _$biliMusicActiveBackendControllerHash() =>
    r'e40aedc4ecc7bd70607814d55565cb5ec9ddf871';

/// Per-window backend arbiter. Both engines use `AudioOwnerKind.music` on the
/// global `audioArbiterProvider`, which therefore never pauses one for the
/// other — this controller explicitly pauses whichever engine did NOT start
/// last and keeps `BiliMusicNowPlayingBar` bound to the live one.

abstract class _$BiliMusicActiveBackendController
    extends $Notifier<BiliMusicBackend> {
  BiliMusicBackend build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<BiliMusicBackend, BiliMusicBackend>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<BiliMusicBackend, BiliMusicBackend>,
              BiliMusicBackend,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Drives the BiliMusic engine: one kernel handle over an audio stream, a
/// queue that walks itself without repeating in shuffle, the sound-effect
/// chain (this module's own, or the Music module's when 跟随 is on), the
/// quality ladder the settings name, the speed and its pitch rule, the
/// sleep timer, and the lyric sheet — the archive's subtitles, LRCLIB
/// behind them — plus the offline rule: a downloaded file plays before the
/// network is asked.

@ProviderFor(BiliMusicPlaybackController)
final biliMusicPlaybackProvider = BiliMusicPlaybackControllerProvider._();

/// Drives the BiliMusic engine: one kernel handle over an audio stream, a
/// queue that walks itself without repeating in shuffle, the sound-effect
/// chain (this module's own, or the Music module's when 跟随 is on), the
/// quality ladder the settings name, the speed and its pitch rule, the
/// sleep timer, and the lyric sheet — the archive's subtitles, LRCLIB
/// behind them — plus the offline rule: a downloaded file plays before the
/// network is asked.
final class BiliMusicPlaybackControllerProvider
    extends $NotifierProvider<BiliMusicPlaybackController, BiliMusicPlayback> {
  /// Drives the BiliMusic engine: one kernel handle over an audio stream, a
  /// queue that walks itself without repeating in shuffle, the sound-effect
  /// chain (this module's own, or the Music module's when 跟随 is on), the
  /// quality ladder the settings name, the speed and its pitch rule, the
  /// sleep timer, and the lyric sheet — the archive's subtitles, LRCLIB
  /// behind them — plus the offline rule: a downloaded file plays before the
  /// network is asked.
  BiliMusicPlaybackControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'biliMusicPlaybackProvider',
        isAutoDispose: false,
        dependencies: <ProviderOrFamily>[playerKernelProvider],
        $allTransitiveDependencies: <ProviderOrFamily>[
          BiliMusicPlaybackControllerProvider.$allTransitiveDependencies0,
          BiliMusicPlaybackControllerProvider.$allTransitiveDependencies1,
          BiliMusicPlaybackControllerProvider.$allTransitiveDependencies2,
        ],
      );

  static final $allTransitiveDependencies0 = playerKernelProvider;
  static final $allTransitiveDependencies1 =
      PlayerKernelProvider.$allTransitiveDependencies0;
  static final $allTransitiveDependencies2 =
      PlayerKernelProvider.$allTransitiveDependencies1;

  @override
  String debugGetCreateSourceHash() => _$biliMusicPlaybackControllerHash();

  @$internal
  @override
  BiliMusicPlaybackController create() => BiliMusicPlaybackController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BiliMusicPlayback value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BiliMusicPlayback>(value),
    );
  }
}

String _$biliMusicPlaybackControllerHash() =>
    r'877f1134aff3c421d7f78df8b2dd5ed954a8d61f';

/// Drives the BiliMusic engine: one kernel handle over an audio stream, a
/// queue that walks itself without repeating in shuffle, the sound-effect
/// chain (this module's own, or the Music module's when 跟随 is on), the
/// quality ladder the settings name, the speed and its pitch rule, the
/// sleep timer, and the lyric sheet — the archive's subtitles, LRCLIB
/// behind them — plus the offline rule: a downloaded file plays before the
/// network is asked.

abstract class _$BiliMusicPlaybackController
    extends $Notifier<BiliMusicPlayback> {
  BiliMusicPlayback build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<BiliMusicPlayback, BiliMusicPlayback>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<BiliMusicPlayback, BiliMusicPlayback>,
              BiliMusicPlayback,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
