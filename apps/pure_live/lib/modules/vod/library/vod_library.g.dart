// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vod_library.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The archives the viewer collected, newest first.
///
/// The shelf follows the store's change stream like the history below it:
/// a restored backup writes this key straight into the preference store,
/// and a shelf still holding its pre-restore snapshot would stamp the
/// restored list flat on the next toggle.

@ProviderFor(VodFavouritesController)
final vodFavouritesProvider = VodFavouritesControllerProvider._();

/// The archives the viewer collected, newest first.
///
/// The shelf follows the store's change stream like the history below it:
/// a restored backup writes this key straight into the preference store,
/// and a shelf still holding its pre-restore snapshot would stamp the
/// restored list flat on the next toggle.
final class VodFavouritesControllerProvider
    extends $NotifierProvider<VodFavouritesController, List<VodSavedVideo>> {
  /// The archives the viewer collected, newest first.
  ///
  /// The shelf follows the store's change stream like the history below it:
  /// a restored backup writes this key straight into the preference store,
  /// and a shelf still holding its pre-restore snapshot would stamp the
  /// restored list flat on the next toggle.
  VodFavouritesControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodFavouritesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodFavouritesControllerHash();

  @$internal
  @override
  VodFavouritesController create() => VodFavouritesController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<VodSavedVideo> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<VodSavedVideo>>(value),
    );
  }
}

String _$vodFavouritesControllerHash() =>
    r'c139cf63e343ab1d95c4cb3902532715491a880d';

/// The archives the viewer collected, newest first.
///
/// The shelf follows the store's change stream like the history below it:
/// a restored backup writes this key straight into the preference store,
/// and a shelf still holding its pre-restore snapshot would stamp the
/// restored list flat on the next toggle.

abstract class _$VodFavouritesController
    extends $Notifier<List<VodSavedVideo>> {
  List<VodSavedVideo> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<VodSavedVideo>, List<VodSavedVideo>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<VodSavedVideo>, List<VodSavedVideo>>,
              List<VodSavedVideo>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The archive history, newest first.
///
/// The player already stores a position per bvid; this notifier reads those
/// entries out of the preference store and follows the store's change
/// stream, so finishing a video or starting another updates the page without
/// a second copy of the data.

@ProviderFor(VodHistoryController)
final vodHistoryProvider = VodHistoryControllerProvider._();

/// The archive history, newest first.
///
/// The player already stores a position per bvid; this notifier reads those
/// entries out of the preference store and follows the store's change
/// stream, so finishing a video or starting another updates the page without
/// a second copy of the data.
final class VodHistoryControllerProvider
    extends $NotifierProvider<VodHistoryController, List<VodHistoryEntry>> {
  /// The archive history, newest first.
  ///
  /// The player already stores a position per bvid; this notifier reads those
  /// entries out of the preference store and follows the store's change
  /// stream, so finishing a video or starting another updates the page without
  /// a second copy of the data.
  VodHistoryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodHistoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodHistoryControllerHash();

  @$internal
  @override
  VodHistoryController create() => VodHistoryController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<VodHistoryEntry> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<VodHistoryEntry>>(value),
    );
  }
}

String _$vodHistoryControllerHash() =>
    r'0cf255739fb18099dc95b8a9dfa79972a2321fb8';

/// The archive history, newest first.
///
/// The player already stores a position per bvid; this notifier reads those
/// entries out of the preference store and follows the store's change
/// stream, so finishing a video or starting another updates the page without
/// a second copy of the data.

abstract class _$VodHistoryController extends $Notifier<List<VodHistoryEntry>> {
  List<VodHistoryEntry> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<VodHistoryEntry>, List<VodHistoryEntry>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<VodHistoryEntry>, List<VodHistoryEntry>>,
              List<VodHistoryEntry>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The seasons' checkpoints, latest first.
///
/// The season page writes one checkpoint per series on every episode open;
/// this notifier reads them out of the preference store and follows the
/// store's change stream, the same way the archive history does.

@ProviderFor(VodSeasonProgressController)
final vodSeasonProgressProvider = VodSeasonProgressControllerProvider._();

/// The seasons' checkpoints, latest first.
///
/// The season page writes one checkpoint per series on every episode open;
/// this notifier reads them out of the preference store and follows the
/// store's change stream, the same way the archive history does.
final class VodSeasonProgressControllerProvider
    extends
        $NotifierProvider<
          VodSeasonProgressController,
          List<VodSeasonProgress>
        > {
  /// The seasons' checkpoints, latest first.
  ///
  /// The season page writes one checkpoint per series on every episode open;
  /// this notifier reads them out of the preference store and follows the
  /// store's change stream, the same way the archive history does.
  VodSeasonProgressControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodSeasonProgressProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodSeasonProgressControllerHash();

  @$internal
  @override
  VodSeasonProgressController create() => VodSeasonProgressController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<VodSeasonProgress> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<VodSeasonProgress>>(value),
    );
  }
}

String _$vodSeasonProgressControllerHash() =>
    r'23e417945abfa3912cfc289df4a9a9b2fbabaf64';

/// The seasons' checkpoints, latest first.
///
/// The season page writes one checkpoint per series on every episode open;
/// this notifier reads them out of the preference store and follows the
/// store's change stream, the same way the archive history does.

abstract class _$VodSeasonProgressController
    extends $Notifier<List<VodSeasonProgress>> {
  List<VodSeasonProgress> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<List<VodSeasonProgress>, List<VodSeasonProgress>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<VodSeasonProgress>, List<VodSeasonProgress>>,
              List<VodSeasonProgress>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
