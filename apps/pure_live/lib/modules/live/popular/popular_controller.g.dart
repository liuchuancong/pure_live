// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'popular_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The popular page's catalogues: one feed per platform, kept while the
/// app runs (the reference's `PopularCatalog`), so switching tabs or
/// coming back never fetches the same first page again.
///
/// The page asks — `open` the shown platform, `loadMore` near the end,
/// `loadPage` from the pager, `refresh` on pull or resume — a notifier
/// never loads from inside its own build.
///
/// Each platform walks its own pages through a [RoomWalk] at the platform's
/// request window (`roomFeedRequestSize`), with cursors where the platform
/// uses them and identity dedupe across pages. The phone shows the whole
/// catalogue as it grows; the desktop shows one page of the chosen size.

@ProviderFor(PopularCatalogController)
final popularCatalogProvider = PopularCatalogControllerProvider._();

/// The popular page's catalogues: one feed per platform, kept while the
/// app runs (the reference's `PopularCatalog`), so switching tabs or
/// coming back never fetches the same first page again.
///
/// The page asks — `open` the shown platform, `loadMore` near the end,
/// `loadPage` from the pager, `refresh` on pull or resume — a notifier
/// never loads from inside its own build.
///
/// Each platform walks its own pages through a [RoomWalk] at the platform's
/// request window (`roomFeedRequestSize`), with cursors where the platform
/// uses them and identity dedupe across pages. The phone shows the whole
/// catalogue as it grows; the desktop shows one page of the chosen size.
final class PopularCatalogControllerProvider
    extends
        $NotifierProvider<
          PopularCatalogController,
          Map<String, PopularFeedState>
        > {
  /// The popular page's catalogues: one feed per platform, kept while the
  /// app runs (the reference's `PopularCatalog`), so switching tabs or
  /// coming back never fetches the same first page again.
  ///
  /// The page asks — `open` the shown platform, `loadMore` near the end,
  /// `loadPage` from the pager, `refresh` on pull or resume — a notifier
  /// never loads from inside its own build.
  ///
  /// Each platform walks its own pages through a [RoomWalk] at the platform's
  /// request window (`roomFeedRequestSize`), with cursors where the platform
  /// uses them and identity dedupe across pages. The phone shows the whole
  /// catalogue as it grows; the desktop shows one page of the chosen size.
  PopularCatalogControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'popularCatalogProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$popularCatalogControllerHash();

  @$internal
  @override
  PopularCatalogController create() => PopularCatalogController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, PopularFeedState> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, PopularFeedState>>(
        value,
      ),
    );
  }
}

String _$popularCatalogControllerHash() =>
    r'54138742bd911dea45c6fffc8873c7c473f638a4';

/// The popular page's catalogues: one feed per platform, kept while the
/// app runs (the reference's `PopularCatalog`), so switching tabs or
/// coming back never fetches the same first page again.
///
/// The page asks — `open` the shown platform, `loadMore` near the end,
/// `loadPage` from the pager, `refresh` on pull or resume — a notifier
/// never loads from inside its own build.
///
/// Each platform walks its own pages through a [RoomWalk] at the platform's
/// request window (`roomFeedRequestSize`), with cursors where the platform
/// uses them and identity dedupe across pages. The phone shows the whole
/// catalogue as it grows; the desktop shows one page of the chosen size.

abstract class _$PopularCatalogController
    extends $Notifier<Map<String, PopularFeedState>> {
  Map<String, PopularFeedState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              Map<String, PopularFeedState>,
              Map<String, PopularFeedState>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                Map<String, PopularFeedState>,
                Map<String, PopularFeedState>
              >,
              Map<String, PopularFeedState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The popular page's shown platform, remembered across visits under
/// `browse.popular.site`; the first platform when never chosen.

@ProviderFor(PopularSiteController)
final popularSiteProvider = PopularSiteControllerProvider._();

/// The popular page's shown platform, remembered across visits under
/// `browse.popular.site`; the first platform when never chosen.
final class PopularSiteControllerProvider
    extends $NotifierProvider<PopularSiteController, String> {
  /// The popular page's shown platform, remembered across visits under
  /// `browse.popular.site`; the first platform when never chosen.
  PopularSiteControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'popularSiteProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$popularSiteControllerHash();

  @$internal
  @override
  PopularSiteController create() => PopularSiteController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$popularSiteControllerHash() =>
    r'd28100f35618cabb444bfd2ce918b3d93f3420db';

/// The popular page's shown platform, remembered across visits under
/// `browse.popular.site`; the first platform when never chosen.

abstract class _$PopularSiteController extends $Notifier<String> {
  String build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String, String>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String, String>,
              String,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The popular page's inline search word, or null while it browses: the
/// toolbar's field submits into the page itself — the results grid takes
/// the feed's place under a search bar, ESC or the × returns to browsing.

@ProviderFor(PopularInlineSearchController)
final popularInlineSearchProvider = PopularInlineSearchControllerProvider._();

/// The popular page's inline search word, or null while it browses: the
/// toolbar's field submits into the page itself — the results grid takes
/// the feed's place under a search bar, ESC or the × returns to browsing.
final class PopularInlineSearchControllerProvider
    extends $NotifierProvider<PopularInlineSearchController, String?> {
  /// The popular page's inline search word, or null while it browses: the
  /// toolbar's field submits into the page itself — the results grid takes
  /// the feed's place under a search bar, ESC or the × returns to browsing.
  PopularInlineSearchControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'popularInlineSearchProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$popularInlineSearchControllerHash();

  @$internal
  @override
  PopularInlineSearchController create() => PopularInlineSearchController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$popularInlineSearchControllerHash() =>
    r'5e4a928a8c892c30d7fc98b00491ccb268f079c1';

/// The popular page's inline search word, or null while it browses: the
/// toolbar's field submits into the page itself — the results grid takes
/// the feed's place under a search bar, ESC or the × returns to browsing.

abstract class _$PopularInlineSearchController extends $Notifier<String?> {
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
