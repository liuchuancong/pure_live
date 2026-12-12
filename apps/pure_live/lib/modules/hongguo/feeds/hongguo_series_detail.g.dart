// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hongguo_series_detail.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// One series' detail, one slot per series id — the page's own read moved
/// here so the page holds no network asks (the module norm: pages read
/// state, controllers read the wire). A family slot keeps its answer while
/// its page lives under a pushed player route, and a return to the page
/// finds the detail it left; a closed page drops the slot, and a fresh
/// visit asks again.

@ProviderFor(HongguoSeriesDetailController)
final hongguoSeriesDetailProvider = HongguoSeriesDetailControllerFamily._();

/// One series' detail, one slot per series id — the page's own read moved
/// here so the page holds no network asks (the module norm: pages read
/// state, controllers read the wire). A family slot keeps its answer while
/// its page lives under a pushed player route, and a return to the page
/// finds the detail it left; a closed page drops the slot, and a fresh
/// visit asks again.
final class HongguoSeriesDetailControllerProvider
    extends
        $NotifierProvider<
          HongguoSeriesDetailController,
          HongguoSeriesDetailState
        > {
  /// One series' detail, one slot per series id — the page's own read moved
  /// here so the page holds no network asks (the module norm: pages read
  /// state, controllers read the wire). A family slot keeps its answer while
  /// its page lives under a pushed player route, and a return to the page
  /// finds the detail it left; a closed page drops the slot, and a fresh
  /// visit asks again.
  HongguoSeriesDetailControllerProvider._({
    required HongguoSeriesDetailControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'hongguoSeriesDetailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$hongguoSeriesDetailControllerHash();

  @override
  String toString() {
    return r'hongguoSeriesDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  HongguoSeriesDetailController create() => HongguoSeriesDetailController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoSeriesDetailState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoSeriesDetailState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is HongguoSeriesDetailControllerProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$hongguoSeriesDetailControllerHash() =>
    r'ff4c3a61cc76bc698aa03f437a680d8c255a3847';

/// One series' detail, one slot per series id — the page's own read moved
/// here so the page holds no network asks (the module norm: pages read
/// state, controllers read the wire). A family slot keeps its answer while
/// its page lives under a pushed player route, and a return to the page
/// finds the detail it left; a closed page drops the slot, and a fresh
/// visit asks again.

final class HongguoSeriesDetailControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          HongguoSeriesDetailController,
          HongguoSeriesDetailState,
          HongguoSeriesDetailState,
          HongguoSeriesDetailState,
          String
        > {
  HongguoSeriesDetailControllerFamily._()
    : super(
        retry: null,
        name: r'hongguoSeriesDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One series' detail, one slot per series id — the page's own read moved
  /// here so the page holds no network asks (the module norm: pages read
  /// state, controllers read the wire). A family slot keeps its answer while
  /// its page lives under a pushed player route, and a return to the page
  /// finds the detail it left; a closed page drops the slot, and a fresh
  /// visit asks again.

  HongguoSeriesDetailControllerProvider call(String seriesId) =>
      HongguoSeriesDetailControllerProvider._(argument: seriesId, from: this);

  @override
  String toString() => r'hongguoSeriesDetailProvider';
}

/// One series' detail, one slot per series id — the page's own read moved
/// here so the page holds no network asks (the module norm: pages read
/// state, controllers read the wire). A family slot keeps its answer while
/// its page lives under a pushed player route, and a return to the page
/// finds the detail it left; a closed page drops the slot, and a fresh
/// visit asks again.

abstract class _$HongguoSeriesDetailController
    extends $Notifier<HongguoSeriesDetailState> {
  late final _$args = ref.$arg as String;
  String get seriesId => _$args;

  HongguoSeriesDetailState build(String seriesId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<HongguoSeriesDetailState, HongguoSeriesDetailState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HongguoSeriesDetailState, HongguoSeriesDetailState>,
              HongguoSeriesDetailState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// The episodes rail's width: the seam's drags land here, shown while they
/// run and stored when they end, so the next series — and the player's own
/// episodes rail — opens at the width the viewer left.

@ProviderFor(HongguoSeriesRailWidthController)
final hongguoSeriesRailWidthProvider =
    HongguoSeriesRailWidthControllerProvider._();

/// The episodes rail's width: the seam's drags land here, shown while they
/// run and stored when they end, so the next series — and the player's own
/// episodes rail — opens at the width the viewer left.
final class HongguoSeriesRailWidthControllerProvider
    extends $NotifierProvider<HongguoSeriesRailWidthController, double> {
  /// The episodes rail's width: the seam's drags land here, shown while they
  /// run and stored when they end, so the next series — and the player's own
  /// episodes rail — opens at the width the viewer left.
  HongguoSeriesRailWidthControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoSeriesRailWidthProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoSeriesRailWidthControllerHash();

  @$internal
  @override
  HongguoSeriesRailWidthController create() =>
      HongguoSeriesRailWidthController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(double value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<double>(value),
    );
  }
}

String _$hongguoSeriesRailWidthControllerHash() =>
    r'eb8db896670c08793298d9471418e9922f2041c8';

/// The episodes rail's width: the seam's drags land here, shown while they
/// run and stored when they end, so the next series — and the player's own
/// episodes rail — opens at the width the viewer left.

abstract class _$HongguoSeriesRailWidthController extends $Notifier<double> {
  double build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<double, double>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<double, double>,
              double,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
