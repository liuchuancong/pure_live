// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vod_pgc.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The cinema's catalogues, cached per season type.
///
/// A catalogue is cursored rather than paged: each answer names the cursor
/// the next one asks with, and the walk ends when the catalogue says so or
/// when a cursor repeats (a catalogue cannot be walked in place).

@ProviderFor(VodPgcController)
final vodPgcProvider = VodPgcControllerProvider._();

/// The cinema's catalogues, cached per season type.
///
/// A catalogue is cursored rather than paged: each answer names the cursor
/// the next one asks with, and the walk ends when the catalogue says so or
/// when a cursor repeats (a catalogue cannot be walked in place).
final class VodPgcControllerProvider
    extends $NotifierProvider<VodPgcController, Map<int, VodSeasonFeedState>> {
  /// The cinema's catalogues, cached per season type.
  ///
  /// A catalogue is cursored rather than paged: each answer names the cursor
  /// the next one asks with, and the walk ends when the catalogue says so or
  /// when a cursor repeats (a catalogue cannot be walked in place).
  VodPgcControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodPgcProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodPgcControllerHash();

  @$internal
  @override
  VodPgcController create() => VodPgcController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<int, VodSeasonFeedState> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<int, VodSeasonFeedState>>(value),
    );
  }
}

String _$vodPgcControllerHash() => r'a3a4c1ab85124b2b5bf5cf11a1d0c95c6eafc71f';

/// The cinema's catalogues, cached per season type.
///
/// A catalogue is cursored rather than paged: each answer names the cursor
/// the next one asks with, and the walk ends when the catalogue says so or
/// when a cursor repeats (a catalogue cannot be walked in place).

