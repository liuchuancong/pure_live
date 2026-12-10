// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'huya_downloads.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(huyaVideoDetailResolver)
final huyaVideoDetailResolverProvider = HuyaVideoDetailResolverProvider._();

final class HuyaVideoDetailResolverProvider
    extends
        $FunctionalProvider<
          HuyaVideoDetailResolver,
          HuyaVideoDetailResolver,
          HuyaVideoDetailResolver
        >
    with $Provider<HuyaVideoDetailResolver> {
  HuyaVideoDetailResolverProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'huyaVideoDetailResolverProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$huyaVideoDetailResolverHash();

  @$internal
  @override
  $ProviderElement<HuyaVideoDetailResolver> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  HuyaVideoDetailResolver create(Ref ref) {
    return huyaVideoDetailResolver(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HuyaVideoDetailResolver value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HuyaVideoDetailResolver>(value),
    );
  }
}

String _$huyaVideoDetailResolverHash() =>
    r'9c4c853fe5dbddc05c2cf3227abed8e4b9cbc689';

/// The station's video download queue.
///
/// The address is signed and short-lived, so every run — a start, a resume,
/// a retry — resolves a fresh one through the station's own API before a
/// byte moves. What was written stays in a `.part` file and the next run
/// carries on from there with a range request. One lane at a time: the
/// videos are whole files, and interleaving them buys nothing.

@ProviderFor(HuyaDownloadsController)
final huyaDownloadsProvider = HuyaDownloadsControllerProvider._();

/// The station's video download queue.
///
/// The address is signed and short-lived, so every run — a start, a resume,
/// a retry — resolves a fresh one through the station's own API before a
/// byte moves. What was written stays in a `.part` file and the next run
/// carries on from there with a range request. One lane at a time: the
/// videos are whole files, and interleaving them buys nothing.
final class HuyaDownloadsControllerProvider
    extends $NotifierProvider<HuyaDownloadsController, List<HuyaDownloadItem>> {
  /// The station's video download queue.
  ///
  /// The address is signed and short-lived, so every run — a start, a resume,
  /// a retry — resolves a fresh one through the station's own API before a
  /// byte moves. What was written stays in a `.part` file and the next run
  /// carries on from there with a range request. One lane at a time: the
  /// videos are whole files, and interleaving them buys nothing.
  HuyaDownloadsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'huyaDownloadsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$huyaDownloadsControllerHash();

  @$internal
  @override
  HuyaDownloadsController create() => HuyaDownloadsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<HuyaDownloadItem> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<HuyaDownloadItem>>(value),
    );
  }
}

String _$huyaDownloadsControllerHash() =>
    r'df28fd336fd6389c80c097d01c65ecd7c743bd76';

/// The station's video download queue.
///
/// The address is signed and short-lived, so every run — a start, a resume,
/// a retry — resolves a fresh one through the station's own API before a
/// byte moves. What was written stays in a `.part` file and the next run
/// carries on from there with a range request. One lane at a time: the
/// videos are whole files, and interleaving them buys nothing.

abstract class _$HuyaDownloadsController
    extends $Notifier<List<HuyaDownloadItem>> {
  List<HuyaDownloadItem> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<List<HuyaDownloadItem>, List<HuyaDownloadItem>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<HuyaDownloadItem>, List<HuyaDownloadItem>>,
              List<HuyaDownloadItem>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
