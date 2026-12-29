import 'dart:async' show StreamSubscription, Timer, unawaited;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' show Scaffold;
import 'package:media_core/media_core.dart';

import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/hongguo/account/hongguo_account_state.dart'
    show hongguoAccountHistoryProvider, hongguoAccountProvider, hongguoHomeProvider;
import 'package:pure_live/modules/hongguo/client/hongguo_client.dart'
    show hongguoClientProvider, hongguoFailureText, hongguoPickRendition, hongguoStreamProxyProvider;
import 'package:pure_live/modules/hongguo/comfort/hongguo_comfort.dart' show HongguoSleepTimer;
import 'package:pure_live/modules/hongguo/covers/hongguo_covers.dart' show hongguoCoverImage;
import 'package:pure_live/modules/hongguo/danmaku/hongguo_danmaku.dart' show hongguoDanmakuSettingsProvider;
import 'package:pure_live/modules/hongguo/decoder/hongguo_decoder.dart' show hongguoDecoderLessonsProvider;
import 'package:pure_live/modules/hongguo/library/hongguo_library.dart'
    show HongguoLibraryController, HongguoWatchProgress, hongguoLibraryProvider;
import 'package:pure_live/modules/hongguo/library/hongguo_resume.dart'
    show hongguoCloudProgressOf, resolveHongguoResume;
import 'package:pure_live/modules/hongguo/models/hongguo_models.dart'
    show HongguoEpisode, HongguoGenre, HongguoSeries, HongguoSeriesDetail;
import 'package:pure_live/modules/hongguo/official/hongguo_official.dart' show HongguoOfficialClient, HongguoRendition;
import 'package:pure_live/modules/hongguo/official/hongguo_proxy.dart' show HongguoStreamProxy;
import 'package:pure_live/modules/hongguo/settings/hongguo_home_prefs.dart' show kHongguoSpeedChoices;
import 'package:pure_live/modules/hongguo/settings/hongguo_session_prefs.dart'
    show hongguoAutoPlayNextProvider, hongguoSessionSpeedProvider;
import 'package:pure_live/modules/hongguo/settings/hongguo_settings.dart' show hongguoSettingsProvider;
import 'package:pure_live/modules/hongguo/social/hongguo_social.dart'
    show HongguoDanmakuController, hongguoDanmakuProvider;
import 'package:pure_live/modules/hongguo/widgets/hongguo_action_rail.dart';
import 'package:pure_live/modules/hongguo/widgets/hongguo_card_menu.dart' show hongguoSeriesOpenable;
import 'package:pure_live/modules/hongguo/widgets/hongguo_danmaku_layer.dart' show HongguoDanmakuLayer;
import 'package:pure_live/modules/hongguo/widgets/hongguo_feed_chrome.dart';
import 'package:pure_live/modules/hongguo/widgets/hongguo_stage_sheets.dart';
import 'package:pure_live/modules/hongguo/widgets/hongguo_widgets.dart' show shareHongguoSeries;
import 'package:pure_live/shared/shared.dart';

/// The home feed, the official app's 首页: full-window vertical cards sharing
/// one handle, the head of genres over them, the drama's own words and verbs
/// at the picture's edges, and a chrome layer once the picture is tapped.
/// Each card glance resolves its own episode through detail -> ladder ->
/// decrypt relay; swiping retires the outgoing card first (A1), records the
/// real rendition aspect (A2), claims audio focus and honors lifecycle/mute
/// gates (A3), and never marks a mid-series episode complete (A6).
final class HongguoDramaFeed extends ConsumerStatefulWidget {
  const HongguoDramaFeed({required this.genre, required this.onGenreChanged, super.key});

  /// The genre whose feed is held; null for the cross-genre feed.
  final HongguoGenre? genre;

  /// Picks another genre.
  final ValueChanged<HongguoGenre?> onGenreChanged;

  @override
  ConsumerState<HongguoDramaFeed> createState() => _HongguoDramaFeedState();
}

final class _HongguoDramaFeedState extends ConsumerState<HongguoDramaFeed> with RouteAware, WidgetsBindingObserver {
  final PageController _page = PageController();
  PlayerKernel? _kernel;
  PlayerHandle? _handle;
  StreamSubscription<PlayerTransportState>? _transportSub;
  StreamSubscription<PlayerAdapterEvent>? _eventSub;
  StreamSubscription<GeometryState>? _geometrySub;
  PlayerTransportState? _transport;

  int _epoch = 0;
  bool _disposed = false;

  int _activeIndex = -1;
  HongguoSeriesDetail? _detail;
  HongguoEpisode? _episode;
  HongguoRendition? _rendition;
  double _aspectRatio = 0;
  String? _proxyUrl;
  bool _opening = false;
  String? _cardError;
  bool _cardEnded = false;
  bool _finishedOnce = false;
  HongguoEpisode? _manualNext;
  // The series whose episode the handle holds — the row it was opened from
  // can name another drama after a 不感兴趣 took that one away.
  String? _openedSeriesId;

  // The chrome layer: up once the picture is tapped, down again on its own
  // clock or when the viewer walks to another card.
  bool _chromeUp = false;
  Timer? _chromeTimer;

  // The pace the picture runs at, and the 2x a held thumb asks for.
  double _speed = 1;
  bool _speedHolding = false;

  // The fit the viewer gave this session's pictures; null follows the frame.
  PlaybackFit? _fit;

  // The swipe between episodes: the drag's run, and the veil that carries
  // the picture from the side the finger left.
  int _veilDir = 0;
  bool _veilOn = false;

  // The session's sleep timer, polled while it counts.
  final HongguoSleepTimer _sleep = HongguoSleepTimer();
  Timer? _sleepPoll;

  final FocusNode _feedFocus = FocusNode(debugLabel: 'hongguo-feed');

  bool _routeCovered = false;
  int _routeCoverDepth = 0;
  final List<bool> _routeCoverCounted = [];
  PlayerId? _coverPausedId;
  AppRouteObserver? _routeObserver;
  ModalRoute<void>? _route;

  BackgroundPlaybackGate? _backgroundGate;
  PlayerId? _backgroundPausedHandle;
  bool _backgroundEnabled = false;

  bool _globalMute = false;
  double _volume = 1;
  bool get _effectivelyMuted => _globalMute;

  DsIconData? _flashIcon;
  Timer? _flashTimer;

  late final HongguoDanmakuController _danmakuNotifier;
  late final HongguoLibraryController _library;
  late final HongguoStreamProxy _proxy;
  late final HongguoOfficialClient _client;
  late final AudioArbiterController _audioArbiter;
  late final AudioOwner _soundOwner;
  late final String _backendId;

