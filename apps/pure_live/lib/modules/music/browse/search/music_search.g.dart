// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_search.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The search page's own source: [kMusicSearchAllSourceId] aggregates every
/// platform, a platform id searches only it. Page-local on purpose — it
/// starts on the viewer's default source and never follows it afterwards.

@ProviderFor(MusicSearchSourceController)
final musicSearchSourceIdProvider = MusicSearchSourceControllerProvider._();

/// The search page's own source: [kMusicSearchAllSourceId] aggregates every
/// platform, a platform id searches only it. Page-local on purpose — it
/// starts on the viewer's default source and never follows it afterwards.
final class MusicSearchSourceControllerProvider
    extends $NotifierProvider<MusicSearchSourceController, String> {
  /// The search page's own source: [kMusicSearchAllSourceId] aggregates every
  /// platform, a platform id searches only it. Page-local on purpose — it
  /// starts on the viewer's default source and never follows it afterwards.
  MusicSearchSourceControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicSearchSourceIdProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicSearchSourceControllerHash();

  @$internal
  @override
  MusicSearchSourceController create() => MusicSearchSourceController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$musicSearchSourceControllerHash() =>
    r'7a719951ef6ad5f05e9f4fbd67f7088add0bb6b9';

/// The search page's own source: [kMusicSearchAllSourceId] aggregates every
/// platform, a platform id searches only it. Page-local on purpose — it
/// starts on the viewer's default source and never follows it afterwards.

abstract class _$MusicSearchSourceController extends $Notifier<String> {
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

/// The library view's search, paged the way the station's own search pages.
///
/// A newer query always wins: an answer from a search that was replaced
/// drains without writing, so a slow page cannot overwrite a newer one.

@ProviderFor(MusicSearchController)
final musicSearchProvider = MusicSearchControllerProvider._();

/// The library view's search, paged the way the station's own search pages.
///
/// A newer query always wins: an answer from a search that was replaced
/// drains without writing, so a slow page cannot overwrite a newer one.
final class MusicSearchControllerProvider
    extends $NotifierProvider<MusicSearchController, MusicSearchState> {
  /// The library view's search, paged the way the station's own search pages.
  ///
  /// A newer query always wins: an answer from a search that was replaced
  /// drains without writing, so a slow page cannot overwrite a newer one.
  MusicSearchControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicSearchProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicSearchControllerHash();

  @$internal
  @override
  MusicSearchController create() => MusicSearchController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicSearchState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicSearchState>(value),
    );
  }
}

String _$musicSearchControllerHash() =>
    r'9e690f1e93c88ac5643e7e8a6d398650a9e98ef0';

/// The library view's search, paged the way the station's own search pages.
///
/// A newer query always wins: an answer from a search that was replaced
/// drains without writing, so a slow page cannot overwrite a newer one.

