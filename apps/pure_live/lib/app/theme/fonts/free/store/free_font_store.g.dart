// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'free_font_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Downloads free-font files into the app's own folder, registers them with
/// the engine and remembers what is stored.
///
/// The files never go to the shared download folder: they are the app's
/// assets on this device, not the viewer's downloads.

@ProviderFor(FreeFontStore)
final freeFontStoreProvider = FreeFontStoreProvider._();

/// Downloads free-font files into the app's own folder, registers them with
/// the engine and remembers what is stored.
///
/// The files never go to the shared download folder: they are the app's
/// assets on this device, not the viewer's downloads.
final class FreeFontStoreProvider
    extends $NotifierProvider<FreeFontStore, FreeFontStoreState> {
  /// Downloads free-font files into the app's own folder, registers them with
  /// the engine and remembers what is stored.
  ///
  /// The files never go to the shared download folder: they are the app's
  /// assets on this device, not the viewer's downloads.
  FreeFontStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'freeFontStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$freeFontStoreHash();

  @$internal
  @override
  FreeFontStore create() => FreeFontStore();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FreeFontStoreState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FreeFontStoreState>(value),
    );
  }
}

String _$freeFontStoreHash() => r'ff3d27a054a6629b5c5dae8fe2e930ce5ec4802e';

/// Downloads free-font files into the app's own folder, registers them with
/// the engine and remembers what is stored.
///
/// The files never go to the shared download folder: they are the app's
/// assets on this device, not the viewer's downloads.

abstract class _$FreeFontStore extends $Notifier<FreeFontStoreState> {
  FreeFontStoreState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<FreeFontStoreState, FreeFontStoreState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FreeFontStoreState, FreeFontStoreState>,
              FreeFontStoreState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
