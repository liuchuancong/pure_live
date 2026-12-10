// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'search_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The search page's state and requests, paged by scroll like the home feed.
///
/// [build] watches the search scope (the page's own platform tabs, not the
/// shell's site), so switching scopes restarts the search surface: the
/// query, its results and even its target reset, and the scope's own
/// `supportedTargets` decide what can be searched at all — every platform
/// at once ("all") searches rooms and, where a platform can answer them,
/// streamers; one platform offers the targets it declares. The page asks
/// for every search (a submit, a suggestion tap, a target switch) — a
/// notifier never loads from inside its own build. A newer request always
/// wins: answers from a search that was replaced are dropped, not written
/// over the newer one's results.

@ProviderFor(SearchController)
final searchProvider = SearchControllerProvider._();

/// The search page's state and requests, paged by scroll like the home feed.
///
/// [build] watches the search scope (the page's own platform tabs, not the
/// shell's site), so switching scopes restarts the search surface: the
/// query, its results and even its target reset, and the scope's own
/// `supportedTargets` decide what can be searched at all — every platform
/// at once ("all") searches rooms and, where a platform can answer them,
/// streamers; one platform offers the targets it declares. The page asks
/// for every search (a submit, a suggestion tap, a target switch) — a
/// notifier never loads from inside its own build. A newer request always
/// wins: answers from a search that was replaced are dropped, not written
/// over the newer one's results.
final class SearchControllerProvider
    extends $NotifierProvider<SearchController, SearchState> {
  /// The search page's state and requests, paged by scroll like the home feed.
  ///
  /// [build] watches the search scope (the page's own platform tabs, not the
  /// shell's site), so switching scopes restarts the search surface: the
  /// query, its results and even its target reset, and the scope's own
  /// `supportedTargets` decide what can be searched at all — every platform
  /// at once ("all") searches rooms and, where a platform can answer them,
  /// streamers; one platform offers the targets it declares. The page asks
  /// for every search (a submit, a suggestion tap, a target switch) — a
  /// notifier never loads from inside its own build. A newer request always
  /// wins: answers from a search that was replaced are dropped, not written
  /// over the newer one's results.
  SearchControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'searchProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$searchControllerHash();

  @$internal
  @override
  SearchController create() => SearchController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SearchState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SearchState>(value),
    );
  }
}

String _$searchControllerHash() => r'0ac347740a85ac5ac0bdf6dbe9a8afa263ef384b';

/// The search page's state and requests, paged by scroll like the home feed.
///
/// [build] watches the search scope (the page's own platform tabs, not the
/// shell's site), so switching scopes restarts the search surface: the
/// query, its results and even its target reset, and the scope's own
/// `supportedTargets` decide what can be searched at all — every platform
/// at once ("all") searches rooms and, where a platform can answer them,
/// streamers; one platform offers the targets it declares. The page asks
/// for every search (a submit, a suggestion tap, a target switch) — a
/// notifier never loads from inside its own build. A newer request always
/// wins: answers from a search that was replaced are dropped, not written
/// over the newer one's results.

