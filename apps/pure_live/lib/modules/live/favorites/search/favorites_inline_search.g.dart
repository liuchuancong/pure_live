// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'favorites_inline_search.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The favorites page's inline search word, handed by the toolbar's field:
/// the page narrows the follows it is showing to the ones whose title or
/// anchor answers the word — no navigation away, the page stays put. Null
/// is browsing.

@ProviderFor(FavoritesInlineSearchController)
final favoritesInlineSearchProvider =
    FavoritesInlineSearchControllerProvider._();

/// The favorites page's inline search word, handed by the toolbar's field:
/// the page narrows the follows it is showing to the ones whose title or
/// anchor answers the word — no navigation away, the page stays put. Null
/// is browsing.
final class FavoritesInlineSearchControllerProvider
    extends $NotifierProvider<FavoritesInlineSearchController, String?> {
  /// The favorites page's inline search word, handed by the toolbar's field:
  /// the page narrows the follows it is showing to the ones whose title or
  /// anchor answers the word — no navigation away, the page stays put. Null
  /// is browsing.
  FavoritesInlineSearchControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'favoritesInlineSearchProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$favoritesInlineSearchControllerHash();

  @$internal
  @override
  FavoritesInlineSearchController create() => FavoritesInlineSearchController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$favoritesInlineSearchControllerHash() =>
    r'54fd17b456883cee354d83e25e7b9219e0dafc0c';

/// The favorites page's inline search word, handed by the toolbar's field:
/// the page narrows the follows it is showing to the ones whose title or
/// anchor answers the word — no navigation away, the page stays put. Null
/// is browsing.

abstract class _$FavoritesInlineSearchController extends $Notifier<String?> {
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
