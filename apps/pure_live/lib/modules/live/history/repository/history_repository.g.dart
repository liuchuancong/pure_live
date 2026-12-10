// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'history_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The history repository (one namespace, one process).

@ProviderFor(historyRepository)
final historyRepositoryProvider = HistoryRepositoryProvider._();

/// The history repository (one namespace, one process).

final class HistoryRepositoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<HistoryRepository>,
          HistoryRepository,
          FutureOr<HistoryRepository>
        >
    with
        $FutureModifier<HistoryRepository>,
        $FutureProvider<HistoryRepository> {
  /// The history repository (one namespace, one process).
  HistoryRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'historyRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$historyRepositoryHash();

  @$internal
  @override
  $FutureProviderElement<HistoryRepository> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<HistoryRepository> create(Ref ref) {
    return historyRepository(ref);
  }
}

String _$historyRepositoryHash() => r'50f031232bf3a4f8c17afa0f0e30a70313a28a25';

/// Mirrors the history repository into the widget tree, like the follows
/// controller beside it; a change committed in another window arrives over
/// the store's watch stream.

@ProviderFor(HistoryController)
final historyProvider = HistoryControllerProvider._();

/// Mirrors the history repository into the widget tree, like the follows
/// controller beside it; a change committed in another window arrives over
/// the store's watch stream.
final class HistoryControllerProvider
    extends $NotifierProvider<HistoryController, HistoryState> {
  /// Mirrors the history repository into the widget tree, like the follows
  /// controller beside it; a change committed in another window arrives over
  /// the store's watch stream.
  HistoryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'historyProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$historyControllerHash();

  @$internal
  @override
  HistoryController create() => HistoryController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HistoryState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HistoryState>(value),
    );
  }
}

String _$historyControllerHash() => r'1b10c1278ed7f69a04bc0bc2c2734a38c67f272e';

/// Mirrors the history repository into the widget tree, like the follows
/// controller beside it; a change committed in another window arrives over
/// the store's watch stream.

abstract class _$HistoryController extends $Notifier<HistoryState> {
  HistoryState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HistoryState, HistoryState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HistoryState, HistoryState>,
              HistoryState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
