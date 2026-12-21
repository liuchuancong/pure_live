import 'dart:async' show StreamSubscription, Timer, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:media_core/media_core.dart';

import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/hongguo/account/hongguo_account_state.dart' show hongguoHomeProvider;
import 'package:pure_live/modules/hongguo/client/hongguo_client.dart'
    show hongguoClientProvider, hongguoFailureText, hongguoPickRendition, hongguoStreamProxyProvider;
import 'package:pure_live/modules/hongguo/covers/hongguo_covers.dart' show hongguoCoverImage;
import 'package:pure_live/modules/hongguo/danmaku/hongguo_danmaku.dart' show hongguoDanmakuSettingsProvider;
import 'package:pure_live/modules/hongguo/decoder/hongguo_decoder.dart' show hongguoDecoderLessonsProvider;
import 'package:pure_live/modules/hongguo/library/hongguo_library.dart'
    show HongguoLibraryController, HongguoWatchProgress, hongguoLibraryProvider;
import 'package:pure_live/modules/hongguo/models/hongguo_models.dart'
    show HongguoEpisode, HongguoSeries, HongguoSeriesDetail;
import 'package:pure_live/modules/hongguo/official/hongguo_official.dart' show HongguoRendition, kHongguoSite;
import 'package:pure_live/modules/hongguo/official/hongguo_proxy.dart' show HongguoStreamProxy;
import 'package:pure_live/modules/hongguo/settings/hongguo_settings.dart' show hongguoSettingsProvider;
import 'package:pure_live/modules/hongguo/social/hongguo_social.dart'
    show HongguoDanmakuController, hongguoDanmakuProvider;
import 'package:pure_live/modules/hongguo/widgets/hongguo_action_rail.dart';
import 'package:pure_live/modules/hongguo/widgets/hongguo_comment_panel.dart' show HongguoCommentPanel;
import 'package:pure_live/modules/hongguo/widgets/hongguo_danmaku_layer.dart' show HongguoDanmakuLayer;
import 'package:pure_live/shared/shared.dart';

/// The station's own feed: the recommendation stream read as full-screen
/// drama cards, one picture playing at a time, the vertical swipe walking
/// the stream the way the poster wall pages it. The compact home's shape —
/// a wide window keeps the wall, where the grid is the right reading (the
/// station's own desktop).
///
/// One handle serves every card: a page change checkpoints the outgoing
/// card's progress, forgets its decrypted address and re-opens the handle
/// on the incoming card's episode — the stream chain the play page runs
/// (detail → ladder → loopback relay), replayed for the glance. An
/// episode's end leads to the next; the last one stands on its final
/// frame. A tap hands the moment to the play page at the position the
/// card holds, and the play page's own checkpoint comes back on top of it.
final class HongguoDramaFeed extends ConsumerStatefulWidget {
  /// Creates the feed.
  const HongguoDramaFeed({super.key});

  @override
  ConsumerState<HongguoDramaFeed> createState() => _HongguoDramaFeedState();
}

final class _HongguoDramaFeedState extends ConsumerState<HongguoDramaFeed> with RouteAware {
  final PageController _page = PageController();
  PlayerKernel? _kernel;
  PlayerHandle? _handle;
  StreamSubscription<PlayerTransportState>? _transportSub;
  StreamSubscription<PlayerAdapterEvent>? _eventSub;
  PlayerTransportState? _transport;

  /// Guards every async leg: a page change, a genre reset or a dispose
  /// invalidates the answers still in flight.
  int _epoch = 0;
  bool _disposed = false;

  /// The card the feed is showing, and its resolved moment.
  int _activeIndex = -1;
  HongguoSeriesDetail? _detail;
  HongguoEpisode? _episode;
  HongguoRendition? _rendition;
  String? _proxyUrl;
  bool _opening = false;
  String? _cardError;

  /// A covered feed is a paused one: the play page over it owns the sound.
  bool _routeCovered = false;
  ModalRoute<void>? _route;
  RouteObserver<ModalRoute<void>>? _routeObserver;

