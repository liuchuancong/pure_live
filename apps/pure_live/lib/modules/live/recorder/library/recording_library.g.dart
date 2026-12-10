// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recording_library.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The signal that says the tree is worth walking again: the tasks' ids, states
/// and join flags, with nothing that ticks during a session — no bytes, no
/// progress — in it. A room going from 录制中 to 已保存 changes it; a second of
/// capture does not.

@ProviderFor(recordingSettledSignal)
final recordingSettledSignalProvider = RecordingSettledSignalProvider._();

/// The signal that says the tree is worth walking again: the tasks' ids, states
/// and join flags, with nothing that ticks during a session — no bytes, no
/// progress — in it. A room going from 录制中 to 已保存 changes it; a second of
/// capture does not.

final class RecordingSettledSignalProvider
    extends $FunctionalProvider<String, String, String>
    with $Provider<String> {
  /// The signal that says the tree is worth walking again: the tasks' ids, states
  /// and join flags, with nothing that ticks during a session — no bytes, no
  /// progress — in it. A room going from 录制中 to 已保存 changes it; a second of
  /// capture does not.
  RecordingSettledSignalProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recordingSettledSignalProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recordingSettledSignalHash();

  @$internal
  @override
  $ProviderElement<String> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String create(Ref ref) {
    return recordingSettledSignal(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$recordingSettledSignalHash() =>
    r'e13dfef3a22a6d79d3df3f59ee1c91beff8aef0b';

/// Owns the scan and its refresh; the page never touches `dart:io`.

@ProviderFor(RecordingLibraryController)
final recordingLibraryProvider = RecordingLibraryControllerProvider._();

/// Owns the scan and its refresh; the page never touches `dart:io`.
final class RecordingLibraryControllerProvider
    extends
        $AsyncNotifierProvider<
          RecordingLibraryController,
          List<RecordingTake>
        > {
  /// Owns the scan and its refresh; the page never touches `dart:io`.
  RecordingLibraryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recordingLibraryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recordingLibraryControllerHash();

  @$internal
  @override
  RecordingLibraryController create() => RecordingLibraryController();
}

String _$recordingLibraryControllerHash() =>
    r'25f3d8287baa033dc9d0213227975372d26c3247';

/// Owns the scan and its refresh; the page never touches `dart:io`.

abstract class _$RecordingLibraryController
    extends $AsyncNotifier<List<RecordingTake>> {
  FutureOr<List<RecordingTake>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<List<RecordingTake>>, List<RecordingTake>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<RecordingTake>>, List<RecordingTake>>,
              AsyncValue<List<RecordingTake>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