  @override
  void initState() {
    super.initState();
    _danmakuNotifier = ref.read(hongguoDanmakuProvider.notifier);
    _library = ref.read(hongguoLibraryProvider.notifier);
    _proxy = ref.read(hongguoStreamProxyProvider);
    _client = ref.read(hongguoClientProvider);
    _audioArbiter = ref.read(audioArbiterProvider.notifier);
    _soundOwner = AudioOwner(AudioOwnerKind.audiobook, 'hongguo-feed:${identityHashCode(this)}');
    _backendId = ref.read(playerKernelBackendProvider).id;
    _speed = ref.read(hongguoSessionSpeedProvider);
    _globalMute = ref.read(playbackSettingsProvider).globalMute;
    _backgroundEnabled = ref.read(playbackSettingsProvider).backgroundPlay;
    _volume = ref.read(modulePlaybackSettingsProvider(PlayerModule.hongguo)).volume;

    ref.listenManual<bool>(playbackSettingsProvider.select((s) => s.globalMute), (_, next) {
      _globalMute = next;
      final handle = _handle;
      if (handle != null) unawaited(handle.setMute(muted: next).catchError((Object _) {}));
      if (mounted) setState(() {});
    });
    ref.listenManual<bool>(playbackSettingsProvider.select((s) => s.backgroundPlay), (_, next) {
      _backgroundEnabled = next;
    });
    ref.listenManual<double>(modulePlaybackSettingsProvider(PlayerModule.hongguo).select((s) => s.volume), (_, next) {
      _volume = next;
      final handle = _handle;
      if (handle != null) unawaited(handle.setVolume(next).catchError((Object _) {}));
    });

    _backgroundGate = BackgroundPlaybackGate(
      backgroundEnabled: () => _backgroundEnabled,
      shouldPause: () => (_transport?.isPlaying ?? false) && !_routeCovered,
      pause: () async {
        _backgroundPausedHandle = _handle?.id;
        try {
          await _handle?.pause();
        } on Object {
          // A player that will not answer still counts as paused here.
        }
      },
      canResume: () =>
          !_disposed &&
          _backgroundPausedHandle != null &&
          _handle != null &&
          _handle?.id == _backgroundPausedHandle &&
          !_routeCovered &&
          !(_transport?.isPlaying ?? false),
      resume: () async {
        _backgroundPausedHandle = null;
        try {
          await _handle?.play();
        } on Object {
          // The transport's own state decides what the button shows next.
        }
      },
    );

    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_disposed && _activeIndex < 0) _openActiveCard();
    });
    _saveTicker = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted && !_disposed && !_cardEnded && (_transport?.isPlaying ?? false)) _checkpoint();
    });
  }

  Timer? _saveTicker;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _backgroundGate?.handleLifecycle(state);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is! ModalRoute<void> || identical(route, _route)) return;
    if (_route != null) _routeObserver?.unsubscribe(this);
    _route = route;
    final observer = ref.read(routeObserverProvider);
    _routeObserver = observer;
    observer.subscribe(this, route);
  }

  /// Only an opaque page route covering the feed pauses it; a non-opaque
  /// sheet or panel (`AppPanel` comments / More) never triggers a pause, and
  /// closing one NEVER calls `play()`.
  @override
  void didPushNext() {
    final route = _route;
    final covering = route == null ? null : _routeObserver?.coveringOf(route);
    final overlay = covering != null && !covering.opaque;
    _routeCoverCounted.add(!overlay);
    if (overlay) return;
    _routeCoverDepth++;
    if (_routeCoverDepth != 1) return;
    _routeCovered = true;
    final handle = _handle;
    if (handle == null || _coverPausedId != null || !(_transport?.isPlaying ?? false)) return;
    _coverPausedId = handle.id;
    unawaited(handle.pause().catchError((Object _) {}));
  }

  @override
  void didPopNext() {
    final counted = _routeCoverCounted.isEmpty || _routeCoverCounted.removeLast();
    if (!counted) return;
    if (_routeCoverDepth > 0) _routeCoverDepth--;
    if (_routeCoverDepth > 0) return;
    _routeCovered = false;
    final pausedId = _coverPausedId;
    _coverPausedId = null;
    final handle = _handle;
    if (pausedId != null && handle != null && handle.id == pausedId) {
      // Only a handle this cover paused is resumed — a user-paused card or a
      // comments sheet close never auto-plays.
      unawaited(handle.play().catchError((Object _) {}));
    }
    if (!mounted || _disposed) return;
    final series = _activeSeries;
    final detail = _detail;
    final episode = _episode;
    if (series != null && detail != null && episode != null && handle != null && _transport != null) {
      final progress = ref.read(hongguoLibraryProvider).progressOf(series.seriesId);
      if (progress != null && progress.episodeVid == episode.vid && !progress.completed) {
        final targetMs = progress.positionMs;
        final currentMs = _transport?.position.inMilliseconds ?? 0;
        if ((targetMs - currentMs).abs() > 5000) {
          unawaited(handle.seek(Duration(milliseconds: targetMs)).catchError((Object _) {}));
        }
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _epoch++;
    WidgetsBinding.instance.removeObserver(this);
    if (_route != null) _routeObserver?.unsubscribe(this);
    _route = null;
    _backgroundGate?.dispose();
    _backgroundGate = null;
    _flashTimer?.cancel();
    _saveTicker?.cancel();
    _chromeTimer?.cancel();
    _sleepPoll?.cancel();
    _feedFocus.dispose();
    _audioArbiter.release(_soundOwner);
    _danmakuNotifier.stop();
    final checkpoint = _checkpointRow();
    if (checkpoint != null) unawaited(Future.microtask(() => _library.saveProgress(checkpoint)));
    unawaited(_transportSub?.cancel() ?? Future<void>.value());
    unawaited(_eventSub?.cancel() ?? Future<void>.value());
    unawaited(_geometrySub?.cancel() ?? Future<void>.value());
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

  HongguoSeries? get _activeSeries {
    final items = ref.read(hongguoHomeProvider).items;
    if (_activeIndex < 0 || _activeIndex >= items.length) return null;
    return items[_activeIndex];
  }

  bool get _cardShowing => _opening || _detail != null || _episode != null || _cardError != null;

  List<EngineOption> _engineOptions() => playerStoredEngineOptions(
    hardwareDecoding: ref.read(playbackSettingsProvider).hardwareDecoding,
    tuning: ref.read(playerTuningProvider),
    proxy: null,
    preset: ref.read(modulePlayerPresetsProvider)[PlayerModuleScope.hongguo],
  );

  void _resetToStart() {
    _retireCardFields();
    if (mounted) setState(() => _activeIndex = -1);
    if (_page.hasClients) _page.jumpToPage(0);
  }

  void _onPageChanged(int index) {
    // Checkpoint outgoing progress, retire the old card's handle/proxy/state
    // and reset `_cardShowing` BEFORE opening the new card (A1).
    _checkpoint();
    _retireCardFields();
    _chromeTimer?.cancel();
    if (mounted) {
      setState(() {
        _activeIndex = index;
        _chromeUp = false;
        _speedHolding = false;
      });
    }
    _openActiveCard();
    if (!mounted) return;
    final items = ref.read(hongguoHomeProvider).items;
    if (items.length - index <= 3) unawaited(ref.read(hongguoHomeProvider.notifier).loadMore());
  }

  void _openActiveCard() {
    final series = _activeSeries;
    if (series == null || _cardShowing) return;
    unawaited(_openCard(series));
  }

  /// Drops the outgoing card's picture, proxy registration and visible state;
  /// bumps `_epoch` so any resolve still in flight from it can never land.
  void _retireCardFields() {
    _epoch++;
    _danmakuNotifier.stop();
    final handle = _handle;
    if (handle != null) unawaited(handle.pause().catchError((Object _) {}));
    _forgetProxy();
    _audioArbiter.release(_soundOwner);
    _detail = null;
    _episode = null;
    _rendition = null;
    _aspectRatio = 0;
    _transport = null;
    _opening = false;
    _cardError = null;
    _cardEnded = false;
    _finishedOnce = false;
    _manualNext = null;
    _coverPausedId = null;
    _openedSeriesId = null;
  }

  Future<(HongguoRendition, String)?> _resolveEpisode(HongguoEpisode episode, int epoch) async {
    final ladder = await _client.playbackLadder(episode.vid);
    if (!_alive(epoch) || ladder.isEmpty) return null;
    final lessons = ref.read(hongguoDecoderLessonsProvider);
    final rendition = hongguoPickRendition(
      ladder,
      ref.read(hongguoSettingsProvider).quality.maxHeight,
      learnedFailures: lessons,
    );
    final url = await _proxy.register(rendition);
    if (!_alive(epoch)) {
      _proxy.forget(url);
      return null;
    }
    return (rendition, url);
  }

  Future<bool> _openEpisodeOnHandle(
    HongguoSeries series,
    HongguoSeriesDetail detail,
    HongguoEpisode episode,
    double resume,
  ) async {
    final epoch = _epoch;
    final resolved = await _resolveEpisode(episode, epoch);
    if (resolved == null || !_alive(epoch)) return false;
    final (rendition, url) = resolved;
    final retired = _proxyUrl;
    _proxyUrl = url;
    final handle = _handle;
    if (handle == null) {
      _proxy.forget(url);
      return false;
    }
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
    if (!_alive(epoch)) return false;
    if (retired != null && retired != url) _proxy.forget(retired);
    // Real rendition recorded — horizontal dramas know they are landscape.
    _rendition = rendition;
    final rw = rendition.width ?? 0;
    final rh = rendition.height ?? 0;
    if (rw > 0 && rh > 0) _aspectRatio = rw / rh;

    Future<void> step(Future<void> Function() action) async {
      try {
        await action();
      } on Object {
        // One refused volume/mute/seek step never tears down an open stream.
      }
    }

    await step(() => handle.setVolume(_volume));
    await step(() => handle.setMute(muted: _globalMute));
    // The pace the viewer picked rides every episode, the hold's included.
    await step(() => handle.setRate(_speedHolding ? 2 : _speed));
    if (_routeCovered) {
      unawaited(handle.pause().catchError((Object _) {}));
    }
    if (resume > 0.5) {
      await step(() => handle.seek(Duration(milliseconds: (resume * 1000).round())));
    }
    return _alive(epoch);
  }

  Future<void> _openCard(HongguoSeries series) async {
    final epoch = ++_epoch;
    final t = context.t;
    _openedSeriesId = series.seriesId;
    _forgetProxy();
    setState(() {
      _opening = true;
      _cardError = null;
      _episode = null;
      _detail = null;
      _rendition = null;
      _transport = null;
      _cardEnded = false;
      _finishedOnce = false;
      _manualNext = null;
    });
    _kernel ??= ref.read(playerKernelProvider);
    final kernel = _kernel!;
    PlayerHandle? created;
    try {
      final detail = await _client.detail(series.seriesId);
      if (!_alive(epoch)) return;
      if (detail.episodes.isEmpty) {
        setState(() {
          _opening = false;
          _cardError = t.hongguo.playbackEmpty;
        });
        return;
      }
      final local = ref.read(hongguoLibraryProvider).progressOf(series.seriesId);
      final signedIn = ref.read(hongguoAccountProvider.select((s) => s.signedIn));
      final cloud = signedIn
          ? hongguoCloudProgressOf(ref.read(hongguoAccountHistoryProvider).items, series.seriesId)
          : null;
      final target = resolveHongguoResume(episodes: detail.episodes, local: local, cloud: cloud);
      final episode = target?.episode ?? detail.episodes.first;
      final resume = target?.positionSeconds ?? 0;

      final handle = _handle;
      if (handle == null) {
        final fresh = await kernel.create(
          config: PlayerConfig(name: 'hongguo-feed', volume: _volume, muted: _effectivelyMuted),
          preferredBackend: _backendId,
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
          // Refused engine options never fail playback.
        }
      }
      final ok = await _openEpisodeOnHandle(series, detail, episode, resume);
      if (!_alive(epoch)) return;
      if (!ok) {
        setState(() {
          _opening = false;
          _cardError = t.hongguo.loadFailed;
        });
        return;
      }
      setState(() {
        _opening = false;
        _detail = detail;
        _episode = episode;
        _finishedOnce = false;
      });
      _holdSound();
    } on Object catch (error) {
      if (_alive(epoch)) {
        setState(() {
          _opening = false;
          _cardError = hongguoFailureText(error);
        });
      }
    } finally {
      if (created != null && !_alive(epoch)) {
        unawaited(silencePlayer(created));
        unawaited(kernel.release(created.id));
      }
    }
  }

  void _holdSound() {
    unawaited(_audioArbiter.claim(_soundOwner, () => _handle?.pause() ?? Future<void>.value()));
  }

  Future<void> _cardFinished() async {
    if (_finishedOnce || _opening || _disposed || !mounted) return;
    _finishedOnce = true;
    final detail = _detail;
    final episode = _episode;
    if (detail == null || episode == null) return;
    final episodes = detail.episodes;
    final index = episodes.indexWhere((e) => e.vid == episode.vid && e.index == episode.index);
    final isLast = index < 0 || index + 1 >= episodes.length;
    // The sleep timer that counts episodes spends one here; its last one
    // stops the picture instead of rolling on.
    if (_sleep.episodeEnded()) {
      _sleepPoll?.cancel();
      if (mounted) {
        setState(() {
          _cardEnded = true;
          _manualNext = isLast ? null : episodes[index + 1];
        });
      }
      await _stopForSleep();
      return;
    }
    if (isLast) {
      // Only the last episode's end marks the whole series completed (A6).
      final total = _transport?.duration.inMilliseconds ?? episode.durationSeconds * 1000;
      _library.saveProgress(
        HongguoWatchProgress(
          seriesId: detail.meta.seriesId,
          title: detail.meta.title,
          cover: detail.meta.cover,
          episodeIndex: episode.index,
          episodeVid: episode.vid,
          positionMs: total,
          durationMs: total,
          completed: true,
          updatedAt: DateTime.now().millisecondsSinceEpoch,
          episodeCount: episodes.length,
        ),
      );
      if (mounted) setState(() => _cardEnded = true);
      return;
    }
    final next = episodes[index + 1];
    // Non-last episode ended: the bookmark points at the next episode at 0s.
    _writeNextCheckpoint(detail, next);
    final autoPlay = ref.read(hongguoAutoPlayNextProvider);
    if (!autoPlay) {
      if (mounted) {
        setState(() {
          _cardEnded = true;
          _manualNext = next;
          _opening = false;
        });
      }
      return;
    }
    await _advanceToEpisode(next);
  }

  /// The timer's last word: the picture pauses and the viewer is told.
  Future<void> _stopForSleep() async {
    try {
      await _handle?.pause();
    } on Object {
      // A player that will not answer still reads as paused here.
    }
    if (mounted) showDsToast(context: context, title: context.t.hongguo.sleepStopped);
  }

  void _writeNextCheckpoint(HongguoSeriesDetail detail, HongguoEpisode next) {
    _library.saveProgress(
      HongguoWatchProgress(
        seriesId: detail.meta.seriesId,
        title: detail.meta.title,
        cover: detail.meta.cover,
        episodeIndex: next.index,
        episodeVid: next.vid,
        positionMs: 0,
        durationMs: 0,
        completed: false,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
        episodeCount: detail.episodes.length,
      ),
    );
  }

  Future<void> _advanceToEpisode(HongguoEpisode next) async {
    final detail = _detail;
    final series = _activeSeries;
    if (detail == null || series == null || !mounted) return;
    final epoch = _epoch;
    setState(() {
      _opening = true;
      _cardError = null;
      _cardEnded = false;
      _manualNext = null;
      _finishedOnce = false;
    });
    final ok = await _openEpisodeOnHandle(series, detail, next, 0);
    if (!_alive(epoch) || !mounted) return;
    setState(() {
      _opening = false;
      _veilOn = false;
      if (ok) {
        _episode = next;
      } else {
        _cardError = context.t.hongguo.loadFailed;
      }
    });
    if (ok) _holdSound();
  }

  HongguoWatchProgress? _checkpointRow() {
    final detail = _detail;
    final episode = _episode;
    final transport = _transport;
    if (detail == null || episode == null || transport == null || _cardEnded) return null;
    if (!transport.initialized || transport.duration.inMilliseconds <= 0) return null;
    return HongguoWatchProgress(
      seriesId: detail.meta.seriesId,
      title: detail.meta.title,
      cover: detail.meta.cover,
      episodeIndex: episode.index,
      episodeVid: episode.vid,
      positionMs: transport.position.inMilliseconds,
      durationMs: transport.duration.inMilliseconds,
      completed: false,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      episodeCount: detail.episodes.length,
    );
  }

  void _checkpoint() {
    final row = _checkpointRow();
    if (row != null) _library.saveProgress(row);
  }

  void _togglePlayPause() {
    final handle = _handle;
    if (handle == null || _opening || _cardError != null) return;
    final playing = _transport?.isPlaying ?? false;
    _flashTimer?.cancel();
    setState(() => _flashIcon = playing ? DsIcons.pause : DsIcons.play);
    _flashTimer = Timer(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _flashIcon = null);
    });
    if (playing) {
      unawaited(handle.pause().catchError((Object _) {}));
    } else {
      _holdSound();
      unawaited(handle.play().catchError((Object _) {}));
    }
    // The official app's reading of a tap: the picture answers, and the
    // chrome comes up with it, settling away on its own clock.
    _wakeChrome();
  }

  // ---------------------------------------------------------------------------
  // The chrome layer
  // ---------------------------------------------------------------------------

  void _wakeChrome() {
    _chromeTimer?.cancel();
    if (!_chromeUp && mounted) setState(() => _chromeUp = true);
    final seconds = ref.read(modulePlaybackSettingsProvider(PlayerModule.hongguo)).controlsAutoHideSeconds;
    if (seconds <= 0) return;
    _chromeTimer = Timer(Duration(seconds: seconds), () {
      if (!mounted) return;
      setState(() {
        _chromeUp = false;
        _speedHolding = false;
      });
    });
  }

  void _hideChrome() {
    _chromeTimer?.cancel();
    _endSpeedHold();
    if (_chromeUp && mounted) setState(() => _chromeUp = false);
  }

  /// The chrome's way back: the chrome stands down first; a feed the shell
  /// pushed onto a stack leaves it, the landing one stays.
  void _chromeBack() {
    _hideChrome();
    Navigator.of(context).maybePop();
  }

  // ---------------------------------------------------------------------------
  // The pace
  // ---------------------------------------------------------------------------

  Future<void> _setSpeed(double speed) async {
    if (!kHongguoSpeedChoices.contains(speed)) return;
    setState(() => _speed = speed);
    ref.read(hongguoSessionSpeedProvider.notifier).set(speed);
    final handle = _handle;
    if (handle != null && !_speedHolding) await handle.setRate(speed).catchError((Object _) {});
    if (!mounted) return;
    showDsToast(
      context: context,
      title: context.t.hongguo.speedSwitched(rate: playerRateLabel(speed)),
    );
  }

  /// A thumb held on the pace chip runs the picture at 2x until it lifts.
  void _beginSpeedHold() {
    final handle = _handle;
    if (handle == null || _speedHolding) return;
    setState(() => _speedHolding = true);
    unawaited(handle.setRate(2).catchError((Object _) {}));
  }

  void _endSpeedHold() {
    final handle = _handle;
    if (!_speedHolding) return;
    setState(() => _speedHolding = false);
    if (handle != null) unawaited(handle.setRate(_speed).catchError((Object _) {}));
  }

  // ---------------------------------------------------------------------------
  // Episodes: the swipe and the sheet
  // ---------------------------------------------------------------------------

  /// The episode [delta] steps away — the official app's swipe between
  /// episodes: a veil carries the picture in from the side the finger left.
  Future<void> _stepEpisode(int delta) async {
    final detail = _detail;
    final episode = _episode;
    if (detail == null || episode == null || _opening || _disposed) return;
    final index = detail.episodes.indexWhere((e) => e.vid == episode.vid && e.index == episode.index);
    final target = index + delta;
    if (index < 0 || target < 0 || target >= detail.episodes.length) {
      showDsToast(context: context, title: delta < 0 ? context.t.hongguo.firstEpisode : context.t.hongguo.lastEpisode);
      return;
    }
    _checkpoint();
    // The veil waits off the stage on the side the finger left, then slides
    // over the picture while the next episode resolves.
    setState(() {
      _veilDir = delta;
      _veilOn = false;
    });
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    setState(() => _veilOn = true);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    setState(() => _veilDir = 0);
    await _advanceToEpisode(detail.episodes[target]);
  }

  /// The picture's own sheet context — what the sheets need to know.
  HongguoStageContext _stage() {
    final detail = _detail;
    return HongguoStageContext(
      seriesId: detail?.meta.seriesId ?? _activeSeries?.seriesId ?? '',
      title: detail?.meta.title ?? _activeSeries?.title ?? '',
      detail: detail,
      episode: _episode,
      speed: _speed,
      onSpeed: (speed) => unawaited(_setSpeed(speed)),
      onPlayEpisode: (episode) {
        if (detail != null) unawaited(_advanceToEpisode(episode));
      },
      onOpenDetail: () {
        final series = _activeSeries;
        if (series != null) _openSeriesRoute(series);
      },
      fit: _fit,
      onFit: (fit) => setState(() => _fit = fit),
      sleepLabel: _sleep.label(context.t),
      onPickSleep: _pickSleep,
      onDismiss: _dismissActive,
    );
  }

  // ---------------------------------------------------------------------------
  // 不感兴趣
  // ---------------------------------------------------------------------------

  /// Puts the drama on the picture away from the feed for this session; the
  // toast takes it back.
  void _dismissActive() {
    final series = _activeSeries;
    if (series == null) return;
    ref.read(hongguoHomeProvider.notifier).dismiss(series.seriesId);
    showDsToast(
      context: context,
      title: context.t.hongguo.feedDislikeDone(title: series.title),
      actionLabel: context.t.hongguo.feedDislikeUndo,
      onAction: () => ref.read(hongguoHomeProvider.notifier).undoDismiss(series.seriesId),
    );
  }

  // ---------------------------------------------------------------------------
  // The sleep timer
  // ---------------------------------------------------------------------------

  void _pickSleep(HongguoSleepPick pick) {
    if (pick.minutes > 0) {
      _sleep.afterMinutes(pick.minutes);
    } else if (pick.episodes > 0) {
      _sleep.afterEpisodes(pick.episodes);
    } else {
      _sleep.cancel();
    }
    _sleepPoll?.cancel();
    if (_sleep.active) _sleepPoll = Timer.periodic(const Duration(seconds: 1), (_) => _pollSleep());
    if (mounted) setState(() {});
  }

  void _pollSleep() {
    if (!_sleep.poll()) return;
    _sleepPoll?.cancel();
    unawaited(_stopForSleep());
    if (mounted) setState(() {});
  }

  // ---------------------------------------------------------------------------
  // Keys
  // ---------------------------------------------------------------------------

  KeyEventResult _onFeedKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.space || key == LogicalKeyboardKey.mediaPlayPause) {
      _togglePlayPause();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      unawaited(_stepEpisode(1));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      unawaited(_stepEpisode(-1));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown || key == LogicalKeyboardKey.arrowUp) {
      _stepDrama(key == LogicalKeyboardKey.arrowDown ? 1 : -1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape && _chromeUp) {
      _hideChrome();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// ↑/↓ walk to the next or previous drama the way a swipe does, and stop
  /// at either end rather than bouncing.
  void _stepDrama(int delta) {
    if (!_page.hasClients || !_page.position.hasContentDimensions) return;
    final at = _page.page?.round() ?? 0;
    final last = (_page.position.maxScrollExtent / _page.position.viewportDimension).round();
    final target = (at + delta).clamp(0, last);
    if (target == at) return;
    final motion = PlMotion.of(context);
    _page.animateToPage(target, duration: motion.move, curve: motion.moveCurve);
  }

  void _openPlayerRoute() {
    final series = _activeSeries;
    if (series == null) return;
    final episode = _episode ?? _manualNext;
    _checkpoint();
    if (episode == null) {
      if (hongguoSeriesOpenable(series)) {
        unawaited(context.push(RouteNames.hongguoSeriesFor(series.seriesId)));
      }
      return;
    }
    final position = (_transport?.position.inMilliseconds ?? 0) / 1000;
    final resume = position > 1 ? position : null;
    unawaited(
      context.push(
        RouteNames.hongguoPlayerFor(
          series.seriesId,
          vid: episode.vid,
          resumeSeconds: _manualNext != null ? null : resume,
          index: episode.index,
        ),
      ),
    );
  }

  void _openSeriesRoute(HongguoSeries series) {
    if (!hongguoSeriesOpenable(series)) return;
    _checkpoint();
    unawaited(context.push(RouteNames.hongguoSeriesFor(series.seriesId)));
  }

  void _openComments() {
    if (_detail == null || _episode == null) return;
    _wakeChrome();
    unawaited(showHongguoCommentsSheet(context, _stage()));
  }

  void _openMore() {
    if (_activeSeries == null) return;
    _wakeChrome();
    unawaited(showHongguoMoreSheet(context, _stage()));
  }

  void _openEpisodes() {
    if (_detail == null) return;
    _wakeChrome();
    unawaited(showHongguoEpisodeSheet(context, _stage()));
  }

  void _openSpeed() {
    _wakeChrome();
    unawaited(showHongguoSpeedSheet(context, _stage()));
  }

  void _toggleDanmaku() {
    final notifier = ref.read(hongguoDanmakuSettingsProvider.notifier);
    unawaited(notifier.setEnabled(value: !ref.read(hongguoDanmakuSettingsProvider).enabled));
  }

  void _bind(PlayerHandle handle) {
    unawaited(_transportSub?.cancel() ?? Future<void>.value());
    unawaited(_eventSub?.cancel() ?? Future<void>.value());
    unawaited(_geometrySub?.cancel() ?? Future<void>.value());
    _geometrySub = handle.geometryController.state.listen((state) {
      if (_disposed || _handle != handle) return;
      final size = state.geometry.videoSize;
      if (size.width <= 0 || size.height <= 0) return;
      final ratio = size.width / size.height;
      if (!ratio.isFinite || (_aspectRatio - ratio).abs() < 0.02) return;
      _aspectRatio = ratio;
      if (mounted) setState(() {});
    }, onError: (Object _) {});
    _transportSub = handle.playbackStream.listen((state) {
      if (_disposed || _handle != handle) return;
      final wasPlaying = _transport?.isPlaying ?? false;
      _transport = state;
      if (state.isPlaying && !wasPlaying) _holdSound();
      if (mounted) setState(() {});
      final detail = _detail;
      final episode = _episode;
      if (state.initialized && detail != null && episode != null) {
        _danmakuNotifier.start(
          detail.meta.seriesId,
          episode.vid,
          state.duration.inMilliseconds,
          () => _transport?.position.inMilliseconds ?? 0,
        );
      }
    }, onError: (Object _) {});
    _eventSub = handle.adapterEvents.listen((event) {
      if (_disposed || _handle != handle) return;
      switch (event) {
        case PlayerAdapterCompleted():
          if (!_opening) unawaited(_cardFinished());
        case final PlayerAdapterErrorEvent error:
          if (!_opening && _cardError != error.message && mounted) {
            setState(() => _cardError = hongguoFailureText(error.message));
          }
        default:
          break;
      }
    }, onError: (Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final home = ref.watch(hongguoHomeProvider);
    ref.listen(hongguoHomeProvider, (previous, next) {
      if (!mounted) return;
      if (previous != null && previous.genre != next.genre) {
        _resetToStart();
        return;
      }
      if (next.items.isEmpty) return;
      if (_activeIndex < 0) {
        _onPageChanged(0);
        return;
      }
      // 不感兴趣 took the drama under the viewer away, or an undo put one
      // back: the row at the active index names another drama now.
      if (_activeIndex < next.items.length && next.items[_activeIndex].seriesId != _openedSeriesId) {
        if (previous != null && next.dismissed.length < previous.dismissed.length) {
          // The undo: the drama came back at its own row; go and meet it there.
          final restored = previous.dismissed.where((id) => !next.dismissed.contains(id)).firstOrNull;
          final at = restored == null ? -1 : next.items.indexWhere((item) => item.seriesId == restored);
          if (at >= 0) {
            _checkpoint();
            _retireCardFields();
            _chromeTimer?.cancel();
            setState(() {
              _activeIndex = at;
              _chromeUp = false;
            });
            if (_page.hasClients && (_page.page?.round() ?? at) != at) _page.jumpToPage(at);
            _openActiveCard();
            return;
          }
        }
        if (!_cardShowing) {
          _openActiveCard();
        } else if (_openedSeriesId != null) {
          // Another drama stands where this one was opened: retire the
          // handle's episode and open the new row in its place.
          _checkpoint();
          _retireCardFields();
          _chromeTimer?.cancel();
          setState(() => _chromeUp = false);
          _openActiveCard();
        }
        return;
      }
      if (!_cardShowing && _activeIndex < next.items.length && (_page.page?.round() ?? 0) == _activeIndex) {
        _openActiveCard();
      }
    });
    if (home.items.isEmpty) {
      final dark = DsTheme.of(context).copyWith(brightness: Brightness.dark);
      return ColoredBox(
        color: OnVideoColors.ground,
        child: DsTheme(
          data: dark,
          child: Center(
            child: home.loading
                ? const DsSpinner(style: DsSpinnerStyle(size: 28, color: OnVideoColors.foreground))
                : DsEmptyState(
                    icon: const DsIcon(DsIcons.clapperboard),
                    title: Text(t.common.empty),
                    description: Text(home.error ?? t.hongguo.noResultsDescription),
                    actions: [
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        leading: const DsIcon(DsIcons.refreshCw, size: 16),
                        onPressed: () => unawaited(ref.read(hongguoHomeProvider.notifier).retry()),
                        child: Text(t.common.retry),
                      ),
                    ],
                  ),
          ),
        ),
      );
    }
    final tv = ref.watch(adaptiveDeviceProvider.select((device) => device.isTv));
    final safeTop = MediaQuery.paddingOf(context).top;
    final drawer = Scaffold.maybeOf(context);
    return Focus(
      focusNode: _feedFocus,
      // The remote owns its own keys through the TV scope; a desktop's
      // keyboard lands here.
      autofocus: !tv,
      onKeyEvent: _onFeedKey,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _page,
            scrollDirection: Axis.vertical,
            itemCount: home.items.length,
            onPageChanged: _onPageChanged,
            itemBuilder: (context, index) {
              final active = index == _activeIndex;
              final detail = active ? _detail : null;
              final episode = active ? _episode : null;
              return _FeedCard(
                key: ValueKey('hongguo-feed-card:${home.items[index].seriesId}'),
                series: home.items[index],
                active: active,
                handle: active ? _handle : null,
                detail: detail,
                episode: episode,
                manualNext: active ? _manualNext : null,
                rendition: active ? _rendition : null,
                aspectRatio: _aspectRatio,
                opening: active && _opening,
                error: active ? _cardError : null,
                transport: active ? _transport : null,
                flashIcon: active ? _flashIcon : null,
                chromeUp: active && _chromeUp,
                speedLabel: playerRateLabel(_speedHolding ? 2.0 : _speed),
                speedHolding: _speedHolding,
                veilDir: active ? _veilDir : 0,
                veilOn: active && _veilOn,
                fit: _fit,
                aiGenerated: widget.genre == HongguoGenre.aiSeries,
                favored: ref.watch(
                  hongguoLibraryProvider.select((library) => library.isFavorite(home.items[index].seriesId)),
                ),
                onTogglePlay: _togglePlayPause,
                onToggleDanmaku: _toggleDanmaku,
                onToggleFavorite: () => _toggleFavorite(home.items[index]),
                onShare: () => unawaited(
                  shareHongguoSeries(context, title: home.items[index].title, seriesId: home.items[index].seriesId),
                ),
                onOpenPlayer: _openPlayerRoute,
                onOpenSeries: _openSeriesRoute,
                onOpenComments: _openComments,
                onOpenMore: _openMore,
                onOpenEpisodes: _openEpisodes,
                onOpenSpeed: _openSpeed,
                onBack: _chromeBack,
                onSpeedLongPress: _beginSpeedHold,
                onSpeedLongPressEnd: _endSpeedHold,
                onStep: _stepEpisode,
                onRetry: () => unawaited(_openCard(home.items[index])),
              );
            },
          ),
          // The head: the genres while the chrome is down, the chrome's own
          // row once it is up (drawn by the card, the head stands down).
          PositionedDirectional(
            top: 0,
            start: 0,
            end: 0,
            child: HongguoFeedScrim(
              edge: VerticalDirection.up,
              child: Padding(
                padding: EdgeInsets.only(top: safeTop),
                child: AnimatedSwitcher(
                  duration: PlMotion.of(context).crossfade,
                  switchInCurve: PlMotion.of(context).fadeCurve,
                  switchOutCurve: PlMotion.of(context).fadeOutCurve,
                  child: _chromeUp
                      ? const SizedBox(height: 56, key: ValueKey('hongguo-feed-head-down'))
                      : HongguoFeedTabs(
                          key: const ValueKey('hongguo-feed-head'),
                          tabs: [
                            (value: '', label: t.hongguo.homeTabAll),
                            for (final value in HongguoGenre.values) (value: value.name, label: value.label(t)),
                          ],
                          value: widget.genre?.name ?? '',
                          onChanged: (name) =>
                              widget.onGenreChanged(name.isEmpty ? null : HongguoGenre.values.byName(name)),
                          onSearch: () => openModuleLanding(
                            context,
                            ref,
                            module: AppModule.hongguo,
                            item: NavigationItem.hongguoSearch,
                          ),
                          onMenu: drawer?.hasDrawer == true ? () => drawer!.openDrawer() : null,
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The rail's heart: the local library's favorite, said in a toast.
  void _toggleFavorite(HongguoSeries series) {
    final meta = _detail?.meta;
    final t = context.t;
    final added = ref
        .read(hongguoLibraryProvider.notifier)
        .toggleFavorite(
          HongguoSeries(
            seriesId: meta?.seriesId ?? series.seriesId,
            title: meta?.title ?? series.title,
            cover: meta?.cover.isNotEmpty == true ? meta!.cover : series.cover,
            intro: meta?.intro ?? series.intro,
            episodeCount: meta != null && meta.episodeCount > 0 ? meta.episodeCount : series.episodeCount,
          ),
        );
    showDsToast(context: context, title: added ? t.hongguo.favoriteToggleOn : t.hongguo.favoriteToggleOff);
  }
}

/// One card of the feed: the picture, its danmaku and the words and verbs the
/// official app draws around it — the bare rail at the end edge, the drama's
/// block at the bottom-start, the way into the full player under them — and,
/// once tapped, the chrome in their place. A wide window centres a 9:16
/// column of the picture over the cover's own blur; a phone holds it full.
final class _FeedCard extends ConsumerWidget {
  const _FeedCard({
    required this.series,
    required this.active,
    required this.chromeUp,
    required this.speedLabel,
    required this.speedHolding,
    required this.favored,
    required this.onOpenPlayer,
    required this.onOpenSeries,
    required this.onOpenComments,
    required this.onOpenMore,
    required this.onOpenEpisodes,
    required this.onOpenSpeed,
    required this.onBack,
    required this.onSpeedLongPress,
    required this.onSpeedLongPressEnd,
    required this.onStep,
    required this.onRetry,
    required this.onTogglePlay,
    required this.onToggleDanmaku,
    required this.onToggleFavorite,
    required this.onShare,
    this.handle,
    this.detail,
    this.episode,
    this.manualNext,
    this.rendition,
    this.aspectRatio = 0,
    this.opening = false,
    this.error,
    this.transport,
    this.flashIcon,
    this.veilDir = 0,
    this.veilOn = false,
    this.fit,
    this.aiGenerated = false,
    super.key,
  });

  final HongguoSeries series;
  final bool active;
  final PlayerHandle? handle;
  final HongguoSeriesDetail? detail;
  final HongguoEpisode? episode;
  final HongguoEpisode? manualNext;
  final HongguoRendition? rendition;
  final double aspectRatio;
  final PlayerTransportState? transport;
  final bool opening;
  final String? error;

  /// Whether the chrome layer stands over the card's default face.
  final bool chromeUp;
  final String speedLabel;
  final bool speedHolding;
  final bool favored;
  final int veilDir;
  final bool veilOn;
  final PlaybackFit? fit;
  final bool aiGenerated;
  final DsIconData? flashIcon;
  final VoidCallback onOpenPlayer;
  final void Function(HongguoSeries series) onOpenSeries;
  final VoidCallback onOpenComments;
  final VoidCallback onOpenMore;
  final VoidCallback onOpenEpisodes;
  final VoidCallback onOpenSpeed;
  final VoidCallback onBack;
  final VoidCallback onSpeedLongPress;
  final VoidCallback onSpeedLongPressEnd;
  final void Function(int delta) onStep;
  final VoidCallback onRetry;
  final VoidCallback onTogglePlay;
  final VoidCallback onToggleDanmaku;
  final VoidCallback onToggleFavorite;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final meta = detail?.meta;
    final rw = rendition?.width ?? 0;
    final rh = rendition?.height ?? 0;
    final ratio = rw > 0 && rh > 0 ? rw / rh : aspectRatio;
    final landscape = ratio > 1.02;
    final danmaku = ref.watch(hongguoDanmakuSettingsProvider);
    final danmakuItems = active ? ref.watch(hongguoDanmakuProvider).items : const <(int, String)>[];
    final cardEpisode = episode ?? manualNext;
    final bottomInset = math.max(BottomOverlayInset.of(context), MediaQuery.paddingOf(context).bottom);
    final safeTop = MediaQuery.paddingOf(context).top;
    // The head row's own height under the safe area.
    final topInset = safeTop + 52;
    final railBand = HongguoActionRail.widthOf(context);
    final motion = PlMotion.of(context);
    final episodeCount = meta != null && meta.episodeCount > 0
        ? meta.episodeCount
        : (detail?.episodes.length ?? series.episodeCount);
    final duration = transport?.duration.inMilliseconds ?? 0;
    final progress = duration > 0 ? ((transport?.position.inMilliseconds ?? 0) / duration).clamp(0.0, 1.0) : 0.0;
    final pictureFit = fit?.boxFit ?? (landscape ? BoxFit.contain : BoxFit.cover);

    final info = HongguoFeedInfo(
      title: meta?.title ?? series.title,
      onOpen: () => onOpenSeries(series),
      danmakuOn: danmaku.enabled,
      onToggleDanmaku: onToggleDanmaku,
      episodeLabel: cardEpisode == null ? null : t.hongguo.episodeLabel(index: cardEpisode.index),
      intro: meta?.intro.isNotEmpty == true ? meta!.intro : series.intro,
      aiGenerated: aiGenerated,
    );
    final rail = HongguoActionRail(
      bare: true,
      onVideo: true,
      padding: const EdgeInsets.symmetric(vertical: DsSpace.s4),
      actions: [
        HongguoRailAction(
          icon: DsIcons.star,
          fill: favored,
          label: favored ? t.hongguo.favorited : t.hongguo.favorite,
          selected: favored,
          count: series.favoriteText.isNotEmpty ? series.favoriteText : null,
          onPressed: onToggleFavorite,
        ),
        HongguoRailAction(icon: DsIcons.messageCircle, label: t.hongguo.comments, onPressed: onOpenComments),
        // The platform's like count, read-only here: a tap says so.
        HongguoRailAction(
          icon: DsIcons.heart,
          label: t.hongguo.likes,
          count: series.likeText.isNotEmpty ? series.likeText : null,
          onPressed: () => showDsToast(context: context, title: t.hongguo.likesReadonly),
        ),
        HongguoRailAction(icon: DsIcons.share, label: t.hongguo.share, count: t.hongguo.share, onPressed: onShare),
      ],
    );
    final watchLabel = manualNext != null
        ? t.hongguo.feedPlayNextEpisode(index: manualNext!.index)
        : '${t.hongguo.feedWatchFull} · ${t.hongguo.allEpisodesCount(count: episodeCount)}';
    final pickerLabel = [
      t.hongguo.feedSelectEpisodes,
      if (meta?.finished == true) t.hongguo.finished,
      t.hongguo.allEpisodesCount(count: episodeCount),
    ].join(' · ');

    // The picture and what rides on it at every width.
    Widget picture({required double height}) => SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: Image(
              image: hongguoCoverImage(series.cover),
              fit: landscape ? BoxFit.contain : BoxFit.cover,
              errorBuilder: (context, error, stack) => const SizedBox.shrink(),
            ),
          ),
          if (active && handle != null)
            Positioned.fill(
              child: IgnorePointer(
                child: MediaPlayerView(handle: handle!, fit: pictureFit),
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
          // The veil of a swipe between episodes.
          if (veilDir != 0 || veilOn)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedSlide(
                  duration: motion.move,
                  curve: motion.moveCurve,
                  offset: Offset(veilDir.toDouble(), 0),
                  child: AnimatedOpacity(
                    duration: motion.tone,
                    curve: motion.toneCurve,
                    opacity: veilOn ? 1 : 0,
                    child: const ColoredBox(color: OnVideoColors.ground),
                  ),
                ),
              ),
            ),
          // Tap the picture: play/pause with the chrome; drag it sideways:
          // the episode steps.
          if (active && error == null)
            Positioned.fill(
              child: _SwipeLayer(onTap: onTogglePlay, onStep: detail == null ? null : onStep),
            ),
          if (flashIcon case final icon?)
            Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    width: 64,
                    height: 64,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: OnVideoColors.scrim, shape: BoxShape.circle),
                    child: DsIcon(icon, size: 34, color: OnVideoColors.foreground),
                  ),
                ),
              ),
            ),
          if (active && opening && error == null)
            const Positioned.fill(
              child: IgnorePointer(
                child: Center(child: DsSpinner(style: DsSpinnerStyle(size: 24))),
              ),
            ),
          if (manualNext != null && active && !opening && !chromeUp)
            Positioned.fill(
              child: Center(
                child: PlayerGlassPill(
                  child: PlayerBarButton(
                    label: t.hongguo.feedPlayNextEpisode(index: manualNext!.index),
                    icon: DsIcons.play,
                    onPressed: () => onStep(0),
                  ),
                ),
              ),
            ),
          if (active && error != null)
            Positioned.fill(
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  DsSpace.s16,
                  topInset,
                  DsSpace.s16 + railBand,
                  bottomInset + 132,
                ),
                child: DsTheme(
                  data: DsTheme.of(context).copyWith(brightness: Brightness.dark),
                  child: Center(
                    child: SingleChildScrollView(
                      child: DsEmptyState(
                        icon: const DsIcon(DsIcons.cloudOff),
                        title: Text(t.hongguo.loadFailed),
                        description: Text(error!, maxLines: 3, overflow: TextOverflow.ellipsis),
                        actions: [
                          DsButton(variant: DsButtonVariant.primary, onPressed: onRetry, child: Text(t.common.retry)),
                          DsButton(
                            variant: DsButtonVariant.secondary,
                            onPressed: () => onOpenSeries(series),
                            child: Text(t.hongguo.feedDetailPage),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    // The chrome rows, drawn wherever the frame stands.
    Widget chromeTop({bool padTop = true}) => HongguoFeedScrim(
      edge: VerticalDirection.up,
      child: Padding(
        padding: EdgeInsets.only(top: padTop ? safeTop : 0),
        child: HongguoFeedChromeTop(
          episodeLabel: cardEpisode == null
              ? (meta?.title ?? series.title)
              : t.hongguo.episodeLabel(index: cardEpisode.index),
          speedLabel: speedLabel,
          speedHolding: speedHolding,
          onBack: onBack,
          onSpeed: onOpenSpeed,
          onMore: onOpenMore,
          onSpeedLongPress: onSpeedLongPress,
          onSpeedLongPressEnd: onSpeedLongPressEnd,
        ),
      ),
    );
    Widget chromeBottom({bool padBottom = true}) => HongguoFeedScrim(
      edge: VerticalDirection.down,
      child: Padding(
        padding: EdgeInsets.only(bottom: padBottom ? bottomInset : 0),
        child: HongguoFeedChromeBottom(
          label: pickerLabel,
          onEpisodes: onOpenEpisodes,
          onFullscreen: onOpenPlayer,
          progress: progress,
        ),
      ),
    );

    return ColoredBox(
      color: OnVideoColors.ground,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          // A wide window centres a 9:16 column of the picture over the
          // cover's own blur — the desktop's reading of the official app's
          // full-window portrait; a phone portrait holds it edge to edge.
          final wide = w > 720 && w > h * 0.75;
          if (landscape) {
            // A landscape drama letterboxes: the picture across the width,
            // its words and verbs under it — the official app's own answer.
            return Stack(
              fit: StackFit.expand,
              children: [
                if (wide)
                  PositionedDirectional(
                    start: 0,
                    end: 0,
                    top: 0,
                    bottom: 0,
                    child: _AmbientBackdrop(cover: series.cover),
                  ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          picture(height: h),
                          if (!chromeUp && active && error == null && manualNext == null)
                            PositionedDirectional(
                              bottom: DsSpace.s8,
                              start: 0,
                              end: 0,
                              child: Center(
                                child: PlayerGlassPill(
                                  child: PlayerBarButton(
                                    icon: DsIcons.maximize,
                                    label: t.hongguo.feedWatchFullscreen,
                                    onPressed: onOpenPlayer,
                                  ),
                                ),
                              ),
                            ),
                          if (chromeUp) PositionedDirectional(top: 0, start: 0, end: 0, child: chromeTop()),
                        ],
                      ),
                    ),
                    if (chromeUp)
                      chromeBottom()
                    else ...[
                      Padding(
                        padding: const EdgeInsetsDirectional.only(top: DsSpace.s12, bottom: DsSpace.s12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsetsDirectional.only(start: DsSpace.s16),
                                child: info,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: DsSpace.s8),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(maxHeight: h * 0.42),
                                child: SingleChildScrollView(child: rail),
                              ),
                            ),
                          ],
                        ),
                      ),
                      HongguoFeedWatchBar(
                        label: watchLabel,
                        progress: progress,
                        onPressed: manualNext != null ? () => onStep(0) : onOpenPlayer,
                      ),
                    ],
                  ],
                ),
              ],
            );
          }
          final columnW = wide ? (h * 9 / 16).clamp(0.0, 540.0) : w;
          return Stack(
            fit: StackFit.expand,
            children: [
              if (wide) Positioned.fill(child: _AmbientBackdrop(cover: series.cover)),
              Center(
                child: SizedBox(
                  width: columnW,
                  height: h,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      picture(height: h),
                      if (!chromeUp) ...[
                        // The rail at the picture's end edge, bottom-aligned
                        // over the bar, scrolling when the window is short.
                        PositionedDirectional(
                          top: topInset,
                          bottom: bottomInset + 46 + 150,
                          end: DsSpace.s8,
                          child: Align(
                            alignment: AlignmentDirectional.bottomCenter,
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.symmetric(vertical: DsSpace.s4),
                              child: rail,
                            ),
                          ),
                        ),
                        // The drama's block at the bottom-start, clear of the rail.
                        PositionedDirectional(
                          start: DsSpace.s16,
                          end: DsSpace.s16 + railBand + DsSpace.s4,
                          bottom: bottomInset + 46 + DsSpace.s12,
                          child: info,
                        ),
                        PositionedDirectional(
                          bottom: bottomInset,
                          start: 0,
                          end: 0,
                          child: HongguoFeedWatchBar(
                            label: watchLabel,
                            progress: progress,
                            onPressed: manualNext != null ? () => onStep(0) : onOpenPlayer,
                          ),
                        ),
                      ] else ...[
                        PositionedDirectional(top: 0, start: 0, end: 0, child: chromeTop()),
                        PositionedDirectional(bottom: 0, start: 0, end: 0, child: chromeBottom()),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The picture's own gesture seat: a tap plays or pauses, a drag that runs
/// 56px sideways steps the episode in the direction the finger left — a
/// deliberate drag, read by its run rather than its fling.
final class _SwipeLayer extends StatefulWidget {
  const _SwipeLayer({required this.onTap, required this.onStep});

  final VoidCallback onTap;
  final ValueChanged<int>? onStep;

  @override
  State<_SwipeLayer> createState() => _SwipeLayerState();
}

final class _SwipeLayerState extends State<_SwipeLayer> {
  double _dragX = 0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onHorizontalDragUpdate: (move) => _dragX += move.delta.dx,
      onHorizontalDragEnd: (_) {
        final dx = _dragX;
        _dragX = 0;
        final onStep = widget.onStep;
        if (onStep != null && dx.abs() >= 56) onStep(dx < 0 ? 1 : -1);
      },
      onHorizontalDragCancel: () => _dragX = 0,
      child: const SizedBox.expand(),
    );
  }
}

/// The cover behind a centred picture on a wide window: itself, blurred and
/// dimmed — a still image filtered once, never the frame per tick.
final class _AmbientBackdrop extends StatelessWidget {
  const _AmbientBackdrop({required this.cover});

  final String cover;

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ui.ImageFilter.blur(sigmaX: 32, sigmaY: 32),
      child: Image(
        image: hongguoCoverImage(cover),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => const SizedBox.shrink(),
      ),
    );
  }
}
