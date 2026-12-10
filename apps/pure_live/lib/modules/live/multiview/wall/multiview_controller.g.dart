// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'multiview_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The multiview repository (one namespace, one process).

@ProviderFor(multiviewRepository)
final multiviewRepositoryProvider = MultiviewRepositoryProvider._();

/// The multiview repository (one namespace, one process).

final class MultiviewRepositoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<MultiviewRepository>,
          MultiviewRepository,
          FutureOr<MultiviewRepository>
        >
    with
        $FutureModifier<MultiviewRepository>,
        $FutureProvider<MultiviewRepository> {
  /// The multiview repository (one namespace, one process).
  MultiviewRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'multiviewRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$multiviewRepositoryHash();

  @$internal
  @override
  $FutureProviderElement<MultiviewRepository> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<MultiviewRepository> create(Ref ref) {
    return multiviewRepository(ref);
  }
}

String _$multiviewRepositoryHash() =>
    r'a8a39af66562a5972c2f9e2ecb17c87e0916d38f';

/// Mirrors the multiview repository into the widget tree: it loads once
/// the repository opens and follows its watch stream, so every change
/// lands at once. Every mutation writes the whole wall document, so the
/// store is always the one truth — the pane picker, a later video stack
/// or another surface may change the wall from anywhere.

@ProviderFor(MultiviewController)
final multiviewProvider = MultiviewControllerProvider._();

/// Mirrors the multiview repository into the widget tree: it loads once
/// the repository opens and follows its watch stream, so every change
/// lands at once. Every mutation writes the whole wall document, so the
/// store is always the one truth — the pane picker, a later video stack
/// or another surface may change the wall from anywhere.
final class MultiviewControllerProvider
    extends $NotifierProvider<MultiviewController, MultiviewState> {
  /// Mirrors the multiview repository into the widget tree: it loads once
  /// the repository opens and follows its watch stream, so every change
  /// lands at once. Every mutation writes the whole wall document, so the
  /// store is always the one truth — the pane picker, a later video stack
  /// or another surface may change the wall from anywhere.
  MultiviewControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'multiviewProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$multiviewControllerHash();

  @$internal
  @override
  MultiviewController create() => MultiviewController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MultiviewState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MultiviewState>(value),
    );
  }
}

String _$multiviewControllerHash() =>
    r'cc3921c78fa40e04195efef3cdb08eb50fbd1a31';

/// Mirrors the multiview repository into the widget tree: it loads once
/// the repository opens and follows its watch stream, so every change
/// lands at once. Every mutation writes the whole wall document, so the
/// store is always the one truth — the pane picker, a later video stack
/// or another surface may change the wall from anywhere.

abstract class _$MultiviewController extends $Notifier<MultiviewState> {
  MultiviewState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MultiviewState, MultiviewState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MultiviewState, MultiviewState>,
              MultiviewState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