abstract class _$VodPgcController
    extends $Notifier<Map<int, VodSeasonFeedState>> {
  Map<int, VodSeasonFeedState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<Map<int, VodSeasonFeedState>, Map<int, VodSeasonFeedState>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                Map<int, VodSeasonFeedState>,
                Map<int, VodSeasonFeedState>
              >,
              Map<int, VodSeasonFeedState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// One season's page: blurb, episodes and whether the viewer follows it.

@ProviderFor(vodSeasonDetail)
final vodSeasonDetailProvider = VodSeasonDetailFamily._();

/// One season's page: blurb, episodes and whether the viewer follows it.

final class VodSeasonDetailProvider
    extends
        $FunctionalProvider<
          AsyncValue<VodSeasonDetail>,
          VodSeasonDetail,
          FutureOr<VodSeasonDetail>
        >
    with $FutureModifier<VodSeasonDetail>, $FutureProvider<VodSeasonDetail> {
  /// One season's page: blurb, episodes and whether the viewer follows it.
  VodSeasonDetailProvider._({
    required VodSeasonDetailFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'vodSeasonDetailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$vodSeasonDetailHash();

  @override
  String toString() {
    return r'vodSeasonDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<VodSeasonDetail> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<VodSeasonDetail> create(Ref ref) {
    final argument = this.argument as int;
    return vodSeasonDetail(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is VodSeasonDetailProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$vodSeasonDetailHash() => r'689c44b99b33bd5cf2ceb71ef85d2d98574824da';

/// One season's page: blurb, episodes and whether the viewer follows it.

final class VodSeasonDetailFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<VodSeasonDetail>, int> {
  VodSeasonDetailFamily._()
    : super(
        retry: null,
        name: r'vodSeasonDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One season's page: blurb, episodes and whether the viewer follows it.

  VodSeasonDetailProvider call(int seasonId) =>
      VodSeasonDetailProvider._(argument: seasonId, from: this);

  @override
  String toString() => r'vodSeasonDetailProvider';
}

/// The season index (`pgc/season/index/result`) of the catalogue [type]
/// under [filter], paged by number — the wall a filtered 影视 page reads
/// where the unfiltered one reads the catalogue's own feed. Each filter is
/// its own provider, so a viewer stepping between filters keeps each
/// reading's pages.

@ProviderFor(VodPgcIndexController)
final vodPgcIndexProvider = VodPgcIndexControllerFamily._();

/// The season index (`pgc/season/index/result`) of the catalogue [type]
/// under [filter], paged by number — the wall a filtered 影视 page reads
/// where the unfiltered one reads the catalogue's own feed. Each filter is
/// its own provider, so a viewer stepping between filters keeps each
/// reading's pages.
final class VodPgcIndexControllerProvider
    extends $NotifierProvider<VodPgcIndexController, VodPgcIndexState> {
  /// The season index (`pgc/season/index/result`) of the catalogue [type]
  /// under [filter], paged by number — the wall a filtered 影视 page reads
  /// where the unfiltered one reads the catalogue's own feed. Each filter is
  /// its own provider, so a viewer stepping between filters keeps each
  /// reading's pages.
  VodPgcIndexControllerProvider._({
    required VodPgcIndexControllerFamily super.from,
    required (int, VodPgcFilter) super.argument,
  }) : super(
         retry: null,
         name: r'vodPgcIndexProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$vodPgcIndexControllerHash();

  @override
  String toString() {
    return r'vodPgcIndexProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  VodPgcIndexController create() => VodPgcIndexController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VodPgcIndexState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VodPgcIndexState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is VodPgcIndexControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$vodPgcIndexControllerHash() =>
    r'2c688226267dc75c5de3e71c9d7264eee14e2d39';

/// The season index (`pgc/season/index/result`) of the catalogue [type]
/// under [filter], paged by number — the wall a filtered 影视 page reads
/// where the unfiltered one reads the catalogue's own feed. Each filter is
/// its own provider, so a viewer stepping between filters keeps each
/// reading's pages.

final class VodPgcIndexControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          VodPgcIndexController,
          VodPgcIndexState,
          VodPgcIndexState,
          VodPgcIndexState,
          (int, VodPgcFilter)
        > {
  VodPgcIndexControllerFamily._()
    : super(
        retry: null,
        name: r'vodPgcIndexProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The season index (`pgc/season/index/result`) of the catalogue [type]
  /// under [filter], paged by number — the wall a filtered 影视 page reads
  /// where the unfiltered one reads the catalogue's own feed. Each filter is
  /// its own provider, so a viewer stepping between filters keeps each
  /// reading's pages.

  VodPgcIndexControllerProvider call(int type, VodPgcFilter filter) =>
      VodPgcIndexControllerProvider._(argument: (type, filter), from: this);

  @override
  String toString() => r'vodPgcIndexProvider';
}

/// The season index (`pgc/season/index/result`) of the catalogue [type]
/// under [filter], paged by number — the wall a filtered 影视 page reads
/// where the unfiltered one reads the catalogue's own feed. Each filter is
/// its own provider, so a viewer stepping between filters keeps each
/// reading's pages.

abstract class _$VodPgcIndexController extends $Notifier<VodPgcIndexState> {
  late final _$args = ref.$arg as (int, VodPgcFilter);
  int get type => _$args.$1;
  VodPgcFilter get filter => _$args.$2;

  VodPgcIndexState build(int type, VodPgcFilter filter);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VodPgcIndexState, VodPgcIndexState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VodPgcIndexState, VodPgcIndexState>,
              VodPgcIndexState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args.$1, _$args.$2));
  }
}

/// The airing schedule (`pgc/web/timeline`) of the catalogue [type] (1 番剧,
/// 3 电影, 4 国创): the days around today, each with the episodes the
/// station airs. A station that would not answer is an empty schedule —
/// the tab then says so, never a failure of its own.

@ProviderFor(vodTimeline)
final vodTimelineProvider = VodTimelineFamily._();

/// The airing schedule (`pgc/web/timeline`) of the catalogue [type] (1 番剧,
/// 3 电影, 4 国创): the days around today, each with the episodes the
/// station airs. A station that would not answer is an empty schedule —
/// the tab then says so, never a failure of its own.

final class VodTimelineProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<VodTimelineDay>>,
          List<VodTimelineDay>,
          FutureOr<List<VodTimelineDay>>
        >
    with
        $FutureModifier<List<VodTimelineDay>>,
        $FutureProvider<List<VodTimelineDay>> {
  /// The airing schedule (`pgc/web/timeline`) of the catalogue [type] (1 番剧,
  /// 3 电影, 4 国创): the days around today, each with the episodes the
  /// station airs. A station that would not answer is an empty schedule —
  /// the tab then says so, never a failure of its own.
  VodTimelineProvider._({
    required VodTimelineFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'vodTimelineProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$vodTimelineHash();

  @override
  String toString() {
    return r'vodTimelineProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<VodTimelineDay>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<VodTimelineDay>> create(Ref ref) {
    final argument = this.argument as int;
    return vodTimeline(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is VodTimelineProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$vodTimelineHash() => r'1e7f608f6a968381fe13051ce8d3f07f5bfe3d1e';

/// The airing schedule (`pgc/web/timeline`) of the catalogue [type] (1 番剧,
/// 3 电影, 4 国创): the days around today, each with the episodes the
/// station airs. A station that would not answer is an empty schedule —
/// the tab then says so, never a failure of its own.

final class VodTimelineFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<VodTimelineDay>>, int> {
  VodTimelineFamily._()
    : super(
        retry: null,
        name: r'vodTimelineProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The airing schedule (`pgc/web/timeline`) of the catalogue [type] (1 番剧,
  /// 3 电影, 4 国创): the days around today, each with the episodes the
  /// station airs. A station that would not answer is an empty schedule —
  /// the tab then says so, never a failure of its own.

  VodTimelineProvider call(int type) =>
      VodTimelineProvider._(argument: type, from: this);

  @override
  String toString() => r'vodTimelineProvider';
}
