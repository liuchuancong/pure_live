// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recording_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The recordings repository (one namespace, one process).

@ProviderFor(recordingRepository)
final recordingRepositoryProvider = RecordingRepositoryProvider._();

/// The recordings repository (one namespace, one process).

final class RecordingRepositoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<RecordingTaskRepository>,
          RecordingTaskRepository,
          FutureOr<RecordingTaskRepository>
        >
    with
        $FutureModifier<RecordingTaskRepository>,
        $FutureProvider<RecordingTaskRepository> {
  /// The recordings repository (one namespace, one process).
  RecordingRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recordingRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recordingRepositoryHash();

  @$internal
  @override
  $FutureProviderElement<RecordingTaskRepository> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<RecordingTaskRepository> create(Ref ref) {
    return recordingRepository(ref);
  }
}

String _$recordingRepositoryHash() =>
    r'c44d910ba772079d8f0fa683f9cea0c6ff3a4aa5';

/// Mirrors the recordings repository into the widget tree: it lists once
/// the repository opens and follows its watch stream, so every change
/// lands at once. The recording engine (arriving with the player stack)
/// will call these same methods from wherever it runs. Open, not final: a
/// room window mirrors the tasks from its seed, as its own subclass does.

@ProviderFor(RecordingTasksController)
final recordingTasksProvider = RecordingTasksControllerProvider._();

/// Mirrors the recordings repository into the widget tree: it lists once
/// the repository opens and follows its watch stream, so every change
/// lands at once. The recording engine (arriving with the player stack)
/// will call these same methods from wherever it runs. Open, not final: a
/// room window mirrors the tasks from its seed, as its own subclass does.
final class RecordingTasksControllerProvider
    extends $NotifierProvider<RecordingTasksController, RecordingTasksState> {
  /// Mirrors the recordings repository into the widget tree: it lists once
  /// the repository opens and follows its watch stream, so every change
  /// lands at once. The recording engine (arriving with the player stack)
  /// will call these same methods from wherever it runs. Open, not final: a
  /// room window mirrors the tasks from its seed, as its own subclass does.
  RecordingTasksControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recordingTasksProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recordingTasksControllerHash();

  @$internal
  @override
  RecordingTasksController create() => RecordingTasksController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RecordingTasksState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RecordingTasksState>(value),
    );
  }
}

String _$recordingTasksControllerHash() =>
    r'79960198c74339079ca7aa6ad3360b41b8c33bec';

/// Mirrors the recordings repository into the widget tree: it lists once
/// the repository opens and follows its watch stream, so every change
/// lands at once. The recording engine (arriving with the player stack)
/// will call these same methods from wherever it runs. Open, not final: a
/// room window mirrors the tasks from its seed, as its own subclass does.

abstract class _$RecordingTasksController
    extends $Notifier<RecordingTasksState> {
  RecordingTasksState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<RecordingTasksState, RecordingTasksState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<RecordingTasksState, RecordingTasksState>,
              RecordingTasksState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
