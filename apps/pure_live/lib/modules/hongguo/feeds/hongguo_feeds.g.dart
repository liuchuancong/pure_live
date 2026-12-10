// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hongguo_feeds.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The browse feeds, one per shelf, straight from the official landpage:
/// the first page carries the selector panel, later pages ride the cursor.
/// A changed selection resets the feed; a shelf's newer ask always wins.

@ProviderFor(HongguoBrowseController)
final hongguoBrowseProvider = HongguoBrowseControllerProvider._();

/// The browse feeds, one per shelf, straight from the official landpage:
/// the first page carries the selector panel, later pages ride the cursor.
/// A changed selection resets the feed; a shelf's newer ask always wins.
final class HongguoBrowseControllerProvider
    extends
        $NotifierProvider<
          HongguoBrowseController,
          Map<String, HongguoBrowseFeed>
        > {
  /// The browse feeds, one per shelf, straight from the official landpage:
  /// the first page carries the selector panel, later pages ride the cursor.
  /// A changed selection resets the feed; a shelf's newer ask always wins.
  HongguoBrowseControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoBrowseProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoBrowseControllerHash();

  @$internal
  @override
  HongguoBrowseController create() => HongguoBrowseController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, HongguoBrowseFeed> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, HongguoBrowseFeed>>(
        value,
      ),
    );
  }
}

String _$hongguoBrowseControllerHash() =>
    r'dee0e19e447602c04811a2f3acef433a591e5434';

/// The browse feeds, one per shelf, straight from the official landpage:
/// the first page carries the selector panel, later pages ride the cursor.
/// A changed selection resets the feed; a shelf's newer ask always wins.

abstract class _$HongguoBrowseController
    extends $Notifier<Map<String, HongguoBrowseFeed>> {
  Map<String, HongguoBrowseFeed> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              Map<String, HongguoBrowseFeed>,
              Map<String, HongguoBrowseFeed>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                Map<String, HongguoBrowseFeed>,
                Map<String, HongguoBrowseFeed>
              >,
              Map<String, HongguoBrowseFeed>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The newest-arrivals feed per shelf, the browse feed with the time sort
/// pinned.

@ProviderFor(HongguoLatestController)
final hongguoLatestProvider = HongguoLatestControllerProvider._();

/// The newest-arrivals feed per shelf, the browse feed with the time sort
/// pinned.
final class HongguoLatestControllerProvider
    extends
        $NotifierProvider<
          HongguoLatestController,
          Map<String, HongguoLatestFeed>
        > {
  /// The newest-arrivals feed per shelf, the browse feed with the time sort
  /// pinned.
  HongguoLatestControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoLatestProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoLatestControllerHash();

  @$internal
  @override
  HongguoLatestController create() => HongguoLatestController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, HongguoLatestFeed> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, HongguoLatestFeed>>(
        value,
      ),
    );
  }
}

String _$hongguoLatestControllerHash() =>
    r'bb90cc776af1032406ad8a0092e437267ece6582';

/// The newest-arrivals feed per shelf, the browse feed with the time sort
/// pinned.

abstract class _$HongguoLatestController
    extends $Notifier<Map<String, HongguoLatestFeed>> {
  Map<String, HongguoLatestFeed> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              Map<String, HongguoLatestFeed>,
              Map<String, HongguoLatestFeed>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                Map<String, HongguoLatestFeed>,
                Map<String, HongguoLatestFeed>
              >,
              Map<String, HongguoLatestFeed>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The website's four boards, each held as a whole-list session snapshot.
/// A board read is one call at a time; a stale board shows its rows and
/// renews behind them, and only an explicit refresh forces a new read.

@ProviderFor(HongguoRankController)
final hongguoRankProvider = HongguoRankControllerProvider._();

/// The website's four boards, each held as a whole-list session snapshot.
/// A board read is one call at a time; a stale board shows its rows and
/// renews behind them, and only an explicit refresh forces a new read.
final class HongguoRankControllerProvider
    extends
        $NotifierProvider<HongguoRankController, Map<String, HongguoRankFeed>> {
  /// The website's four boards, each held as a whole-list session snapshot.
  /// A board read is one call at a time; a stale board shows its rows and
  /// renews behind them, and only an explicit refresh forces a new read.
  HongguoRankControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoRankProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoRankControllerHash();

  @$internal
  @override
  HongguoRankController create() => HongguoRankController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, HongguoRankFeed> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, HongguoRankFeed>>(value),
    );
  }
}

String _$hongguoRankControllerHash() =>
    r'6caa2faff186a99c35e5f35c0dd154f4e116f6f2';

/// The website's four boards, each held as a whole-list session snapshot.
/// A board read is one call at a time; a stale board shows its rows and
/// renews behind them, and only an explicit refresh forces a new read.

abstract class _$HongguoRankController
    extends $Notifier<Map<String, HongguoRankFeed>> {
  Map<String, HongguoRankFeed> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<Map<String, HongguoRankFeed>, Map<String, HongguoRankFeed>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                Map<String, HongguoRankFeed>,
                Map<String, HongguoRankFeed>
              >,
              Map<String, HongguoRankFeed>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The station's search: the app's own endpoint (the richer one), paged by
/// the tab's cursor; the website's page answers that query's pages whenever
/// the app endpoint cannot. Suggestions ride the platform's word list once the
/// typing pauses, and a newer query always wins.

@ProviderFor(HongguoSearchController)
final hongguoSearchProvider = HongguoSearchControllerProvider._();

/// The station's search: the app's own endpoint (the richer one), paged by
/// the tab's cursor; the website's page answers that query's pages whenever
/// the app endpoint cannot. Suggestions ride the platform's word list once the
/// typing pauses, and a newer query always wins.
final class HongguoSearchControllerProvider
    extends $NotifierProvider<HongguoSearchController, HongguoSearchState> {
  /// The station's search: the app's own endpoint (the richer one), paged by
  /// the tab's cursor; the website's page answers that query's pages whenever
  /// the app endpoint cannot. Suggestions ride the platform's word list once the
  /// typing pauses, and a newer query always wins.
  HongguoSearchControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoSearchProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoSearchControllerHash();

  @$internal
  @override
  HongguoSearchController create() => HongguoSearchController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoSearchState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoSearchState>(value),
    );
  }
}

String _$hongguoSearchControllerHash() =>
    r'2e01b8e58ab6dadf25b53b126ae7e487a7cb23ca';

/// The station's search: the app's own endpoint (the richer one), paged by
/// the tab's cursor; the website's page answers that query's pages whenever
/// the app endpoint cannot. Suggestions ride the platform's word list once the
/// typing pauses, and a newer query always wins.

abstract class _$HongguoSearchController extends $Notifier<HongguoSearchState> {
  HongguoSearchState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HongguoSearchState, HongguoSearchState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HongguoSearchState, HongguoSearchState>,
              HongguoSearchState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