abstract class _$SearchController extends $Notifier<SearchState> {
  SearchState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SearchState, SearchState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SearchState, SearchState>,
              SearchState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The platforms a search asked that answered with a failure; the page
/// names them and offers a retry instead of hiding the partial result.

@ProviderFor(SearchFailuresController)
final searchFailuresProvider = SearchFailuresControllerProvider._();

/// The platforms a search asked that answered with a failure; the page
/// names them and offers a retry instead of hiding the partial result.
final class SearchFailuresControllerProvider
    extends $NotifierProvider<SearchFailuresController, Set<String>> {
  /// The platforms a search asked that answered with a failure; the page
  /// names them and offers a retry instead of hiding the partial result.
  SearchFailuresControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'searchFailuresProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$searchFailuresControllerHash();

  @$internal
  @override
  SearchFailuresController create() => SearchFailuresController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$searchFailuresControllerHash() =>
    r'070d7338baa594e8ce846168312b0c18f48f3e1b';

/// The platforms a search asked that answered with a failure; the page
/// names them and offers a retry instead of hiding the partial result.

abstract class _$SearchFailuresController extends $Notifier<Set<String>> {
  Set<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Set<String>, Set<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<String>, Set<String>>,
              Set<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The room id behind each anchor hit, keyed by [searchAnchorKey]; the card
/// opens it when present, the profile page otherwise.

@ProviderFor(AnchorRoomsController)
final anchorRoomsProvider = AnchorRoomsControllerProvider._();

/// The room id behind each anchor hit, keyed by [searchAnchorKey]; the card
/// opens it when present, the profile page otherwise.
final class AnchorRoomsControllerProvider
    extends $NotifierProvider<AnchorRoomsController, Map<String, String>> {
  /// The room id behind each anchor hit, keyed by [searchAnchorKey]; the card
  /// opens it when present, the profile page otherwise.
  AnchorRoomsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'anchorRoomsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$anchorRoomsControllerHash();

  @$internal
  @override
  AnchorRoomsController create() => AnchorRoomsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, String>>(value),
    );
  }
}

String _$anchorRoomsControllerHash() =>
    r'd1618b031c79e345498fc9bc73e3b8491f4f8109';

/// The room id behind each anchor hit, keyed by [searchAnchorKey]; the card
/// opens it when present, the profile page otherwise.

abstract class _$AnchorRoomsController extends $Notifier<Map<String, String>> {
  Map<String, String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Map<String, String>, Map<String, String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Map<String, String>, Map<String, String>>,
              Map<String, String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The search page's shown scope, remembered under `browse.search.site`;
/// every platform ("all") until the viewer narrows it.

@ProviderFor(SearchSiteController)
final searchSiteIdProvider = SearchSiteControllerProvider._();

/// The search page's shown scope, remembered under `browse.search.site`;
/// every platform ("all") until the viewer narrows it.
final class SearchSiteControllerProvider
    extends $NotifierProvider<SearchSiteController, String> {
  /// The search page's shown scope, remembered under `browse.search.site`;
  /// every platform ("all") until the viewer narrows it.
  SearchSiteControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'searchSiteIdProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$searchSiteControllerHash();

  @$internal
  @override
  SearchSiteController create() => SearchSiteController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$searchSiteControllerHash() =>
    r'4c4a8e3625dd5d14cd91e64cca3bfdefe64caccb';

/// The search page's shown scope, remembered under `browse.search.site`;
/// every platform ("all") until the viewer narrows it.

abstract class _$SearchSiteController extends $Notifier<String> {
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

/// The search history: the last queries the viewer committed, newest
/// first, kept under `search.history`, at most twenty (the reference's
/// limit), each cut to the same length its share texts are.

@ProviderFor(SearchHistoryController)
final searchHistoryProvider = SearchHistoryControllerProvider._();

/// The search history: the last queries the viewer committed, newest
/// first, kept under `search.history`, at most twenty (the reference's
/// limit), each cut to the same length its share texts are.
final class SearchHistoryControllerProvider
    extends $NotifierProvider<SearchHistoryController, List<String>> {
  /// The search history: the last queries the viewer committed, newest
  /// first, kept under `search.history`, at most twenty (the reference's
  /// limit), each cut to the same length its share texts are.
  SearchHistoryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'searchHistoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$searchHistoryControllerHash();

  @$internal
  @override
  SearchHistoryController create() => SearchHistoryController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<String>>(value),
    );
  }
}

String _$searchHistoryControllerHash() =>
    r'0792072ee0c11b191874ed03841253cb07f791a2';

/// The search history: the last queries the viewer committed, newest
/// first, kept under `search.history`, at most twenty (the reference's
/// limit), each cut to the same length its share texts are.

abstract class _$SearchHistoryController extends $Notifier<List<String>> {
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
