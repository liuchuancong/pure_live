// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recorder_page.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The page's own cut of the recorder's stores, derived once per change
/// instead of once per build: the room snapshots joined from the follows
/// and history stores (the tasks keep only their room's identity), the
/// live rows alone — the IPTV half records through the same engine but
/// shows on its own page — and the rows the platform chip has cut.

@ProviderFor(recorderJoinedRooms)
final recorderJoinedRoomsProvider = RecorderJoinedRoomsProvider._();

/// The page's own cut of the recorder's stores, derived once per change
/// instead of once per build: the room snapshots joined from the follows
/// and history stores (the tasks keep only their room's identity), the
/// live rows alone — the IPTV half records through the same engine but
/// shows on its own page — and the rows the platform chip has cut.

final class RecorderJoinedRoomsProvider
    extends
        $FunctionalProvider<
          Map<String, LiveRoom>,
          Map<String, LiveRoom>,
          Map<String, LiveRoom>
        >
    with $Provider<Map<String, LiveRoom>> {
  /// The page's own cut of the recorder's stores, derived once per change
  /// instead of once per build: the room snapshots joined from the follows
  /// and history stores (the tasks keep only their room's identity), the
  /// live rows alone — the IPTV half records through the same engine but
  /// shows on its own page — and the rows the platform chip has cut.
  RecorderJoinedRoomsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recorderJoinedRoomsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recorderJoinedRoomsHash();

  @$internal
  @override
  $ProviderElement<Map<String, LiveRoom>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Map<String, LiveRoom> create(Ref ref) {
    return recorderJoinedRooms(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, LiveRoom> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, LiveRoom>>(value),
    );
  }
}

String _$recorderJoinedRoomsHash() =>
    r'd0881a146dbd44e89a3a2c7af59c6615458b927f';

/// The tasks one recording centre owns.

@ProviderFor(recorderScopedTasks)
final recorderScopedTasksProvider = RecorderScopedTasksFamily._();

/// The tasks one recording centre owns.

final class RecorderScopedTasksProvider
    extends
        $FunctionalProvider<
          List<RecordingTask>,
          List<RecordingTask>,
          List<RecordingTask>
        >
    with $Provider<List<RecordingTask>> {
  /// The tasks one recording centre owns.
  RecorderScopedTasksProvider._({
    required RecorderScopedTasksFamily super.from,
    required RecordingPageScope super.argument,
  }) : super(
         retry: null,
         name: r'recorderScopedTasksProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$recorderScopedTasksHash();

  @override
  String toString() {
    return r'recorderScopedTasksProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<List<RecordingTask>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<RecordingTask> create(Ref ref) {
    final argument = this.argument as RecordingPageScope;
    return recorderScopedTasks(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<RecordingTask> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<RecordingTask>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is RecorderScopedTasksProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$recorderScopedTasksHash() =>
    r'2f6f611bb7f3cd2931b601c2ac420119e92d669c';

/// The tasks one recording centre owns.

final class RecorderScopedTasksFamily extends $Family
    with $FunctionalFamilyOverride<List<RecordingTask>, RecordingPageScope> {
  RecorderScopedTasksFamily._()
    : super(
        retry: null,
        name: r'recorderScopedTasksProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// The tasks one recording centre owns.

  RecorderScopedTasksProvider call(RecordingPageScope scope) =>
      RecorderScopedTasksProvider._(argument: scope, from: this);

  @override
  String toString() => r'recorderScopedTasksProvider';
}

/// The structural task rows one recording centre owns.

@ProviderFor(recorderScopedTaskStructures)
final recorderScopedTaskStructuresProvider =
    RecorderScopedTaskStructuresFamily._();

/// The structural task rows one recording centre owns.

final class RecorderScopedTaskStructuresProvider
    extends
        $FunctionalProvider<
          List<RecorderTaskStructure>,
          List<RecorderTaskStructure>,
          List<RecorderTaskStructure>
        >
    with $Provider<List<RecorderTaskStructure>> {
  /// The structural task rows one recording centre owns.
  RecorderScopedTaskStructuresProvider._({
    required RecorderScopedTaskStructuresFamily super.from,
    required RecordingPageScope super.argument,
  }) : super(
         retry: null,
         name: r'recorderScopedTaskStructuresProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$recorderScopedTaskStructuresHash();

  @override
  String toString() {
    return r'recorderScopedTaskStructuresProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<List<RecorderTaskStructure>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<RecorderTaskStructure> create(Ref ref) {
    final argument = this.argument as RecordingPageScope;
    return recorderScopedTaskStructures(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<RecorderTaskStructure> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<RecorderTaskStructure>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is RecorderScopedTaskStructuresProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$recorderScopedTaskStructuresHash() =>
    r'47e554f542654c4fd1b187861e9f5f54d1066bc0';

/// The structural task rows one recording centre owns.

final class RecorderScopedTaskStructuresFamily extends $Family
    with
        $FunctionalFamilyOverride<
          List<RecorderTaskStructure>,
          RecordingPageScope
        > {
  RecorderScopedTaskStructuresFamily._()
    : super(
        retry: null,
        name: r'recorderScopedTaskStructuresProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// The structural task rows one recording centre owns.

  RecorderScopedTaskStructuresProvider call(RecordingPageScope scope) =>
      RecorderScopedTaskStructuresProvider._(argument: scope, from: this);

  @override
  String toString() => r'recorderScopedTaskStructuresProvider';
}

/// The structural live rows under the centre's platform filter.

@ProviderFor(recorderScopedListedTaskStructures)
final recorderScopedListedTaskStructuresProvider =
    RecorderScopedListedTaskStructuresFamily._();

/// The structural live rows under the centre's platform filter.

final class RecorderScopedListedTaskStructuresProvider
    extends
        $FunctionalProvider<
          List<RecorderTaskStructure>,
          List<RecorderTaskStructure>,
          List<RecorderTaskStructure>
        >
    with $Provider<List<RecorderTaskStructure>> {
  /// The structural live rows under the centre's platform filter.
  RecorderScopedListedTaskStructuresProvider._({
    required RecorderScopedListedTaskStructuresFamily super.from,
    required RecordingPageScope super.argument,
  }) : super(
         retry: null,
         name: r'recorderScopedListedTaskStructuresProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() =>
      _$recorderScopedListedTaskStructuresHash();

  @override
  String toString() {
    return r'recorderScopedListedTaskStructuresProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<List<RecorderTaskStructure>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<RecorderTaskStructure> create(Ref ref) {
    final argument = this.argument as RecordingPageScope;
    return recorderScopedListedTaskStructures(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<RecorderTaskStructure> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<RecorderTaskStructure>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is RecorderScopedListedTaskStructuresProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$recorderScopedListedTaskStructuresHash() =>
    r'4d76b2c4a1c13e05f760ed8e1c93b2a409cfb324';

/// The structural live rows under the centre's platform filter.

final class RecorderScopedListedTaskStructuresFamily extends $Family
    with
        $FunctionalFamilyOverride<
          List<RecorderTaskStructure>,
          RecordingPageScope
        > {
  RecorderScopedListedTaskStructuresFamily._()
    : super(
        retry: null,
        name: r'recorderScopedListedTaskStructuresProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// The structural live rows under the centre's platform filter.

  RecorderScopedListedTaskStructuresProvider call(RecordingPageScope scope) =>
      RecorderScopedListedTaskStructuresProvider._(argument: scope, from: this);

  @override
  String toString() => r'recorderScopedListedTaskStructuresProvider';
}
