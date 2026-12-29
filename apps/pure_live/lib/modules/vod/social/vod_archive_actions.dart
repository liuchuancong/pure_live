import 'dart:async' show unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_sites/live_sites.dart' show SiteIds;
import 'package:live_vod/live_vod.dart';
import 'package:pure_live/features/account/core/account_providers.dart' show accountsProvider;
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show kVodFetchTimeout, vodClientProvider;
import 'package:pure_live/modules/vod/social/vod_social.dart' show vodAccountProvider;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'vod_archive_actions.g.dart';

/// One archive's verdicts as the signed-in viewer left them — whether they
/// liked it, how many coins they gave it, whether they saved it — and how
/// far the counts on screen have moved from the detail's own figures since
/// the page opened. The verdicts are null until the station has answered,
/// and stay null for a viewer whose credential cannot write.
typedef VodArchiveActionsState = ({
  bool? liked,
  int coined,
  bool? favoured,
  bool busy,
  int likeDelta,
  int coinDelta,
  int favouriteDelta,
  int shareDelta,
});

VodArchiveActionsState _actionsInitial() =>
    (liked: null, coined: 0, favoured: null, busy: false, likeDelta: 0, coinDelta: 0, favouriteDelta: 0, shareDelta: 0);

/// Asks one verdict and answers null when the station would not say.
Future<T?> _quietly<T>(Future<T> ask) async {
  try {
    return await ask.timeout(kVodFetchTimeout);
  } on Object {
    return null;
  }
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
@Riverpod(name: 'vodArchiveActionsProvider')
final class VodArchiveActionsController extends _$VodArchiveActionsController {
  int _generation = 0;

  @override
  VodArchiveActionsState build(int aid) {
    ref.watch(accountsProvider.select((accounts) => accounts.credentials[SiteIds.bilibili]?.userId));
    _generation++;
    final client = ref.read(vodClientProvider);
    if (!client.canWrite) return _actionsInitial();
    unawaited(_read(client, ++_generation));
    return _actionsInitial();
  }

  Future<void> _read(BilibiliVodClient client, int generation) async {
    final likedAsk = _quietly(client.hasLiked(aid: aid));
    final coinedAsk = _quietly(client.coinsGiven(aid: aid));
    final favouredAsk = _quietly(client.isFavoured(aid: aid));
    final liked = await likedAsk;
    final coined = await coinedAsk;
    final favoured = await favouredAsk;
    // A write that landed while the read was under way stepped the
    // generation; one still under way owns the state until it answers.
    if (!ref.mounted || generation != _generation || state.busy) return;
    state = _with(state, liked: liked, coined: coined ?? state.coined, favoured: favoured);
  }

  /// A write landed: every read started before it is stale. The verdicts a
  /// fresh read could still fill in are asked for again.
  void _landed() {
    if (state.liked == null || state.favoured == null) {
      unawaited(_read(ref.read(vodClientProvider), ++_generation));
    } else {
      _generation++;
    }
  }

  /// Reads the verdicts again when the first read did not answer.
  Future<void> reload() {
    final client = ref.read(vodClientProvider);
    if (!client.canWrite) return Future<void>.value();
    return _read(client, ++_generation);
  }

  /// Flips the viewer's like: the flip lands at once, and the endpoint's
  /// refusal puts it back and rethrows for the page's toast.
  Future<void> toggleLike() async {
    if (state.busy) return;
    final previous = state;
    final next = !(previous.liked ?? false);
    state = _with(previous, liked: next, likeDelta: previous.likeDelta + (next ? 1 : -1), busy: true);
    try {
      await ref.read(vodClientProvider).setLike(aid: aid, like: next).timeout(kVodFetchTimeout);
      if (!ref.mounted) return;
      state = _with(state, busy: false);
      _landed();
    } on Object {
      if (!ref.mounted) rethrow;
      // The refusal puts back exactly what the flip replaced: a first read
      // that had not answered yet goes back to unknown, not to a definite
      // "not liked" nobody confirmed — and a fresh read asks again.
      state = previous;
      unawaited(_read(ref.read(vodClientProvider), ++_generation));
      rethrow;
    }
  }

  /// Gives the archive [multiply] coins (one or two), liking it on the way
  /// when [selectLike] says so. Coins are spent once: a refused ask leaves
  /// the count where it stood.
  Future<void> giveCoin(int multiply, {required bool selectLike}) async {
    if (state.busy || state.coined >= 2) return;
    final coins = multiply.clamp(1, 2 - state.coined);
    state = _with(state, busy: true);
    try {
      await ref
          .read(vodClientProvider)
          .setCoin(aid: aid, multiply: coins, selectLike: selectLike)
          .timeout(kVodFetchTimeout);
      if (!ref.mounted) return;
      final likes = selectLike && state.liked != true;
      state = _with(
        state,
        coined: (state.coined + coins).clamp(0, 2),
        coinDelta: state.coinDelta + coins,
        liked: likes ? true : state.liked,
        likeDelta: state.likeDelta + (likes ? 1 : 0),
        busy: false,
      );
      _landed();
    } on Object {
      if (!ref.mounted) rethrow;
      state = _with(state, busy: false);
      rethrow;
    }
  }

  /// The 一键三连: like, two coins and a save to the default folder, in the
  /// station's own call. Its answer says which of the three landed.
  Future<VodTripleResult> triple() async {
    if (state.busy) throw StateError('a verdict write is already under way');
    state = _with(state, busy: true);
    try {
      final result = await ref.read(vodClientProvider).triple(aid: aid).timeout(kVodFetchTimeout);
      if (!ref.mounted) return result;
      final likes = result.like && state.liked != true;
      final saves = result.fav && state.favoured != true;
      final coins = result.coin ? result.coins.clamp(0, 2 - state.coined) : 0;
      state = _with(
        state,
        liked: result.like ? true : state.liked,
        likeDelta: state.likeDelta + (likes ? 1 : 0),
        coined: state.coined + coins,
        coinDelta: state.coinDelta + coins,
        favoured: result.fav ? true : state.favoured,
        favouriteDelta: state.favouriteDelta + (saves ? 1 : 0),
        busy: false,
      );
      _landed();
      return result;
    } on Object {
      if (!ref.mounted) rethrow;
      state = _with(state, busy: false);
      rethrow;
    }
  }

  /// Saves the archive to the folders in [add] and takes it out of the ones
  /// in [remove]; the station's own `favoured` answers what is left.
  Future<void> setFavourite({required Set<int> add, required Set<int> remove}) async {
    if (state.busy) return;
    final previous = state;
    state = _with(state, busy: true);
    try {
      final client = ref.read(vodClientProvider);
      await client.setFavourite(aid: aid, add: add, remove: remove).timeout(kVodFetchTimeout);
      if (!ref.mounted) return;
      final favoured =
          (await _quietly(client.isFavoured(aid: aid))) ??
          (add.isNotEmpty ? true : (remove.isNotEmpty ? false : previous.favoured));
      if (!ref.mounted) return;
      final was = previous.favoured ?? false;
      state = _with(
        state,
        favoured: favoured,
        favouriteDelta: previous.favouriteDelta + ((favoured == true ? 1 : 0) - (was ? 1 : 0)),
        busy: false,
      );
      _landed();
    } on Object {
      if (!ref.mounted) rethrow;
      state = previous;
      rethrow;
    }
  }

  /// Counts a share, as the station counts it — once per viewer. Best
  /// effort: a refusal leaves the count where it stood and answers null.
  Future<int?> reportShare() async {
    final count = await _quietly(ref.read(vodClientProvider).reportShare(aid: aid));
    if (!ref.mounted) return count;
    state = _with(state, shareDelta: state.shareDelta < 1 ? 1 : state.shareDelta);
    return count;
  }

  /// The page re-read the archive's figures and carries the viewer's writes
  /// in them already (it keeps the greater of the two readings), so the
  /// deltas that stood in for the station's answer step aside.
  void adoptFigures() {
    if (!ref.mounted) return;
    state = _with(state, likeDelta: 0, coinDelta: 0, favouriteDelta: 0, shareDelta: 0);
  }

  VodArchiveActionsState _with(
    VodArchiveActionsState from, {
    bool? liked,
    int? coined,
    bool? favoured,
    bool? busy,
    int? likeDelta,
    int? coinDelta,
    int? favouriteDelta,
    int? shareDelta,
  }) => (
    liked: liked ?? from.liked,
    coined: coined ?? from.coined,
    favoured: favoured ?? from.favoured,
    busy: busy ?? from.busy,
    likeDelta: likeDelta ?? from.likeDelta,
    coinDelta: coinDelta ?? from.coinDelta,
    favouriteDelta: favouriteDelta ?? from.favouriteDelta,
    shareDelta: shareDelta ?? from.shareDelta,
  );
}

/// The signed-in viewer's own folders, asked about [aid] at the same time:
/// every folder answers whether it already holds that archive — the
/// pre-check the folder picker starts from. A guest gets an empty answer.
@riverpod
Future<List<VodFavFolder>> vodFavFoldersFor(Ref ref, int aid) async {
  final account = await ref.watch(vodAccountProvider.future);
  final mid = account.mid;
  if (!account.isLogin || mid == null) return const [];
  return await ref.watch(vodClientProvider).createdFavFolders(mid, rid: aid);
}
