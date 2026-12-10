// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'search_scope.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The platforms the viewer leaves out of the search's "all", persisted as a
/// JSON list under `search.allExcluded` (the reference's record).

@ProviderFor(SearchExcludedController)
final searchExcludedProvider = SearchExcludedControllerProvider._();

/// The platforms the viewer leaves out of the search's "all", persisted as a
/// JSON list under `search.allExcluded` (the reference's record).
final class SearchExcludedControllerProvider
    extends $NotifierProvider<SearchExcludedController, Set<String>> {
  /// The platforms the viewer leaves out of the search's "all", persisted as a
  /// JSON list under `search.allExcluded` (the reference's record).
  SearchExcludedControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'searchExcludedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$searchExcludedControllerHash();

  @$internal
  @override
  SearchExcludedController create() => SearchExcludedController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$searchExcludedControllerHash() =>
    r'b9877e5ad4239de429048d4e32532ece70cbe1e2';

/// The platforms the viewer leaves out of the search's "all", persisted as a
/// JSON list under `search.allExcluded` (the reference's record).

abstract class _$SearchExcludedController extends $Notifier<Set<String>> {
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