abstract class _$MusicSearchController extends $Notifier<MusicSearchState> {
  MusicSearchState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MusicSearchState, MusicSearchState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MusicSearchState, MusicSearchState>,
              MusicSearchState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The boards the module's source advertises (its 排行榜 catalogs).

@ProviderFor(musicCatalogs)
final musicCatalogsProvider = MusicCatalogsProvider._();

/// The boards the module's source advertises (its 排行榜 catalogs).

final class MusicCatalogsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<audio.MusicCatalog>>,
          List<audio.MusicCatalog>,
          FutureOr<List<audio.MusicCatalog>>
        >
    with
        $FutureModifier<List<audio.MusicCatalog>>,
        $FutureProvider<List<audio.MusicCatalog>> {
  /// The boards the module's source advertises (its 排行榜 catalogs).
  MusicCatalogsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicCatalogsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicCatalogsHash();

  @$internal
  @override
  $FutureProviderElement<List<audio.MusicCatalog>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<audio.MusicCatalog>> create(Ref ref) {
    return musicCatalogs(ref);
  }
}

String _$musicCatalogsHash() => r'd0e04bdee822b0dbdde83ddbd83c89661da4b0f6';

/// One board's songs; a board is one answer and has no pages. The whole
/// answer is kept — a source that describes its own board (cover, blurb)
/// hands that back on the page, and the board's head reads it.

@ProviderFor(musicCatalogItems)
final musicCatalogItemsProvider = MusicCatalogItemsFamily._();

/// One board's songs; a board is one answer and has no pages. The whole
/// answer is kept — a source that describes its own board (cover, blurb)
/// hands that back on the page, and the board's head reads it.

final class MusicCatalogItemsProvider
    extends
        $FunctionalProvider<
          AsyncValue<audio.MusicSourcePage<audio.MusicTrack>>,
          audio.MusicSourcePage<audio.MusicTrack>,
          FutureOr<audio.MusicSourcePage<audio.MusicTrack>>
        >
    with
        $FutureModifier<audio.MusicSourcePage<audio.MusicTrack>>,
        $FutureProvider<audio.MusicSourcePage<audio.MusicTrack>> {
  /// One board's songs; a board is one answer and has no pages. The whole
  /// answer is kept — a source that describes its own board (cover, blurb)
  /// hands that back on the page, and the board's head reads it.
  MusicCatalogItemsProvider._({
    required MusicCatalogItemsFamily super.from,
    required audio.MusicCatalog super.argument,
  }) : super(
         retry: null,
         name: r'musicCatalogItemsProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$musicCatalogItemsHash();

  @override
  String toString() {
    return r'musicCatalogItemsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<audio.MusicSourcePage<audio.MusicTrack>>
  $createElement($ProviderPointer pointer) => $FutureProviderElement(pointer);

  @override
  FutureOr<audio.MusicSourcePage<audio.MusicTrack>> create(Ref ref) {
    final argument = this.argument as audio.MusicCatalog;
    return musicCatalogItems(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MusicCatalogItemsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$musicCatalogItemsHash() => r'1e0797f7ad138c45ec6295ca8134c9a73365e73d';

/// One board's songs; a board is one answer and has no pages. The whole
/// answer is kept — a source that describes its own board (cover, blurb)
/// hands that back on the page, and the board's head reads it.

final class MusicCatalogItemsFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<audio.MusicSourcePage<audio.MusicTrack>>,
          audio.MusicCatalog
        > {
  MusicCatalogItemsFamily._()
    : super(
        retry: null,
        name: r'musicCatalogItemsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// One board's songs; a board is one answer and has no pages. The whole
  /// answer is kept — a source that describes its own board (cover, blurb)
  /// hands that back on the page, and the board's head reads it.

  MusicCatalogItemsProvider call(audio.MusicCatalog catalog) =>
      MusicCatalogItemsProvider._(argument: catalog, from: this);

  @override
  String toString() => r'musicCatalogItemsProvider';
}

/// The source's top searches, shown while the query box is empty.
///
/// A source that cannot answer simply has none; the idle page then shows only
/// the history, so a failed hot-word request never blocks searching.

@ProviderFor(musicHotSearches)
final musicHotSearchesProvider = MusicHotSearchesProvider._();

/// The source's top searches, shown while the query box is empty.
///
/// A source that cannot answer simply has none; the idle page then shows only
/// the history, so a failed hot-word request never blocks searching.

final class MusicHotSearchesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<String>>,
          List<String>,
          FutureOr<List<String>>
        >
    with $FutureModifier<List<String>>, $FutureProvider<List<String>> {
  /// The source's top searches, shown while the query box is empty.
  ///
  /// A source that cannot answer simply has none; the idle page then shows only
  /// the history, so a failed hot-word request never blocks searching.
  MusicHotSearchesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicHotSearchesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicHotSearchesHash();

  @$internal
  @override
  $FutureProviderElement<List<String>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<String>> create(Ref ref) {
    return musicHotSearches(ref);
  }
}

String _$musicHotSearchesHash() => r'2c4bbfa5b95726cfdd510eed1fe579265b734ac2';

/// The completions for the text in the query box; an empty query has none and
/// a source without the capability answers none.

@ProviderFor(musicSearchSuggestions)
final musicSearchSuggestionsProvider = MusicSearchSuggestionsFamily._();

/// The completions for the text in the query box; an empty query has none and
/// a source without the capability answers none.

final class MusicSearchSuggestionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<String>>,
          List<String>,
          FutureOr<List<String>>
        >
    with $FutureModifier<List<String>>, $FutureProvider<List<String>> {
  /// The completions for the text in the query box; an empty query has none and
  /// a source without the capability answers none.
  MusicSearchSuggestionsProvider._({
    required MusicSearchSuggestionsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'musicSearchSuggestionsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$musicSearchSuggestionsHash();

  @override
  String toString() {
    return r'musicSearchSuggestionsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<String>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<String>> create(Ref ref) {
    final argument = this.argument as String;
    return musicSearchSuggestions(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MusicSearchSuggestionsProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$musicSearchSuggestionsHash() =>
    r'3a0d38cf60d1c46fd1e44aafc196ae8d5def1e69';

/// The completions for the text in the query box; an empty query has none and
/// a source without the capability answers none.

final class MusicSearchSuggestionsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<String>>, String> {
  MusicSearchSuggestionsFamily._()
    : super(
        retry: null,
        name: r'musicSearchSuggestionsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The completions for the text in the query box; an empty query has none and
  /// a source without the capability answers none.

  MusicSearchSuggestionsProvider call(String query) =>
      MusicSearchSuggestionsProvider._(argument: query, from: this);

  @override
  String toString() => r'musicSearchSuggestionsProvider';
}

/// The queries the viewer searched, newest first — the reference's 搜索历史.

@ProviderFor(MusicSearchHistoryController)
final musicSearchHistoryProvider = MusicSearchHistoryControllerProvider._();

/// The queries the viewer searched, newest first — the reference's 搜索历史.
final class MusicSearchHistoryControllerProvider
    extends $NotifierProvider<MusicSearchHistoryController, List<String>> {
  /// The queries the viewer searched, newest first — the reference's 搜索历史.
  MusicSearchHistoryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicSearchHistoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicSearchHistoryControllerHash();

  @$internal
  @override
  MusicSearchHistoryController create() => MusicSearchHistoryController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<String>>(value),
    );
  }
}

String _$musicSearchHistoryControllerHash() =>
    r'ecd3cda979d0b1ec51fe7fc0d8bac1e9137d1b40';

/// The queries the viewer searched, newest first — the reference's 搜索历史.

abstract class _$MusicSearchHistoryController extends $Notifier<List<String>> {
  List<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<String>, List<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<String>, List<String>>,
              List<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// A word handed to the module's library search from outside (the toolbar's
/// field): the page takes it once — the library view runs it — and clears
/// it, so a back-and-forth never replays it.

@ProviderFor(MusicSearchHandoffController)
final musicSearchHandoffProvider = MusicSearchHandoffControllerProvider._();

/// A word handed to the module's library search from outside (the toolbar's
/// field): the page takes it once — the library view runs it — and clears
/// it, so a back-and-forth never replays it.
final class MusicSearchHandoffControllerProvider
    extends $NotifierProvider<MusicSearchHandoffController, String?> {
  /// A word handed to the module's library search from outside (the toolbar's
  /// field): the page takes it once — the library view runs it — and clears
  /// it, so a back-and-forth never replays it.
  MusicSearchHandoffControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicSearchHandoffProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicSearchHandoffControllerHash();

  @$internal
  @override
  MusicSearchHandoffController create() => MusicSearchHandoffController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$musicSearchHandoffControllerHash() =>
    r'22056871041d4ba9dfc95327a1569d478c132769';

/// A word handed to the module's library search from outside (the toolbar's
/// field): the page takes it once — the library view runs it — and clears
/// it, so a back-and-forth never replays it.

abstract class _$MusicSearchHandoffController extends $Notifier<String?> {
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
