import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:pure_live/modules/hongguo/client/hongguo_client.dart' show hongguoClientProvider, hongguoFailureText;
import 'package:pure_live/modules/hongguo/library/hongguo_library.dart';
import 'package:pure_live/modules/hongguo/models/hongguo_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'hongguo_series_detail.g.dart';

/// One series' detail read: what the detail endpoint answered, whether an
/// ask is in flight, and the failure's own words when it refused.
typedef HongguoSeriesDetailState = ({HongguoSeriesDetail? detail, bool loading, String? error});

const HongguoSeriesDetailState _idleDetail = (detail: null, loading: false, error: null);

/// One series' detail, one slot per series id — the page's own read moved
/// here so the page holds no network asks (the module norm: pages read
/// state, controllers read the wire). A family slot keeps its answer while
/// its page lives under a pushed player route, and a return to the page
/// finds the detail it left; a closed page drops the slot, and a fresh
/// visit asks again.
@Riverpod(name: 'hongguoSeriesDetailProvider')
final class HongguoSeriesDetailController extends _$HongguoSeriesDetailController {
  /// The ask this slot has let out: a newer ask wins over an older one, the
  /// feeds' own generation rule — a retry tapped twice does not interleave
  /// two state writes.
  int _generation = 0;

  @override
  HongguoSeriesDetailState build(String seriesId) => _idleDetail;

  /// Reads the series once per visit: a read in flight or answered keeps
  /// its answer, the page's own one-ask-per-mount rule.
  Future<void> open() async {
    if (state.loading || state.detail != null) return;
    await _read();
  }

  /// Runs the ask again — the failure pane's retry and the grid's pull.
  Future<void> retry() => _read();

  Future<void> _read() async {
    final generation = ++_generation;
    state = (detail: state.detail, loading: true, error: null);
    try {
      final detail = await ref.read(hongguoClientProvider).detail(seriesId);
      if (!ref.mounted || generation != _generation) return;
      // Opening the series is the shelf's acknowledgement: the `新增 N 集`
      // line on the card stops at what was read.
      ref.read(hongguoLibraryProvider.notifier).acknowledgeUpdates(seriesId);
      state = (detail: detail, loading: false, error: null);
    } on Object catch (error) {
      if (!ref.mounted || generation != _generation) return;
      state = (detail: null, loading: false, error: hongguoFailureText(error));
    }
  }
}

/// How wide the episodes rail may be dragged, and where it starts — the
/// huya video column's measures, applied to the series' own rail.
const double kHongguoSeriesRailMin = 280;
const double kHongguoSeriesRailMax = 520;
const double kHongguoSeriesRailDefault = 340;

/// The stage's own floor: however wide the window, the reading column keeps
/// at least this much before the rail takes its share.
const double kHongguoSeriesRailStageFloor = 420;

const String _kSeriesRailWidthKey = 'hongguo.seriesRailWidth';

/// The episodes rail's width: the seam's drags land here, shown while they
/// run and stored when they end, so the next series — and the player's own
/// episodes rail — opens at the width the viewer left.
@Riverpod(name: 'hongguoSeriesRailWidthProvider')
base class HongguoSeriesRailWidthController extends _$HongguoSeriesRailWidthController {
  @override
  double build() {
    try {
      return (StoragePrefs.getDouble(_kSeriesRailWidthKey) ?? kHongguoSeriesRailDefault).clamp(
        kHongguoSeriesRailMin,
        kHongguoSeriesRailMax,
      );
    } on Object {
      return kHongguoSeriesRailDefault;
    }
  }

  /// The width while the seam is being dragged — shown, not stored.
  void preview(double value) {
    state = value.clamp(kHongguoSeriesRailMin, kHongguoSeriesRailMax);
  }

  /// The width a drag ended on — shown and stored.
  Future<void> set(double value) async {
    final next = value.clamp(kHongguoSeriesRailMin, kHongguoSeriesRailMax);
    state = next;
    try {
      await StoragePrefs.setDouble(_kSeriesRailWidthKey, next);
    } on Object {
      // The width is a preference; a closed store loses it.
    }
  }
}
