// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vod_watch_tab.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The rail floor the viewer last stood on in one archive, kept for the
/// session alone: the page rebuilds on every part switch, and a rail that was
/// on the parts should not jump back to the first floor for it. Another
/// archive starts over. Nothing here outlives the app — it is never written
/// to disk.

@ProviderFor(VodWatchTabMemory)
final vodWatchTabMemoryProvider = VodWatchTabMemoryProvider._();

/// The rail floor the viewer last stood on in one archive, kept for the
/// session alone: the page rebuilds on every part switch, and a rail that was
/// on the parts should not jump back to the first floor for it. Another
/// archive starts over. Nothing here outlives the app — it is never written
/// to disk.
final class VodWatchTabMemoryProvider
    extends
        $NotifierProvider<
          VodWatchTabMemory,
          ({String bvid, VodWatchTab tab})?
        > {
  /// The rail floor the viewer last stood on in one archive, kept for the
  /// session alone: the page rebuilds on every part switch, and a rail that was
  /// on the parts should not jump back to the first floor for it. Another
  /// archive starts over. Nothing here outlives the app — it is never written
  /// to disk.
  VodWatchTabMemoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodWatchTabMemoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodWatchTabMemoryHash();

  @$internal
  @override
  VodWatchTabMemory create() => VodWatchTabMemory();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(({String bvid, VodWatchTab tab})? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<({String bvid, VodWatchTab tab})?>(
        value,
      ),
    );
  }
}

String _$vodWatchTabMemoryHash() => r'd3d9ccbac2f5f54a48ecc5b3a498301f72a28b40';

/// The rail floor the viewer last stood on in one archive, kept for the
/// session alone: the page rebuilds on every part switch, and a rail that was
/// on the parts should not jump back to the first floor for it. Another
/// archive starts over. Nothing here outlives the app — it is never written
/// to disk.

abstract class _$VodWatchTabMemory
    extends $Notifier<({String bvid, VodWatchTab tab})?> {
  ({String bvid, VodWatchTab tab})? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              ({String bvid, VodWatchTab tab})?,
              ({String bvid, VodWatchTab tab})?
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                ({String bvid, VodWatchTab tab})?,
                ({String bvid, VodWatchTab tab})?
              >,
              ({String bvid, VodWatchTab tab})?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