  /// The watch the leaving card checkpoints — a card switch, an episode's
  /// end and the feed's own leave each save, and a playing card saves on a
  /// slow beat so a crash keeps most of the position.
  Timer? _saveTicker;

  /// The danmaku chain's owner, taken at the mount: dispose may not read
  /// `ref`, and the feed's leave stops the walk with whatever it holds.
  /// Taken in [initState] rather than on first use — its only use is the
  /// leave, and a field filled on first use is filled from dispose.
  late final HongguoDanmakuController _danmakuNotifier;

  /// The two the leave still needs — the library the leaving card
  /// checkpoints into and the proxy its address goes back to — the same
  /// rule as the chain's owner: taken at the mount, never from dispose.
  late final HongguoLibraryController _library;
  late final HongguoStreamProxy _proxy;

  @override
  void initState() {
    super.initState();
    _danmakuNotifier = ref.read(hongguoDanmakuProvider.notifier);
    _library = ref.read(hongguoLibraryProvider.notifier);
    _proxy = ref.read(hongguoStreamProxyProvider);
    // A feed mounted onto a stream the provider already holds — a window
    // narrowed over a loaded wall, a tab returned to — opens its first card
    // at once; the listener below only sees changes, not what was there.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_disposed && _activeIndex < 0) _openActiveCard();
    });
    _saveTicker = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted && (_transport?.isPlaying ?? false)) _checkpoint();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is! ModalRoute<void> || identical(route, _route)) return;
    if (_route != null) _routeObserver?.unsubscribe(this);
    _route = route;
    _routeObserver = ref.read(routeObserverProvider);
    _routeObserver!.subscribe(this, route);
  }

  /// Another page covers the feed: the picture pauses rather than playing
  /// under it.
  @override
  void didPushNext() {
    _setRouteCovered(true);
  }

  /// The play page handed the moment back — possibly a different episode or
  /// position now, its own checkpoint written. The same episode follows the
  /// checkpoint with a seek; anything else (another episode, no card yet)
  /// re-resolves the card the library's row names, so the feed and the
  /// player never disagree about where this drama is.
  @override
  void didPopNext() {
    _setRouteCovered(false);
    final series = _activeSeries;
    if (series == null) return;
    final detail = _detail;
    final episode = _episode;
    final handle = _handle;
    final transport = _transport;
    if (detail != null && episode != null && handle != null && transport != null) {
      final progress = ref.read(hongguoLibraryProvider).progressOf(series.seriesId);
      if (progress != null && progress.episodeVid == episode.vid) {
        final target = progress.positionMs / 1000;
        final current = transport.position.inMilliseconds / 1000;
        if ((target - current).abs() > 5) unawaited(handle.seek(Duration(milliseconds: (target * 1000).round())));
        return;
      }
    }
    unawaited(_openCard(series));
  }

  void _setRouteCovered(bool covered) {
    if (_routeCovered == covered) return;
    _routeCovered = covered;
    final handle = _handle;
    if (handle == null) return;
    if (covered) {
      unawaited(handle.pause().catchError((Object _) {}));
    } else if (!(_transport?.isPlaying ?? true)) {
      unawaited(handle.play().catchError((Object _) {}));
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _epoch++;
    _routeObserver?.unsubscribe(this);
    _saveTicker?.cancel();
    _danmakuNotifier.stop();
    // The leaving card's checkpoint waits for the frame to close: a
    // provider's state may not change while the tree is being finalised —
    // the assert would leave the rest of this dispose unrun — and the
    // transport's last word is read now, before its engine goes.
    final checkpoint = _checkpointRow();
    if (checkpoint != null) unawaited(Future.microtask(() => _library.saveProgress(checkpoint)));
    unawaited(_transportSub?.cancel() ?? Future<void>.value());
    unawaited(_eventSub?.cancel() ?? Future<void>.value());
    final handle = _handle;
    final kernel = _kernel;
    if (handle != null && kernel != null) {
      unawaited(silencePlayer(handle));
      unawaited(kernel.release(handle.id));
    }
    _forgetProxy();
    _page.dispose();
    super.dispose();
  }

  void _forgetProxy() {
    final url = _proxyUrl;
    _proxyUrl = null;
    if (url != null) _proxy.forget(url);
  }

  bool _alive(int epoch) => mounted && !_disposed && epoch == _epoch;

  /// The series the active card names, or null when the pager sits outside
  /// the stream.
  HongguoSeries? get _activeSeries {
    final items = ref.read(hongguoHomeProvider).items;
    if (_activeIndex < 0 || _activeIndex >= items.length) return null;
    return items[_activeIndex];
  }

  /// Whether a card is on the stage: resolving, playing or naming a
  /// failure. An append that grows the stream must not re-open the card
  /// already standing there.
  bool get _cardShowing => _opening || _detail != null || _episode != null || _cardError != null;

  /// The engine options the play page runs — the stored playback options
  /// with no proxy: the loopback relay's address is this device's own, and
  /// an engine behind the playback proxy could never reach it.
  List<EngineOption> _engineOptions() => playerStoredEngineOptions(
    hardwareDecoding: ref.read(playbackSettingsProvider).hardwareDecoding,
    tuning: ref.read(playerTuningProvider),
    proxy: null,
    preset: ref.read(modulePlayerPresetsProvider)[PlayerModuleScope.hongguo],
  );

  /// A new stream under the feed — the genre bar's switch — lays the card
  /// down and sends the pager home; the stream's first answer opens from
  /// the listener.
  void _resetToStart() {
    _retireCard();
    if (mounted) setState(() => _activeIndex = -1);
    if (_page.hasClients) _page.jumpToPage(0);
  }

  void _onPageChanged(int index) {
    _checkpoint();
    if (mounted) setState(() => _activeIndex = index);
    _openActiveCard();
    // The stream keeps answering: the next batch arrives while the thumb is
    // still three cards from the end (the wall's endless feed).
    final items = ref.read(hongguoHomeProvider).items;
    if (items.length - index <= 3) unawaited(ref.read(hongguoHomeProvider.notifier).loadMore());
  }

  /// Opens the card the pager stands on, when the stream holds it and no
  /// card is standing there already.
  void _openActiveCard() {
    final series = _activeSeries;
    if (series == null || _cardShowing) return;
    unawaited(_openCard(series));
  }

  /// Lays the card down: its progress saved, its picture paused, its
  /// decrypted address forgotten, the danmaku track stopped. The handle
  /// itself is kept — the next card re-opens it on their own source.
  void _retireCard() {
    ref.read(hongguoDanmakuProvider.notifier).stop();
    final handle = _handle;
    if (handle != null && (_transport?.isPlaying ?? false)) unawaited(handle.pause().catchError((Object _) {}));
    _forgetProxy();
    if (mounted) {
      setState(() {
        _detail = null;
        _episode = null;
        _rendition = null;
        _transport = null;
        _opening = false;
        _cardError = null;
      });
    }
  }

  /// Resolves [episode]'s moment into a rendition and its relay address: the
  /// best tier the ceiling and this machine's lessons allow, over the
  /// module's own decrypt relay.
  Future<(HongguoRendition, String)?> _resolveEpisode(HongguoEpisode episode, int epoch) async {
    final ladder = await ref.read(hongguoClientProvider).playbackLadder(episode.vid);
    if (!_alive(epoch) || ladder.isEmpty) return null;
    // The lessons' state is the learned-key set itself — the pick reads it
    // straight (the play page's same shape).
    final lessons = ref.read(hongguoDecoderLessonsProvider);
    final rendition = hongguoPickRendition(
      ladder,
      ref.read(hongguoSettingsProvider).quality.maxHeight,
      learnedFailures: lessons,
    );
    final url = await ref.read(hongguoStreamProxyProvider).register(rendition);
    if (!_alive(epoch)) {
      ref.read(hongguoStreamProxyProvider).forget(url);
      return null;
    }
    return (rendition, url);
  }

  /// Opens [episode] on the feed's handle at [resume] seconds: the shared
  /// resolve-and-open chain a page change, a checkpoint return and an
  /// episode's end all run.
  Future<void> _openEpisodeOnHandle(HongguoSeries series, HongguoSeriesDetail detail, HongguoEpisode episode, double resume) async {
    final resolved = await _resolveEpisode(episode, _epoch);
    if (resolved == null || !_alive(_epoch)) return;
    final (rendition, url) = resolved;
    _proxyUrl = url;
    final handle = _handle;
    if (handle == null) return;
    final uri = Uri.parse(url);
    await handle.open(
      PlayerSource.of(
        id: SourceId('hongguo-feed:${series.seriesId}:${episode.vid}:${DateTime.now().microsecondsSinceEpoch}'),
        uri: uri,
        type: SourceType.remote,
        protocol: SourceProtocol.fromScheme(uri.scheme),
        format: SourceFormat.fromUri(uri),
        title: detail.meta.title,
      ),
      autoPlay: !_routeCovered,
    );
    if (!_alive(_epoch)) return;
    if (_routeCovered) unawaited(handle.pause().catchError((Object _) {}));
    if (resume > 1) unawaited(handle.seek(Duration(milliseconds: (resume * 1000).round())));
  }

  /// Resolves and opens [series]' card: the library's checkpoint (or the
  /// first episode) on the feed's one handle — creating it when no card has
  /// played yet.
  Future<void> _openCard(HongguoSeries series) async {
    final epoch = ++_epoch;
    final t = context.t;
    _forgetProxy();
    setState(() {
      _opening = true;
      _cardError = null;
      _episode = null;
      _detail = null;
      _rendition = null;
      _transport = null;
    });
    // The kernel is the feed's own from here on: one engine serves every
    // card, the way the play page serves every episode.
    _kernel ??= ref.read(playerKernelProvider);
    final kernel = _kernel!;
    PlayerHandle? created;
    try {
      final detail = await ref.read(hongguoClientProvider).detail(series.seriesId);
      if (!_alive(epoch)) return;
      if (detail.episodes.isEmpty) {
        setState(() {
          _opening = false;
          _cardError = t.hongguo.playbackEmpty;
        });
        return;
      }
      // The checkpoint names the moment this drama opens at: the library's
      // row when one exists (an unfinished episode, at its position), the
      // first episode otherwise.
      var episode = detail.episodes.first;
      var resume = 0.0;
      final progress = ref.read(hongguoLibraryProvider).progressOf(series.seriesId);
      if (progress != null && !progress.completed) {
        final byVid = detail.episodes.where((candidate) => candidate.vid == progress.episodeVid).firstOrNull;
        final byIndex = progress.episodeIndex >= 1 && progress.episodeIndex <= detail.episodes.length
            ? detail.episodes[progress.episodeIndex - 1]
            : null;
        final picked = byVid ?? byIndex;
        if (picked != null) {
          episode = picked;
          resume = progress.positionMs / 1000;
        }
      }
      final handle = _handle;
      if (handle == null) {
        final fresh = await kernel.create(
          config: const PlayerConfig(name: 'hongguo-feed'),
          preferredBackend: ref.read(playerKernelBackendProvider).id,
        );
        if (!_alive(epoch)) {
          unawaited(silencePlayer(fresh));
          unawaited(kernel.release(fresh.id));
          return;
        }
        created = fresh;
        _handle = fresh;
        _bind(fresh);
        try {
          await fresh.applyEngineOptions(_engineOptions());
        } on Object {
          // A refused engine option is not a playback failure.
        }
      }
      await _openEpisodeOnHandle(series, detail, episode, resume);
      if (!_alive(epoch)) return;
      setState(() {
        _opening = false;
        _detail = detail;
        _episode = episode;
      });
    } on Object catch (error) {
      if (!_alive(epoch)) {
        // The answer outlived its card: whatever it says is not this
        // card's problem any more.
      } else {
        setState(() {
          _opening = false;
          _cardError = hongguoFailureText(error);
        });
      }
    } finally {
      // A half-created handle the loser of a race must not leak: the same
      // retirement the stale paths above run.
      if (created != null && !_alive(epoch)) {
        unawaited(silencePlayer(created));
        unawaited(kernel.release(created.id));
      }
    }
  }

  /// An episode's end leads to the next one; the last one stands on its
  /// final frame, its progress marked complete.
  Future<void> _cardFinished() async {
    final detail = _detail;
    final episode = _episode;
    final series = _activeSeries;
    if (detail == null || episode == null || series == null) return;
    _markComplete();
    final index = detail.episodes.indexOf(episode);
    if (index < 0 || index + 1 >= detail.episodes.length) return;
    final next = detail.episodes[index + 1];
    setState(() {
      _opening = true;
      _episode = next;
      _rendition = null;
      _transport = null;
    });
    try {
      await _openEpisodeOnHandle(series, detail, next, 0);
      if (!_alive(_epoch)) return;
      setState(() => _opening = false);
    } on Object {
      if (_alive(_epoch)) setState(() => _opening = false);
    }
  }

  /// The card's moment as the play page's own checkpoint row — the history
  /// shelf, the card's own return and the play page's resume all read the
  /// one row — or null while the card holds nothing worth a row. The cloud
  /// write-back stays with the play page: a glance through the feed is not a
  /// session to sync.
  HongguoWatchProgress? _checkpointRow() {
    final detail = _detail;
    final episode = _episode;
    final transport = _transport;
    if (detail == null || episode == null || transport == null) return null;
    if (!transport.initialized || transport.duration.inMilliseconds <= 0) return null;
    return HongguoWatchProgress(
      seriesId: detail.meta.seriesId,
      title: detail.meta.title,
      cover: detail.meta.cover,
      episodeIndex: detail.episodes.indexOf(episode) + 1,
      episodeVid: episode.vid,
      positionMs: transport.position.inMilliseconds,
      durationMs: transport.duration.inMilliseconds,
      completed: false,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      episodeCount: detail.episodes.length,
    );
  }

  /// Writes the card's moment into the library.
  void _checkpoint() {
    final row = _checkpointRow();
    if (row != null) _library.saveProgress(row);
  }

  void _markComplete() {
    final detail = _detail;
    final episode = _episode;
    final transport = _transport;
    if (detail == null || episode == null) return;
    ref
        .read(hongguoLibraryProvider.notifier)
        .saveProgress(
          HongguoWatchProgress(
            seriesId: detail.meta.seriesId,
            title: detail.meta.title,
            cover: detail.meta.cover,
            episodeIndex: detail.episodes.indexOf(episode) + 1,
            episodeVid: episode.vid,
            positionMs: transport?.duration.inMilliseconds ?? 0,
            durationMs: transport?.duration.inMilliseconds ?? 0,
            completed: true,
            updatedAt: DateTime.now().millisecondsSinceEpoch,
            episodeCount: detail.episodes.length,
          ),
        );
  }

  /// A tap hands the moment to the play page: the episode the card holds at
  /// the position it stands at — the route carries both, the play page's
  /// resume picking them up.
  void _openPlayerRoute() {
    final series = _activeSeries;
    final episode = _episode;
    if (series == null) return;
    if (episode == null) {
      unawaited(context.push(RouteNames.hongguoSeries.replaceFirst(':seriesId', series.seriesId)));
      return;
    }
    final position = (_transport?.position.inMilliseconds ?? 0) / 1000;
    final resume = position > 5 ? position : null;
    unawaited(context.push(RouteNames.hongguoPlayerFor(series.seriesId, vid: episode.vid, resumeSeconds: resume)));
  }

  void _openSeriesRoute(HongguoSeries series) {
    unawaited(context.push(RouteNames.hongguoSeries.replaceFirst(':seriesId', series.seriesId)));
  }

  void _openComments() {
    final detail = _detail;
    final episode = _episode;
    if (detail == null || episode == null) return;
    unawaited(
      showAppPanel<void>(
        context: context,
        builder: (context) => AppPanel(
          title: Text(context.t.hongguo.comments),
          child: HongguoCommentPanel(seriesId: detail.meta.seriesId, episodeVid: episode.vid, showTitle: false),
        ),
      ),
    );
  }

  void _bind(PlayerHandle handle) {
    unawaited(_transportSub?.cancel() ?? Future<void>.value());
    unawaited(_eventSub?.cancel() ?? Future<void>.value());
    _transportSub = handle.playbackStream.listen(
      (state) {
        if (_disposed || _handle != handle) return;
        _transport = state;
        if (mounted) setState(() {});
        final detail = _detail;
        final episode = _episode;
        if (state.initialized && detail != null && episode != null) {
          ref
              .read(hongguoDanmakuProvider.notifier)
              .start(
                detail.meta.seriesId,
                episode.vid,
                state.duration.inMilliseconds,
                () => _transport?.position.inMilliseconds ?? 0,
              );
        }
      },
      onError: (Object _) {
        // A dead transport stream leaves the card on its cover; the event
        // leg below opens the failure pane when the engine says why.
      },
    );
    _eventSub = handle.adapterEvents.listen(
      (event) {
        if (_disposed || _handle != handle) return;
        switch (event) {
          case PlayerAdapterCompleted():
            // A completion heard while a card is being resolved belongs to
            // the outgoing source, not the one being opened.
            if (!_opening) unawaited(_cardFinished());
          case final PlayerAdapterErrorEvent error:
            if (!_opening && _cardError != error.message) {
              setState(() => _cardError = hongguoFailureText(error.message));
            }
          default:
            break;
        }
      },
      onError: (Object _) {},
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final home = ref.watch(hongguoHomeProvider);
    // The genre bar's switch starts a fresh stream: the card goes down and
    // the pager goes home. A batch arriving for the same stream (its genre
    // unchanged) only feeds the pager.
    ref.listen(hongguoHomeProvider, (previous, next) {
      if (previous != null && previous.genre != next.genre) {
        _resetToStart();
        return;
      }
      if (next.items.isEmpty) return;
      if (_activeIndex < 0) {
        _onPageChanged(0);
        return;
      }
      // A reset's answer landed while the pager was already home: no card
      // is standing there, so open the first one.
      if (!_cardShowing && _activeIndex < next.items.length && (_page.page?.round() ?? 0) == _activeIndex) {
        _openActiveCard();
      }
    });
    if (home.items.isEmpty) {
      return Center(
        // The stream's failure is the series page's own empty shape — the
        // one vocabulary, not a hand-rolled column beside it.
        child: home.error != null
            ? DsEmptyState(
                icon: const DsIcon(DsIcons.cloudOff),
                title: Text(t.hongguo.loadFailed),
                description: Text(hongguoFailureText(home.error!)),
                actions: [
                  DsButton(
                    onPressed: () => unawaited(ref.read(hongguoHomeProvider.notifier).retry()),
                    child: Text(t.common.retry),
                  ),
                ],
              )
            : DsSpinner(semanticLabel: t.common.loading),
      );
    }
    return PageView.builder(
      controller: _page,
      scrollDirection: Axis.vertical,
      itemCount: home.items.length,
      onPageChanged: _onPageChanged,
      itemBuilder: (context, index) {
        final active = index == _activeIndex;
        return _FeedCard(
          key: ValueKey('hongguo-feed:${home.items[index].seriesId}'),
          series: home.items[index],
          active: active,
          handle: active ? _handle : null,
          detail: active ? _detail : null,
          episode: active ? _episode : null,
          rendition: active ? _rendition : null,
          opening: active && _opening,
          error: active ? _cardError : null,
          transport: active ? _transport : null,
          onOpenPlayer: _openPlayerRoute,
          onOpenSeries: _openSeriesRoute,
          onOpenComments: _openComments,
          onRetry: () => unawaited(_openCard(home.items[index])),
        );
      },
    );
  }
}

/// One card of the feed: the picture (or its cover, before the stream
/// lands), the danmaku over it, the words the card names itself with, the
/// action rail at its edge, and the ways into the full drama.
final class _FeedCard extends ConsumerWidget {
  const _FeedCard({
    required this.series,
    required this.active,
    required this.onOpenPlayer,
    required this.onOpenSeries,
    required this.onOpenComments,
    required this.onRetry,
    this.handle,
    this.detail,
    this.episode,
    this.rendition,
    this.opening = false,
    this.error,
    this.transport,
    super.key,
  });

  final HongguoSeries series;
  final bool active;
  final PlayerHandle? handle;
  final HongguoSeriesDetail? detail;
  final HongguoEpisode? episode;
  final HongguoRendition? rendition;
  final PlayerTransportState? transport;
  final bool opening;
  final String? error;
  final VoidCallback onOpenPlayer;
  final void Function(HongguoSeries series) onOpenSeries;
  final VoidCallback onOpenComments;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final meta = detail?.meta;
    // A sideways episode letterboxes in the upright window — the picture's
    // own shape decides — and the letterbox's pill hands the moment to the
    // fullscreen player.
    final landscape = (rendition?.width ?? 0) > (rendition?.height ?? 0);
    final danmaku = ref.watch(hongguoDanmakuSettingsProvider);
    final danmakuItems = active ? ref.watch(hongguoDanmakuProvider).items : const <(int, String)>[];
    final favored = ref.watch(hongguoLibraryProvider.select((library) => library.isFavorite(series.seriesId)));
    final cardDetail = detail;
    final cardEpisode = episode;
    final episodeIndex = cardDetail == null || cardEpisode == null ? 0 : cardDetail.episodes.indexOf(cardEpisode) + 1;
    return ColoredBox(
      color: OnVideoColors.ground,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // The card's own cover stands behind everything: the stream's
          // first frames draw over it, and a resolution in flight keeps the
          // card dressed (the wall's poster, carried over).
          Positioned.fill(
            child: Image(
              image: hongguoCoverImage(series.cover),
              fit: landscape ? BoxFit.contain : BoxFit.cover,
              alignment: AlignmentDirectional.center,
              errorBuilder: (context, error, stack) => const SizedBox.shrink(),
            ),
          ),
          if (active && handle != null)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onOpenPlayer,
                child: MediaPlayerView(handle: handle!, fit: landscape ? BoxFit.contain : BoxFit.cover),
              ),
            ),
          // A sideways episode's way into the fullscreen player, the
          // letterbox's own affordance.
          if (active && landscape && meta != null)
            PositionedDirectional(
              bottom: DsSpace.s20,
              start: 0,
              end: 0,
              child: Center(
                child: PlayerGlassPill(
                  child: PlayerBarButton(
                    label: t.hongguo.feedWatchFullscreen,
                    icon: DsIcons.maximize,
                    onPressed: onOpenPlayer,
                  ),
                ),
              ),
            ),
          if (active && danmaku.enabled && danmakuItems.isNotEmpty)
            Positioned.fill(
              child: IgnorePointer(
                child: HongguoDanmakuLayer(
                  items: danmakuItems,
                  positionMs: () => transport?.position.inMilliseconds ?? 0,
                  playing: () => transport?.isPlaying ?? false,
                  settings: danmaku,
                ),
              ),
            ),
          // The stream's wait: the cover under a spinner, the way the
          // previews resolve.
          if (active && opening && error == null)
            const Center(child: IgnorePointer(child: DsSpinner(style: DsSpinnerStyle(size: 20)))),
          // The card's own failure: the words the relay or the ladder said,
          // and the read-again verb — the wall's error pane, carried over.
          if (active && error != null)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s12,
                children: [
                  const Padding(
                    padding: EdgeInsetsDirectional.all(DsSpace.s8),
                    child: DsIcon(DsIcons.circleAlert, size: 28, color: OnVideoColors.foreground),
                  ),
                  Text(
                    error!,
                    textAlign: TextAlign.center,
                    style: theme.typography.body.copyWith(color: OnVideoColors.foreground),
                  ),
                  PlayerGlassPill(
                    child: PlayerBarButton(label: t.common.retry, icon: DsIcons.refresh, onPressed: onRetry),
                  ),
                ],
              ),
            ),
          // The words under the veil: the series' name and what the card is
          // playing, bottom-left, the station's own arrangement. They stop
          // short of the verb column's band: a long title's ellipsis and its
          // chevron used to run under the discs, which paint after it.
          PositionedDirectional(
            start: DsSpace.s12,
            end: meta != null ? DsSpace.s8 + HongguoActionRail.widthOf(context) + DsSpace.s12 : DsSpace.s16,
            bottom: DsSpace.s16 + (meta != null ? 44.0 : 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: DsSpace.s4,
              children: [
                DsPressable(
                  semanticLabel: meta?.title ?? series.title,
                  onPressed: () => onOpenSeries(series),
                  builder: (context, states, _) => Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: DsSpace.s4,
                    children: [
                      Flexible(
                        child: Text(
                          meta?.title ?? series.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.title.copyWith(color: OnVideoColors.foreground),
                        ),
                      ),
                      DsIcon(DsIcons.chevronRight, size: theme.sizes.iconSm, color: OnVideoColors.foreground),
                    ],
                  ),
                ),
                if (meta != null && episode != null && episodeIndex > 0)
                  Text(
                    '${t.hongguo.episodeLabel(index: episodeIndex)} · ${t.hongguo.allEpisodesCount(count: meta.episodeCount)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: OnVideoColors.inkMuted),
                  ),
              ],
            ),
          ),
          // The drama's own door: the card plays a glance, the pill names
          // the whole thing — the station's bottom band, carried over.
          if (meta != null)
            PositionedDirectional(
              start: DsSpace.s12,
              bottom: DsSpace.s12,
              child: PlayerGlassPill(
                child: PlayerBarButton(
                  label: '${t.hongguo.feedWatchFull} · ${t.hongguo.allEpisodesCount(count: meta.episodeCount)}',
                  icon: DsIcons.play,
                  onPressed: () => onOpenSeries(series),
                ),
              ),
            ),
          // The card's verbs, at the picture's end edge — the play page's
          // rail, without the episode walk (the feed advances on its own).
          if (meta != null)
            PositionedDirectional(
              end: DsSpace.s8,
              bottom: DsSpace.s24,
              child: HongguoActionRail(
                onVideo: true,
                actions: [
                  HongguoRailAction(
                    icon: favored ? DsIcons.heart : DsIcons.heartOff,
                    label: favored ? t.hongguo.favorited : t.hongguo.favorite,
                    count: meta.followedCount > 0 ? AudienceFormat.format(meta.followedCount) : null,
                    selected: favored,
                    onPressed: () {
                      final added =
                          ref
                              .read(hongguoLibraryProvider.notifier)
                              .toggleFavorite(
                                HongguoSeries(
                                  seriesId: meta.seriesId,
                                  title: meta.title,
                                  cover: meta.cover,
                                  intro: meta.intro,
                                  episodeCount:
                                      meta.episodeCount > 0 ? meta.episodeCount : (detail?.episodes.length ?? series.episodeCount),
                                ),
                              );
                      showDsToast(context: context, title: added ? t.hongguo.favoriteToggleOn : t.hongguo.favoriteToggleOff);
                    },
                  ),
                  HongguoRailAction(icon: DsIcons.messageCircle, label: t.hongguo.comments, onPressed: onOpenComments),
                  HongguoRailAction(
                    icon: DsIcons.thumbsUp,
                    label: t.hongguo.likes,
                    onPressed: () => showDsToast(context: context, title: t.hongguo.likesReadonly),
                  ),
                  HongguoRailAction(
                    icon: DsIcons.share,
                    label: t.hongguo.share,
                    onPressed: () => unawaited(_shareSeries(context, meta.seriesId)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Hands the series' public page out — the clipboard's link and the word of
/// thanks, the play page's share without the page around it.
Future<void> _shareSeries(BuildContext context, String seriesId) async {
  try {
    await Clipboard.setData(ClipboardData(text: '$kHongguoSite/detail?series_id=$seriesId'));
  } on Object {
    if (context.mounted) {
      showDsToast(context: context, title: context.t.common.copyFailed, status: DsStatus.danger);
    }
    return;
  }
  if (context.mounted) showDsToast(context: context, title: context.t.hongguo.shareCopied);
}
