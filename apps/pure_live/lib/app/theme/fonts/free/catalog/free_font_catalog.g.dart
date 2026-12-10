// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'free_font_catalog.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The collection, loaded once for the font manager.

@ProviderFor(freeFontCatalog)
final freeFontCatalogProvider = FreeFontCatalogProvider._();

/// The collection, loaded once for the font manager.

final class FreeFontCatalogProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<FontEntry>>,
          List<FontEntry>,
          FutureOr<List<FontEntry>>
        >
    with $FutureModifier<List<FontEntry>>, $FutureProvider<List<FontEntry>> {
  /// The collection, loaded once for the font manager.
  FreeFontCatalogProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'freeFontCatalogProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$freeFontCatalogHash();

  @$internal
  @override
  $FutureProviderElement<List<FontEntry>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<FontEntry>> create(Ref ref) {
    return freeFontCatalog(ref);
  }
}

String _$freeFontCatalogHash() => r'df39fab3372646d56047ed3ed455d2bce19f85f9';
