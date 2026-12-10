// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recorder_search_handoff.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The word the toolbar's search hands the recorder page: the page opens
/// the room search picker on it and adds the picked room as a task. Taken
/// once on arrival; null is nothing waiting.

@ProviderFor(RecorderSearchHandoffController)
final recorderSearchHandoffProvider =
    RecorderSearchHandoffControllerProvider._();

/// The word the toolbar's search hands the recorder page: the page opens
/// the room search picker on it and adds the picked room as a task. Taken
/// once on arrival; null is nothing waiting.
final class RecorderSearchHandoffControllerProvider
    extends $NotifierProvider<RecorderSearchHandoffController, String?> {
  /// The word the toolbar's search hands the recorder page: the page opens
  /// the room search picker on it and adds the picked room as a task. Taken
  /// once on arrival; null is nothing waiting.
  RecorderSearchHandoffControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recorderSearchHandoffProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recorderSearchHandoffControllerHash();

  @$internal
  @override
  RecorderSearchHandoffController create() => RecorderSearchHandoffController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$recorderSearchHandoffControllerHash() =>
    r'10cdb099287e4d0b7f064d0e7ef23a0ffd946afd';

/// The word the toolbar's search hands the recorder page: the page opens
/// the room search picker on it and adds the picked room as a task. Taken
/// once on arrival; null is nothing waiting.

abstract class _$RecorderSearchHandoffController extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The centre's own page, published for the shell's toolbar.

@ProviderFor(RecorderCenterTabController)
final recorderCenterTabProvider = RecorderCenterTabControllerFamily._();

/// The centre's own page, published for the shell's toolbar.
final class RecorderCenterTabControllerProvider
    extends $NotifierProvider<RecorderCenterTabController, RecorderCenterTab> {
  /// The centre's own page, published for the shell's toolbar.
  RecorderCenterTabControllerProvider._({
    required RecorderCenterTabControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'recorderCenterTabProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$recorderCenterTabControllerHash();

  @override
  String toString() {
    return r'recorderCenterTabProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  RecorderCenterTabController create() => RecorderCenterTabController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RecorderCenterTab value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RecorderCenterTab>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is RecorderCenterTabControllerProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$recorderCenterTabControllerHash() =>
    r'be32b93ce21df6135d5e74f6b6db386b0df67ef9';

/// The centre's own page, published for the shell's toolbar.

final class RecorderCenterTabControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          RecorderCenterTabController,
          RecorderCenterTab,
          RecorderCenterTab,
          RecorderCenterTab,
          String
        > {
  RecorderCenterTabControllerFamily._()
    : super(
        retry: null,
        name: r'recorderCenterTabProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// The centre's own page, published for the shell's toolbar.

  RecorderCenterTabControllerProvider call(String scope) =>
      RecorderCenterTabControllerProvider._(argument: scope, from: this);

  @override
  String toString() => r'recorderCenterTabProvider';
}

/// The centre's own page, published for the shell's toolbar.

abstract class _$RecorderCenterTabController
    extends $Notifier<RecorderCenterTab> {
  late final _$args = ref.$arg as String;
  String get scope => _$args;

  RecorderCenterTab build(String scope);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<RecorderCenterTab, RecorderCenterTab>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<RecorderCenterTab, RecorderCenterTab>,
              RecorderCenterTab,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
