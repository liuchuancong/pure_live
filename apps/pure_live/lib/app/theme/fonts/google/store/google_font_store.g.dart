// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'google_font_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Fetches Google families ahead of use and remembers which ones landed.
///
/// The files themselves belong to `google_fonts`, which caches them on the
/// device; this store only mirrors that record so the manager can tell a
/// family that is already here from one that still has to travel.

@ProviderFor(GoogleFontStore)
final googleFontStoreProvider = GoogleFontStoreProvider._();

/// Fetches Google families ahead of use and remembers which ones landed.
///
/// The files themselves belong to `google_fonts`, which caches them on the
/// device; this store only mirrors that record so the manager can tell a
/// family that is already here from one that still has to travel.
final class GoogleFontStoreProvider
    extends $NotifierProvider<GoogleFontStore, GoogleFontStoreState> {
  /// Fetches Google families ahead of use and remembers which ones landed.
  ///
  /// The files themselves belong to `google_fonts`, which caches them on the
  /// device; this store only mirrors that record so the manager can tell a
  /// family that is already here from one that still has to travel.
  GoogleFontStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'googleFontStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$googleFontStoreHash();

  @$internal
  @override
  GoogleFontStore create() => GoogleFontStore();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GoogleFontStoreState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GoogleFontStoreState>(value),
    );
  }
}

String _$googleFontStoreHash() => r'fbf83425981845c23e77a7fcf48f1e86d746cd0f';

/// Fetches Google families ahead of use and remembers which ones landed.
///
/// The files themselves belong to `google_fonts`, which caches them on the
/// device; this store only mirrors that record so the manager can tell a
/// family that is already here from one that still has to travel.

abstract class _$GoogleFontStore extends $Notifier<GoogleFontStoreState> {
  GoogleFontStoreState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<GoogleFontStoreState, GoogleFontStoreState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<GoogleFontStoreState, GoogleFontStoreState>,
              GoogleFontStoreState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
