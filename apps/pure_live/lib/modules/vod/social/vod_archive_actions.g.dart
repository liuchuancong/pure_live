// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vod_archive_actions.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The signed-in viewer's verdicts on one archive, and the writes that
/// change them.
///
/// Every write lands on the state first and is put back if the station
/// refuses it, so the row never waits on the network to answer a press. The
/// first read asks the station's three verdict endpoints at once, each on
/// its own: a verdict the station would not give stays unknown without
/// hiding the other two. The viewer's own like is the one the station only
/// remembers for a while (`has/like` says "recently"), which is the
/// station's own limit and not this shelf's to correct.

@ProviderFor(VodArchiveActionsController)
final vodArchiveActionsProvider = VodArchiveActionsControllerFamily._();

/// The signed-in viewer's verdicts on one archive, and the writes that
/// change them.
///
/// Every write lands on the state first and is put back if the station
/// refuses it, so the row never waits on the network to answer a press. The
/// first read asks the station's three verdict endpoints at once, each on
/// its own: a verdict the station would not give stays unknown without
/// hiding the other two. The viewer's own like is the one the station only
/// remembers for a while (`has/like` says "recently"), which is the
/// station's own limit and not this shelf's to correct.
final class VodArchiveActionsControllerProvider
    extends
        $NotifierProvider<VodArchiveActionsController, VodArchiveActionsState> {
  /// The signed-in viewer's verdicts on one archive, and the writes that
  /// change them.
  ///
  /// Every write lands on the state first and is put back if the station
  /// refuses it, so the row never waits on the network to answer a press. The
  /// first read asks the station's three verdict endpoints at once, each on
  /// its own: a verdict the station would not give stays unknown without
  /// hiding the other two. The viewer's own like is the one the station only
  /// remembers for a while (`has/like` says "recently"), which is the
  /// station's own limit and not this shelf's to correct.
  VodArchiveActionsControllerProvider._({
    required VodArchiveActionsControllerFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'vodArchiveActionsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$vodArchiveActionsControllerHash();

  @override
  String toString() {
    return r'vodArchiveActionsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  VodArchiveActionsController create() => VodArchiveActionsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VodArchiveActionsState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VodArchiveActionsState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is VodArchiveActionsControllerProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$vodArchiveActionsControllerHash() =>
    r'a63b06ed80c4e0f0c864c1f5a3388371ffa8fdde';

/// The signed-in viewer's verdicts on one archive, and the writes that
/// change them.
///
/// Every write lands on the state first and is put back if the station
/// refuses it, so the row never waits on the network to answer a press. The
/// first read asks the station's three verdict endpoints at once, each on
/// its own: a verdict the station would not give stays unknown without
/// hiding the other two. The viewer's own like is the one the station only
/// remembers for a while (`has/like` says "recently"), which is the
/// station's own limit and not this shelf's to correct.

final class VodArchiveActionsControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          VodArchiveActionsController,
          VodArchiveActionsState,
          VodArchiveActionsState,
          VodArchiveActionsState,
          int
        > {
  VodArchiveActionsControllerFamily._()
    : super(
        retry: null,
        name: r'vodArchiveActionsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The signed-in viewer's verdicts on one archive, and the writes that
  /// change them.
  ///
  /// Every write lands on the state first and is put back if the station
  /// refuses it, so the row never waits on the network to answer a press. The
  /// first read asks the station's three verdict endpoints at once, each on
  /// its own: a verdict the station would not give stays unknown without
  /// hiding the other two. The viewer's own like is the one the station only
  /// remembers for a while (`has/like` says "recently"), which is the
  /// station's own limit and not this shelf's to correct.

  VodArchiveActionsControllerProvider call(int aid) =>
      VodArchiveActionsControllerProvider._(argument: aid, from: this);

  @override
  String toString() => r'vodArchiveActionsProvider';
}

/// The signed-in viewer's verdicts on one archive, and the writes that
/// change them.
///
/// Every write lands on the state first and is put back if the station
/// refuses it, so the row never waits on the network to answer a press. The
/// first read asks the station's three verdict endpoints at once, each on
/// its own: a verdict the station would not give stays unknown without
/// hiding the other two. The viewer's own like is the one the station only
/// remembers for a while (`has/like` says "recently"), which is the
/// station's own limit and not this shelf's to correct.

abstract class _$VodArchiveActionsController
    extends $Notifier<VodArchiveActionsState> {
  late final _$args = ref.$arg as int;
  int get aid => _$args;

  VodArchiveActionsState build(int aid);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<VodArchiveActionsState, VodArchiveActionsState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VodArchiveActionsState, VodArchiveActionsState>,
              VodArchiveActionsState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// The signed-in viewer's own folders, asked about [aid] at the same time:
/// every folder answers whether it already holds that archive — the
/// pre-check the folder picker starts from. A guest gets an empty answer.

@ProviderFor(vodFavFoldersFor)
final vodFavFoldersForProvider = VodFavFoldersForFamily._();

/// The signed-in viewer's own folders, asked about [aid] at the same time:
/// every folder answers whether it already holds that archive — the
/// pre-check the folder picker starts from. A guest gets an empty answer.

final class VodFavFoldersForProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<VodFavFolder>>,
          List<VodFavFolder>,
          FutureOr<List<VodFavFolder>>
        >
    with
        $FutureModifier<List<VodFavFolder>>,
        $FutureProvider<List<VodFavFolder>> {
  /// The signed-in viewer's own folders, asked about [aid] at the same time:
  /// every folder answers whether it already holds that archive — the
  /// pre-check the folder picker starts from. A guest gets an empty answer.
  VodFavFoldersForProvider._({
    required VodFavFoldersForFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'vodFavFoldersForProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$vodFavFoldersForHash();

  @override
  String toString() {
    return r'vodFavFoldersForProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<VodFavFolder>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<VodFavFolder>> create(Ref ref) {
    final argument = this.argument as int;
    return vodFavFoldersFor(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is VodFavFoldersForProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$vodFavFoldersForHash() => r'4da0c1a65818e6401830041840151e08f514529b';

/// The signed-in viewer's own folders, asked about [aid] at the same time:
/// every folder answers whether it already holds that archive — the
/// pre-check the folder picker starts from. A guest gets an empty answer.

final class VodFavFoldersForFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<VodFavFolder>>, int> {
  VodFavFoldersForFamily._()
    : super(
        retry: null,
        name: r'vodFavFoldersForProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The signed-in viewer's own folders, asked about [aid] at the same time:
  /// every folder answers whether it already holds that archive — the
  /// pre-check the folder picker starts from. A guest gets an empty answer.

  VodFavFoldersForProvider call(int aid) =>
      VodFavFoldersForProvider._(argument: aid, from: this);

  @override
  String toString() => r'vodFavFoldersForProvider';
}
