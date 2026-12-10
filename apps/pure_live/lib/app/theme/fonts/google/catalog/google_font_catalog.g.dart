// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'google_font_catalog.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Google's catalogue, loaded once for the font manager.

@ProviderFor(googleFontCatalog)
final googleFontCatalogProvider = GoogleFontCatalogProvider._();

/// Google's catalogue, loaded once for the font manager.

final class GoogleFontCatalogProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<FontEntry>>,
          List<FontEntry>,
          FutureOr<List<FontEntry>>
        >
    with $FutureModifier<List<FontEntry>>, $FutureProvider<List<FontEntry>> {
  /// Google's catalogue, loaded once for the font manager.
  GoogleFontCatalogProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'googleFontCatalogProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$googleFontCatalogHash();

  @$internal
  @override
  $FutureProviderElement<List<FontEntry>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<FontEntry>> create(Ref ref) {
    return googleFontCatalog(ref);
  }
}

String _$googleFontCatalogHash() => r'c241b4b40bb11ed8bd16547a9a29b06747a8426a';
