// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'display_refresh_rate_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the display-rate setting: reads the snapshot once at start, watches
/// the display while the app runs, applies the stored mode, and writes a new
/// choice through the live_device service.
///
/// All platform work stays in live_device (`DisplayRefreshRateService`); this
/// controller only owns the app policy and its persisted choice.

@ProviderFor(DisplayRefreshRateController)
final displayRefreshRateProvider = DisplayRefreshRateControllerProvider._();

/// Owns the display-rate setting: reads the snapshot once at start, watches
/// the display while the app runs, applies the stored mode, and writes a new
/// choice through the live_device service.
///
/// All platform work stays in live_device (`DisplayRefreshRateService`); this
/// controller only owns the app policy and its persisted choice.
final class DisplayRefreshRateControllerProvider
    extends
        $NotifierProvider<
          DisplayRefreshRateController,
          DisplayRefreshRateState
        > {
  /// Owns the display-rate setting: reads the snapshot once at start, watches
  /// the display while the app runs, applies the stored mode, and writes a new
  /// choice through the live_device service.
  ///
  /// All platform work stays in live_device (`DisplayRefreshRateService`); this
  /// controller only owns the app policy and its persisted choice.
  DisplayRefreshRateControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'displayRefreshRateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$displayRefreshRateControllerHash();

  @$internal
  @override
  DisplayRefreshRateController create() => DisplayRefreshRateController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DisplayRefreshRateState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DisplayRefreshRateState>(value),
    );
  }
}

String _$displayRefreshRateControllerHash() =>
    r'23d87b318a1944518655cc3f9b8ccdb1b67f9ee2';

/// Owns the display-rate setting: reads the snapshot once at start, watches
/// the display while the app runs, applies the stored mode, and writes a new
/// choice through the live_device service.
///
/// All platform work stays in live_device (`DisplayRefreshRateService`); this
/// controller only owns the app policy and its persisted choice.

abstract class _$DisplayRefreshRateController
    extends $Notifier<DisplayRefreshRateState> {
  DisplayRefreshRateState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<DisplayRefreshRateState, DisplayRefreshRateState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DisplayRefreshRateState, DisplayRefreshRateState>,
              DisplayRefreshRateState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Whether a playing live room declares its video frame rate to the display
/// (the reference's `matchVideoFrameRate`, default on).
///
/// The room coordinator feeds the playing line's declared rate to
/// [DisplayRefreshRateController.setPlaybackFrameRate] only while this is on;
/// a platform that declares no frame rate leaves the selected mode alone
/// instead of inventing a rate.

@ProviderFor(MatchVideoFrameRateController)
final matchVideoFrameRateProvider = MatchVideoFrameRateControllerProvider._();

/// Whether a playing live room declares its video frame rate to the display
/// (the reference's `matchVideoFrameRate`, default on).
///
/// The room coordinator feeds the playing line's declared rate to
/// [DisplayRefreshRateController.setPlaybackFrameRate] only while this is on;
/// a platform that declares no frame rate leaves the selected mode alone
/// instead of inventing a rate.
final class MatchVideoFrameRateControllerProvider
    extends $NotifierProvider<MatchVideoFrameRateController, bool> {
  /// Whether a playing live room declares its video frame rate to the display
  /// (the reference's `matchVideoFrameRate`, default on).
  ///
  /// The room coordinator feeds the playing line's declared rate to
  /// [DisplayRefreshRateController.setPlaybackFrameRate] only while this is on;
  /// a platform that declares no frame rate leaves the selected mode alone
  /// instead of inventing a rate.
  MatchVideoFrameRateControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'matchVideoFrameRateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$matchVideoFrameRateControllerHash();

  @$internal
  @override
  MatchVideoFrameRateController create() => MatchVideoFrameRateController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$matchVideoFrameRateControllerHash() =>
    r'3e017c9293e57fc73a0289429e81134d0ead669d';

/// Whether a playing live room declares its video frame rate to the display
/// (the reference's `matchVideoFrameRate`, default on).
///
/// The room coordinator feeds the playing line's declared rate to
/// [DisplayRefreshRateController.setPlaybackFrameRate] only while this is on;
/// a platform that declares no frame rate leaves the selected mode alone
/// instead of inventing a rate.

abstract class _$MatchVideoFrameRateController extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
