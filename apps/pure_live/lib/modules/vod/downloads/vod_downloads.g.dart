// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vod_downloads.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// How many lanes the queue runs at once.

@ProviderFor(VodDownloadSettingsController)
final vodDownloadSettingsProvider = VodDownloadSettingsControllerProvider._();

/// How many lanes the queue runs at once.
final class VodDownloadSettingsControllerProvider
    extends $NotifierProvider<VodDownloadSettingsController, int> {
  /// How many lanes the queue runs at once.
  VodDownloadSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodDownloadSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodDownloadSettingsControllerHash();

  @$internal
  @override
  VodDownloadSettingsController create() => VodDownloadSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$vodDownloadSettingsControllerHash() =>
    r'a3f5c5e57489fee2bceb58db03ced1cc626ac23d';

/// How many lanes the queue runs at once.

abstract class _$VodDownloadSettingsController extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// How many times a failed download retries itself.

@ProviderFor(VodDownloadRetryController)
final vodDownloadRetryProvider = VodDownloadRetryControllerProvider._();

/// How many times a failed download retries itself.
final class VodDownloadRetryControllerProvider
    extends $NotifierProvider<VodDownloadRetryController, int> {
  /// How many times a failed download retries itself.
  VodDownloadRetryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodDownloadRetryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodDownloadRetryControllerHash();

  @$internal
  @override
  VodDownloadRetryController create() => VodDownloadRetryController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$vodDownloadRetryControllerHash() =>
    r'b8078ef9e10f4959b781d98a556bde1af98bfe49';

/// How many times a failed download retries itself.

abstract class _$VodDownloadRetryController extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The wait between two automatic retries, in seconds.

@ProviderFor(VodDownloadRetryDelayController)
final vodDownloadRetryDelayProvider =
    VodDownloadRetryDelayControllerProvider._();

/// The wait between two automatic retries, in seconds.
final class VodDownloadRetryDelayControllerProvider
    extends $NotifierProvider<VodDownloadRetryDelayController, int> {
  /// The wait between two automatic retries, in seconds.
  VodDownloadRetryDelayControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodDownloadRetryDelayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodDownloadRetryDelayControllerHash();

  @$internal
  @override
  VodDownloadRetryDelayController create() => VodDownloadRetryDelayController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$vodDownloadRetryDelayControllerHash() =>
    r'd810589157867bac694dd156f2061c4be9173087';

/// The wait between two automatic retries, in seconds.

abstract class _$VodDownloadRetryDelayController extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The rendition a download asks the source for, read at enqueue time and
/// written on every change.

@ProviderFor(VodDownloadQualityController)
final vodDownloadQualityProvider = VodDownloadQualityControllerProvider._();

/// The rendition a download asks the source for, read at enqueue time and
/// written on every change.
final class VodDownloadQualityControllerProvider
    extends $NotifierProvider<VodDownloadQualityController, VodQualityChoice> {
  /// The rendition a download asks the source for, read at enqueue time and
  /// written on every change.
  VodDownloadQualityControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodDownloadQualityProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodDownloadQualityControllerHash();

  @$internal
  @override
  VodDownloadQualityController create() => VodDownloadQualityController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VodQualityChoice value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VodQualityChoice>(value),
    );
  }
}

String _$vodDownloadQualityControllerHash() =>
    r'fe295d652f1edddedeabaf912e74552bc27664d7';

/// The rendition a download asks the source for, read at enqueue time and
/// written on every change.

abstract class _$VodDownloadQualityController
    extends $Notifier<VodQualityChoice> {
  VodQualityChoice build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VodQualityChoice, VodQualityChoice>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VodQualityChoice, VodQualityChoice>,
              VodQualityChoice,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Whether a finished download also writes the danmaku sidecars the viewer
/// chose; on until the viewer says otherwise.

@ProviderFor(VodDownloadDanmakuController)
final vodDownloadDanmakuProvider = VodDownloadDanmakuControllerProvider._();

/// Whether a finished download also writes the danmaku sidecars the viewer
/// chose; on until the viewer says otherwise.
final class VodDownloadDanmakuControllerProvider
    extends $NotifierProvider<VodDownloadDanmakuController, bool> {
  /// Whether a finished download also writes the danmaku sidecars the viewer
  /// chose; on until the viewer says otherwise.
  VodDownloadDanmakuControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodDownloadDanmakuProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodDownloadDanmakuControllerHash();

  @$internal
  @override
  VodDownloadDanmakuController create() => VodDownloadDanmakuController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$vodDownloadDanmakuControllerHash() =>
    r'8e2dcac2b09f4c68409ff6e3abc01284e1c5656c';

/// Whether a finished download also writes the danmaku sidecars the viewer
/// chose; on until the viewer says otherwise.

abstract class _$VodDownloadDanmakuController extends $Notifier<bool> {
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

/// The station's download queue: the rows kept for the next run, and the
/// lanes that fetch them.
///
/// The address is signed and short-lived, so every run — a start, a resume,
/// a retry — resolves a fresh one through the module's client before a byte
/// moves. What was written stays in a `.part` file and the next run carries
/// on from there with a range request. When a file completes, the danmaku
/// sidecars the viewer chose are written beside it, the way the video page
/// used to do for its one-shot download.

@ProviderFor(VodDownloadsController)
final vodDownloadsProvider = VodDownloadsControllerProvider._();

/// The station's download queue: the rows kept for the next run, and the
/// lanes that fetch them.
///
/// The address is signed and short-lived, so every run — a start, a resume,
/// a retry — resolves a fresh one through the module's client before a byte
/// moves. What was written stays in a `.part` file and the next run carries
/// on from there with a range request. When a file completes, the danmaku
/// sidecars the viewer chose are written beside it, the way the video page
/// used to do for its one-shot download.
final class VodDownloadsControllerProvider
    extends $NotifierProvider<VodDownloadsController, List<VodDownloadItem>> {
  /// The station's download queue: the rows kept for the next run, and the
  /// lanes that fetch them.
  ///
  /// The address is signed and short-lived, so every run — a start, a resume,
  /// a retry — resolves a fresh one through the module's client before a byte
  /// moves. What was written stays in a `.part` file and the next run carries
  /// on from there with a range request. When a file completes, the danmaku
  /// sidecars the viewer chose are written beside it, the way the video page
  /// used to do for its one-shot download.
  VodDownloadsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodDownloadsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodDownloadsControllerHash();

  @$internal
  @override
  VodDownloadsController create() => VodDownloadsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<VodDownloadItem> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<VodDownloadItem>>(value),
    );
  }
}

String _$vodDownloadsControllerHash() =>
    r'1b583171a01dd81e66445619fdd2ff0ea7acc0b7';

/// The station's download queue: the rows kept for the next run, and the
/// lanes that fetch them.
///
/// The address is signed and short-lived, so every run — a start, a resume,
/// a retry — resolves a fresh one through the module's client before a byte
/// moves. What was written stays in a `.part` file and the next run carries
/// on from there with a range request. When a file completes, the danmaku
/// sidecars the viewer chose are written beside it, the way the video page
/// used to do for its one-shot download.

abstract class _$VodDownloadsController
    extends $Notifier<List<VodDownloadItem>> {
  List<VodDownloadItem> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<VodDownloadItem>, List<VodDownloadItem>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<VodDownloadItem>, List<VodDownloadItem>>,
              List<VodDownloadItem>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
