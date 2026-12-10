// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hongguo_downloads.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// How many lanes the queue runs at once.

@ProviderFor(HongguoDownloadSettingsController)
final hongguoDownloadSettingsProvider =
    HongguoDownloadSettingsControllerProvider._();

/// How many lanes the queue runs at once.
final class HongguoDownloadSettingsControllerProvider
    extends $NotifierProvider<HongguoDownloadSettingsController, int> {
  /// How many lanes the queue runs at once.
  HongguoDownloadSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoDownloadSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() =>
      _$hongguoDownloadSettingsControllerHash();

  @$internal
  @override
  HongguoDownloadSettingsController create() =>
      HongguoDownloadSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$hongguoDownloadSettingsControllerHash() =>
    r'956ace03cf9051219324ecdb735d13383f41068b';

/// How many lanes the queue runs at once.

abstract class _$HongguoDownloadSettingsController extends $Notifier<int> {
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

@ProviderFor(HongguoDownloadRetryController)
final hongguoDownloadRetryProvider = HongguoDownloadRetryControllerProvider._();

/// How many times a failed download retries itself.
final class HongguoDownloadRetryControllerProvider
    extends $NotifierProvider<HongguoDownloadRetryController, int> {
  /// How many times a failed download retries itself.
  HongguoDownloadRetryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoDownloadRetryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoDownloadRetryControllerHash();

  @$internal
  @override
  HongguoDownloadRetryController create() => HongguoDownloadRetryController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$hongguoDownloadRetryControllerHash() =>
    r'c1be3699bb6974603ea09ee94f4b57002e7d0c35';

/// How many times a failed download retries itself.

abstract class _$HongguoDownloadRetryController extends $Notifier<int> {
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

@ProviderFor(HongguoDownloadRetryDelayController)
final hongguoDownloadRetryDelayProvider =
    HongguoDownloadRetryDelayControllerProvider._();

/// The wait between two automatic retries, in seconds.
final class HongguoDownloadRetryDelayControllerProvider
    extends $NotifierProvider<HongguoDownloadRetryDelayController, int> {
  /// The wait between two automatic retries, in seconds.
  HongguoDownloadRetryDelayControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoDownloadRetryDelayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() =>
      _$hongguoDownloadRetryDelayControllerHash();

  @$internal
  @override
  HongguoDownloadRetryDelayController create() =>
      HongguoDownloadRetryDelayController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$hongguoDownloadRetryDelayControllerHash() =>
    r'bf92cd73134838dd9e46e44652b38875797d1b48';

/// The wait between two automatic retries, in seconds.

abstract class _$HongguoDownloadRetryDelayController extends $Notifier<int> {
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

/// The rendition tier a download picks, its own choice so the viewer can
/// save a series in a different tier than they watch it in.

@ProviderFor(HongguoDownloadQualityController)
final hongguoDownloadQualityProvider =
    HongguoDownloadQualityControllerProvider._();

/// The rendition tier a download picks, its own choice so the viewer can
/// save a series in a different tier than they watch it in.
final class HongguoDownloadQualityControllerProvider
    extends
        $NotifierProvider<
          HongguoDownloadQualityController,
          HongguoQualityChoice
        > {
  /// The rendition tier a download picks, its own choice so the viewer can
  /// save a series in a different tier than they watch it in.
  HongguoDownloadQualityControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoDownloadQualityProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoDownloadQualityControllerHash();

  @$internal
  @override
  HongguoDownloadQualityController create() =>
      HongguoDownloadQualityController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoQualityChoice value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoQualityChoice>(value),
    );
  }
}

String _$hongguoDownloadQualityControllerHash() =>
    r'b37a1ec94d8b63182bd41b3d84397fadc1ac815f';

/// The rendition tier a download picks, its own choice so the viewer can
/// save a series in a different tier than they watch it in.

abstract class _$HongguoDownloadQualityController
    extends $Notifier<HongguoQualityChoice> {
  HongguoQualityChoice build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HongguoQualityChoice, HongguoQualityChoice>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HongguoQualityChoice, HongguoQualityChoice>,
              HongguoQualityChoice,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The download queue's own decrypting proxy — the player's is separate, so
/// a closed player page never pulls a download's stream out from under it.

@ProviderFor(hongguoDownloadProxy)
final hongguoDownloadProxyProvider = HongguoDownloadProxyProvider._();

/// The download queue's own decrypting proxy — the player's is separate, so
/// a closed player page never pulls a download's stream out from under it.

final class HongguoDownloadProxyProvider
    extends
        $FunctionalProvider<
          HongguoStreamProxy,
          HongguoStreamProxy,
          HongguoStreamProxy
        >
    with $Provider<HongguoStreamProxy> {
  /// The download queue's own decrypting proxy — the player's is separate, so
  /// a closed player page never pulls a download's stream out from under it.
  HongguoDownloadProxyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoDownloadProxyProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoDownloadProxyHash();

  @$internal
  @override
  $ProviderElement<HongguoStreamProxy> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  HongguoStreamProxy create(Ref ref) {
    return hongguoDownloadProxy(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoStreamProxy value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoStreamProxy>(value),
    );
  }
}

String _$hongguoDownloadProxyHash() =>
    r'cd20ecd96c152e4e74bab91f3ab0f538bafff40d';

/// The station's download queue: the rows kept for the next run, and the
/// lanes that fetch them.
///
/// Every run — a start, a resume, a retry — asks the platform's ladder again
/// and registers the picked rendition on the queue's own proxy, because the
/// CDN's addresses are short-lived. The proxy answers plain mp4 in at most
/// eight mebibytes a response, so the run keeps asking with a range for what
/// is left until the file is whole. What was written stays in a `.part` file
/// and the next run carries on from there.

@ProviderFor(HongguoDownloadsController)
final hongguoDownloadsProvider = HongguoDownloadsControllerProvider._();

/// The station's download queue: the rows kept for the next run, and the
/// lanes that fetch them.
///
/// Every run — a start, a resume, a retry — asks the platform's ladder again
/// and registers the picked rendition on the queue's own proxy, because the
/// CDN's addresses are short-lived. The proxy answers plain mp4 in at most
/// eight mebibytes a response, so the run keeps asking with a range for what
/// is left until the file is whole. What was written stays in a `.part` file
/// and the next run carries on from there.
final class HongguoDownloadsControllerProvider
    extends
        $NotifierProvider<
          HongguoDownloadsController,
          List<HongguoDownloadItem>
        > {
  /// The station's download queue: the rows kept for the next run, and the
  /// lanes that fetch them.
  ///
  /// Every run — a start, a resume, a retry — asks the platform's ladder again
  /// and registers the picked rendition on the queue's own proxy, because the
  /// CDN's addresses are short-lived. The proxy answers plain mp4 in at most
  /// eight mebibytes a response, so the run keeps asking with a range for what
  /// is left until the file is whole. What was written stays in a `.part` file
  /// and the next run carries on from there.
  HongguoDownloadsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoDownloadsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoDownloadsControllerHash();

  @$internal
  @override
  HongguoDownloadsController create() => HongguoDownloadsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<HongguoDownloadItem> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<HongguoDownloadItem>>(value),
    );
  }
}

String _$hongguoDownloadsControllerHash() =>
    r'd66015df044c1bcb29672c38dee014a1a92a5700';

/// The station's download queue: the rows kept for the next run, and the
/// lanes that fetch them.
///
/// Every run — a start, a resume, a retry — asks the platform's ladder again
/// and registers the picked rendition on the queue's own proxy, because the
/// CDN's addresses are short-lived. The proxy answers plain mp4 in at most
/// eight mebibytes a response, so the run keeps asking with a range for what
/// is left until the file is whole. What was written stays in a `.part` file
/// and the next run carries on from there.

abstract class _$HongguoDownloadsController
    extends $Notifier<List<HongguoDownloadItem>> {
  List<HongguoDownloadItem> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<List<HongguoDownloadItem>, List<HongguoDownloadItem>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<HongguoDownloadItem>, List<HongguoDownloadItem>>,
              List<HongguoDownloadItem>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
