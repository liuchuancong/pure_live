// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hongguo_library.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the local shelves, writing through to storage on every change.

@ProviderFor(HongguoLibraryController)
final hongguoLibraryProvider = HongguoLibraryControllerProvider._();

/// Owns the local shelves, writing through to storage on every change.
final class HongguoLibraryControllerProvider
    extends $NotifierProvider<HongguoLibraryController, HongguoLibraryState> {
  /// Owns the local shelves, writing through to storage on every change.
  HongguoLibraryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoLibraryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoLibraryControllerHash();

  @$internal
  @override
  HongguoLibraryController create() => HongguoLibraryController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoLibraryState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoLibraryState>(value),
    );
  }
}

String _$hongguoLibraryControllerHash() =>
    r'c8a342426c75bd2342bea27ac9c3780a3d5184be';

/// Owns the local shelves, writing through to storage on every change.

abstract class _$HongguoLibraryController
    extends $Notifier<HongguoLibraryState> {
  HongguoLibraryState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HongguoLibraryState, HongguoLibraryState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HongguoLibraryState, HongguoLibraryState>,
              HongguoLibraryState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
