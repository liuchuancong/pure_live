import 'dart:async' show unawaited;
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_lyric/flutter_lyric.dart' as fl;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_sites/live_sites.dart' show SiteIds;
import 'package:live_vod/live_vod.dart' show LyricQuery, VodChapter, VodVideo;
import 'package:media_core/media_core.dart' show PresentationMode;
import 'package:pure_live/app/navigation/shell_navigation.dart' show popPageOrOpenModule, pushFromOverlay;
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/app/providers/window/presentation/presentation_providers.dart'
    show RoomPresentationController, roomPresentationProvider;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/app/windows/chrome/window_chrome.dart' show WindowCaptionButton, WindowChromeState;
import 'package:pure_live/features/account/account.dart' show accountsProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/module_route_chrome.dart' show StageTopBar;
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/bilimusic/eq/bilimusic_eq.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_detail_cache.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_models.dart';
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/settings/bilimusic_settings.dart';
import 'package:pure_live/modules/bilimusic/views/bili_comments_panel.dart';
import 'package:pure_live/modules/bilimusic/views/bili_row_menu.dart';
import 'package:pure_live/modules/bilimusic/views/bili_song_menu_actions.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_actions.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_queue_panel.dart' show biliOpenQueuePanel;
import 'package:pure_live/modules/bilimusic/views/bilimusic_song_row.dart' show biliFormatClock;
import 'package:pure_live/modules/bilimusic/views/bilimusic_video_actions.dart' show biliQuickSongOf;
import 'package:pure_live/modules/music/lyric/settings/music_lyric_settings.dart'
    show MusicLyricAlignment, MusicLyricsSettings, musicLyricsSettingsProvider;
import 'package:pure_live/modules/music/playback/eq/config/music_eq_config.dart' show musicEqProvider;
import 'package:pure_live/modules/music/widgets/music_now_playing_bar.dart' show kMusicRates;
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/shared/enums/app_module.dart' show AppModule;
import 'package:pure_live/shared/lyric/pure_lyric_adapter.dart';
import 'package:pure_live/shared/network/failure_text.dart' show vodFailureText;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';
import 'package:pure_live/shared/shared.dart' show NavigationItem, cachedImage, playerRateLabel;
import 'package:pure_live/shared/widgets/app_panel.dart' show AppPanel, showAppPanel;

enum _BiliStageTab { lyrics, related, chapters }

const DsSliderStyle _kStageWhiteSlider = DsSliderStyle(
  height: 28,
  trackHeight: 4,
  trackColor: OnVideoColors.track,
  fillColor: OnVideoColors.foreground,
  thumbColor: OnVideoColors.foreground,
  thumbSize: 12,
);

/// B站音乐沉浸播放舞台 `/bilimusic/player`：
/// - 全页统一局部 dark `DsTheme`（`stageTheme`），按钮/chip/分段/空态/错误色
///   全从 dark 主题取 token，不混外层浅色 `colors`；舞台文字/滑杆用白系
///   `OnVideoColors`；封面恒 `16:9` `BoxFit.contain` 完整显示不裁两侧文字；
/// - 顶栏 `StageTopBar`（`fullscreen` 传真实态，三键紧贴 `y=0..44` 且在
///   `fullscreen` 时不画；`StageTopBar` 自带唯一 `Expanded(WindowDragArea)`）；
/// - 原假胶囊 `lyricPill` 改为真实可点的字幕轨/歌词源下拉按钮（当前轨名 + 箭头），
///   轨道列表存入播放 state 可手动切轨、切纯歌词、手动 LRCLIB 匹配、调歌词偏移；
/// - 音质 `setQuality` 立即重开当前流保进度与播放态；永远只播音频流；字幕歌词
///   `lyricsLoading` 防闪空、空态给真实行动按钮、`end=0` 用下一行补齐、对齐读用户
///   设置、歌词副作用全部在 `ref.listen`/回调里而非 `build`；
/// - 右栏 `歌词 / 相关 / 章节` 分段（`DsSegmentedControl` 原生焦点环），相关点行
///   并入当前剩余队列播放（不清空原队列）；评论浮层接真实 B站评论且避开 Dock；
/// - 音效内嵌打开 B站自己的 EQ 面板（`followMusicEq` 显式开启才链到全局音效中心）；
/// - Dock 白系滑杆、三档宽度、队列按钮恒在、倍速真实档位按钮自然宽、禁 `FittedBox`；
/// - TV 不劫持 `←/→` seek、不画裸 `autofocus`、不嵌 `TvPageShell`、控件 ≥48。
final class BiliMusicPlayerPage extends ConsumerStatefulWidget {
  const BiliMusicPlayerPage({super.key});

  @override
  ConsumerState<BiliMusicPlayerPage> createState() => _BiliMusicPlayerPageState();
}

final class _BiliMusicPlayerPageState extends ConsumerState<BiliMusicPlayerPage> {
  final fl.LyricController _lyricController = fl.LyricController();
  late final BiliMusicLibraryController _library;
  late final RoomPresentationController _presentation;
  final GlobalKey _dockKey = GlobalKey();

  List<BiliLyricLine>? _loadedLyrics;
  String? _lastSongKey;
  String _relatedBvid = '';
  String _relatedPending = '';
  List<VodVideo> _related = const [];
  bool _relatedLoading = false;
  String? _relatedError;

  _BiliStageTab _tab = _BiliStageTab.lyrics;
  bool _trackPanelOpen = false;
  bool _manualMatchOpen = false;
  bool _manualMatching = false;
  int _lyricOffsetMs = 0;
  double? _drag;
  double _dockHeight = 108;

  final TextEditingController _manualTitle = TextEditingController();
  final TextEditingController _manualArtist = TextEditingController();
  final FocusNode _manualTitleFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _library = ref.read(biliMusicLibraryProvider.notifier);
    _presentation = ref.read(roomPresentationProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final playback = ref.read(biliMusicPlaybackProvider);
      _lastSongKey = playback.song?.key;
      _prefillManualQuery(playback.song);
      _applyLyricsDocument(playback.lyrics);
      if (playback.lyrics.isNotEmpty) _lyricController.setPosition(playback.position);
      if (_tab == _BiliStageTab.related && playback.song != null) {
        unawaited(_ensureRelated(playback.song!.bvid));
      }
    });
  }

  @override
  void dispose() {
    // Never read `ref` in dispose: cached presentation controller exits bare
    // fullscreen safely after the page leaves.
    unawaited(_presentation.exitBareFullscreen());
    _lyricController.dispose();
    _manualTitle.dispose();
    _manualArtist.dispose();
    _manualTitleFocus.dispose();
    super.dispose();
  }

  void _prefillManualQuery(BiliSong? song) {
    if (song == null) return;
    final parsed = LyricQuery.fromVideoTitle(song.title, uploader: song.up.isEmpty ? null : song.up);
    _manualTitle.text = parsed.title;
    _manualArtist.text = parsed.artist;
  }

  void _applyLyricsDocument(List<BiliLyricLine> lines) {
    if (!mounted || identical(lines, _loadedLyrics)) return;
    _loadedLyrics = lines;
    if (lines.isEmpty) {
      _lyricController.clear();
    } else {
      _lyricController
        ..loadDocument(biliLyricsToFlutterDocument(lines))
        ..setPosition(ref.read(biliMusicPlaybackProvider).position);
    }
  }

  void _checkpoint(BiliMusicPlayback playback) {
    final song = playback.song;
    if (song != null && playback.position > Duration.zero) {
      _library.recordPlay(song, positionMs: playback.position.inMilliseconds);
    }
  }

  bool _isEditingText() {
    final node = FocusManager.instance.primaryFocus;
    if (node == null) return false;
    if (node == _manualTitleFocus) return true;
    return node.context?.widget is EditableText;
  }

  /// Unified back ladder shared by visible back, Esc, Alt+←, system back and TV BACK.
  void _handleBack() {
    if (_isEditingText()) {
      FocusManager.instance.primaryFocus?.unfocus();
      return;
    }
    if (_trackPanelOpen || _manualMatchOpen) {
      setState(() {
        _trackPanelOpen = false;
        _manualMatchOpen = false;
      });
      return;
    }
    if (ref.read(roomPresentationProvider) != PresentationMode.normal) {
      unawaited(_presentation.exitBareFullscreen());
      return;
    }
    _checkpoint(ref.read(biliMusicPlaybackProvider));
    if (!mounted) return;
    popPageOrOpenModule(
      context,
      ref,
      fallbackModule: AppModule.biliMusic,
      fallbackItem: NavigationItem.biliMusicHome,
    );
  }

  Future<void> _toggleFullscreen() => _presentation.toggleBareFullscreen();

  Future<void> _ensureRelated(String bvid, {bool force = false}) async {
    if (bvid.isEmpty || (!force && bvid == _relatedBvid && (_related.isNotEmpty || _relatedLoading)) || (_relatedLoading && !force)) {
      if (_relatedLoading && bvid.isNotEmpty && bvid != _relatedBvid) _relatedPending = bvid;
      return;
    }
    if (mounted) {
      setState(() {
        _relatedBvid = bvid;
        _relatedLoading = true;
        _relatedError = null;
        _related = const [];
      });
    }
    try {
      final list = await ref.read(vodClientProvider).related(bvid);
      if (!mounted) return;
      if (_relatedBvid != bvid) {
        _relatedLoading = false;
        unawaited(_ensureRelated(bvid, force: true));
        return;
      }
      setState(() {
        _related = list;
        _relatedLoading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      if (_relatedBvid != bvid) {
        _relatedLoading = false;
        unawaited(_ensureRelated(bvid, force: true));
        return;
      }
      setState(() {
        _relatedError = vodFailureText(error);
        _relatedLoading = false;
      });
    }
    final pending = _relatedPending;
    _relatedPending = '';
    if (mounted && pending.isNotEmpty && pending != _relatedBvid) unawaited(_ensureRelated(pending));
  }

  /// Related tap merges this video's parts and remaining related items INTO
  /// the current queue (without wiping the listener's queue) and plays from
  /// the clicked item.
  Future<void> _playRelatedMerged(VodVideo video) async {
    final bvid = video.bvid ?? video.id;
    try {
      await biliWithBusy(ref, 'rel:$bvid', () async {
        final songs = await biliExpandVideoToSongs(ref.read(vodClientProvider), video);
        if (!mounted || songs.isEmpty) return;
        final playback = ref.read(biliMusicPlaybackProvider);
        final nextQueue = [...playback.queue];
        for (final part in songs) {
          if (!nextQueue.any((entry) => biliSongMatches(entry, part))) nextQueue.add(part);
        }
        for (final rel in _related) {
          final qs = biliQuickSongOf(rel);
          if (!nextQueue.any((entry) => entry.bvid == qs.bvid)) nextQueue.add(qs);
        }
        var idx = nextQueue.indexWhere((entry) => biliSongMatches(entry, songs.first));
        if (idx < 0) idx = 0;
        await ref.read(biliMusicPlaybackProvider.notifier).play(
          songs.first,
          queue: nextQueue,
          index: idx,
          forceReload: true,
        );
      });
    } on Object catch (error) {
      if (!mounted) return;
      showDsToast(context: context, title: vodFailureText(error), status: DsStatus.danger);
    }
  }

  Future<void> _openUploaderOf(BiliSong song) async {
    if (!mounted) return;
    var mid = song.upMid;
    if (mid <= 0) {
      try {
        final detail = await biliLoadDetailCached(ref.read(vodClientProvider), song.bvid);
        mid = detail.uploaderMid ?? 0;
      } on Object catch (error) {
        if (!mounted) return;
        showDsToast(context: context, title: vodFailureText(error), status: DsStatus.danger);
        return;
      }
    }
    if (!mounted || mid <= 0) return;
    unawaited(context.push('/vod/u/$mid'));
  }

  Future<void> _openCommentsPanel(BiliSong song, {int? cid}) {
    final detail = ref.read(biliMusicDetailProvider(song.bvid)).value;
    final aid = song.aid > 0 ? song.aid : (detail?.aid ?? 0);
    return showAppPanel<void>(
      context: context,
      scrim: DsScrim.clear,
      builder: (panelContext) => AppPanel(
        title: Text(context.t.vod.comments),
        style: const DsPanelStyle(width: 380),
        scrollable: false,
        minChildHeight: 0,
        bottomClearance: _dockHeight + 4,
        child: BiliSongCommentsPanel(
          bvid: song.bvid,
          initialAid: aid,
          upMid: song.upMid,
          cid: cid ?? song.cid,
        ),
      ),
    );
  }

  Future<void> _runManualMatch() async {
    if (_manualMatching) return;
    final t = context.t;
    setState(() => _manualMatching = true);
    final ok = await ref.read(biliMusicPlaybackProvider.notifier).matchLyricsManually(
      title: _manualTitle.text,
      artist: _manualArtist.text,
    );
    if (!mounted) return;
    setState(() {
      _manualMatching = false;
      if (ok) {
        _manualMatchOpen = false;
        _trackPanelOpen = false;
      }
    });
    showDsToast(
      context: context,
      title: ok
          ? t.music.lyricSearchApplied(title: _manualTitle.text.trim())
          : t.bilimusic.lyricMatchNotFound,
      status: ok ? DsStatus.success : DsStatus.warning,
    );
  }

  @override
  Widget build(BuildContext context) {
    final outerTheme = DsTheme.of(context);
    final stageTheme = outerTheme.copyWith(brightness: Brightness.dark);

    // Side effects live in listeners / callbacks — never inside build.
    ref.listen<List<BiliLyricLine>>(biliMusicPlaybackProvider.select((s) => s.lyrics), (_, next) {
      _applyLyricsDocument(next);
    });
    ref.listen<Duration>(biliMusicPlaybackProvider.select((s) => s.position), (_, next) {
      if (mounted && (_loadedLyrics?.isNotEmpty ?? false)) {
        _lyricController.setPosition(next);
      }
    });
    ref.listen(biliMusicPlaybackProvider.select((s) => s.song?.bvid), (_, bvid) {
      if (bvid != null && bvid.isNotEmpty && _tab == _BiliStageTab.related) {
        unawaited(_ensureRelated(bvid));
      }
    });
    ref.listen(accountsProvider.select((a) => a.credentials[SiteIds.bilibili]?.userId), (prev, next) {
      if (prev != next && mounted) {
        unawaited(ref.read(biliMusicPlaybackProvider.notifier).reloadLyrics());
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final h = _dockKey.currentContext?.size?.height;
      if (!mounted || h == null) return;
      if ((h - _dockHeight).abs() > 0.5) setState(() => _dockHeight = h);
    });

    return DsTheme(
      data: stageTheme,
      child: Builder(
        builder: (context) {
          final t = context.t;
          final colors = DsTheme.colorsOf(context);
          final playback = ref.watch(biliMusicPlaybackProvider);
          final isTv = ref.watch(adaptiveDeviceProvider.select((d) => d.isTv));
          final fullscreen = ref.watch(
            roomPresentationProvider.select(
              (mode) => mode == PresentationMode.fullscreen || mode == PresentationMode.windowFullscreen,
            ),
          );
          final song = playback.song;

          if (song?.key != _lastSongKey) {
            _lastSongKey = song?.key;
            final lyricsSnapshot = playback.lyrics;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              _prefillManualQuery(ref.read(biliMusicPlaybackProvider).song);
              _applyLyricsDocument(lyricsSnapshot);
            });
          }

          final coverUrl = song?.cover.trim() ?? '';
          final coverImage = coverUrl.isEmpty
              ? null
              : cachedImage(coverUrl, policy: ImageCachePolicies.videoCover);

          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _handleBack();
            },
            child: CallbackShortcuts(
              bindings: _buildShortcuts(isTv),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: OnVideoColors.ground),
                  if (coverImage != null)
                    Positioned.fill(
                      child: RepaintBoundary(
                        child: ImageFiltered(
                          imageFilter: ImageFilter.blur(sigmaX: 42, sigmaY: 42),
                          child: Transform.scale(
                            scale: 1.4,
                            child: Image(
                              image: coverImage,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const ColoredBox(color: OnVideoColors.ground),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            OnVideoColors.ground.withValues(alpha: 0.78),
                            OnVideoColors.ground.withValues(alpha: 0.68),
                            OnVideoColors.ground.withValues(alpha: 0.9),
                          ],
                        ),
                      ),
                    ),
                  ),
                  LayoutBuilder(
                    builder: (context, box) {
                      final windowH = box.maxHeight;
                      final windowW = box.maxWidth;
                      final singleLineDock = windowH < 430 && windowW >= 560;
                      final topBar = _buildTopBar(context, playback, song, fullscreen: fullscreen, isTv: isTv);

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (WindowChromeState.drawsStrip)
                            topBar
                          else
                            SafeArea(bottom: false, child: topBar),
                          Expanded(
                            child: song == null
                                ? _emptyStage(t, playback)
                                : _buildStageBody(context, playback, song, isTv: isTv),
                          ),
                          KeyedSubtree(
                            key: _dockKey,
                            child: _buildDock(
                              context,
                              playback,
                              song: song,
                              singleLine: singleLineDock,
                              isTv: isTv,
                              colors: colors,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Map<ShortcutActivator, VoidCallback> _buildShortcuts(bool isTv) {
    return <ShortcutActivator, VoidCallback>{
      const SingleActivator(LogicalKeyboardKey.escape): _handleBack,
      const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): _handleBack,
      if (!isTv) ...{
        const SingleActivator(LogicalKeyboardKey.space): () {
          if (!_isEditingText()) unawaited(ref.read(biliMusicPlaybackProvider.notifier).toggle());
        },
        const SingleActivator(LogicalKeyboardKey.keyF): () {
          if (!_isEditingText()) unawaited(_toggleFullscreen());
        },
        const SingleActivator(LogicalKeyboardKey.f11): () {
          if (!_isEditingText()) unawaited(_toggleFullscreen());
        },
        const SingleActivator(LogicalKeyboardKey.keyM): () {
          if (_isEditingText()) return;
          final muted = ref.read(biliMusicPlaybackProvider).muted;
          unawaited(ref.read(biliMusicPlaybackProvider.notifier).setMuted(muted: !muted));
        },
      },
    };
  }

  List<BiliRowMenuAction> _trackMenuActions(BiliMusicPlayback playback, Translations t) {
    final controller = ref.read(biliMusicPlaybackProvider.notifier);
    return [
      for (final track in playback.subtitleTracks)
        BiliRowMenuAction(
          id: 'track-${track.url}',
          icon: DsIcons.captions,
          label: track.auto ? '${track.languageName} (AI)' : track.languageName,
          checked: playback.selectedSubtitleUrl == track.url && playback.lyricSource == BiliLyricSource.bilibili,
          onPressed: () => unawaited(controller.selectSubtitleTrack(track)),
        ),
      BiliRowMenuAction(
        id: 'lyricsOnly',
        icon: DsIcons.music,
        label: t.bilimusic.subtitleOffPure,
        checked: !playback.subtitleEnabled && playback.lyricSource == BiliLyricSource.lrclib,
        onPressed: () => unawaited(controller.setBilibiliSubtitlesEnabled(enabled: false)),
      ),
      BiliRowMenuAction(
        id: 'lyricsOff',
        icon: DsIcons.x,
        label: t.bilimusic.subtitleOffNone,
        checked: playback.lyricSource == BiliLyricSource.none && !playback.lyricsLoading,
        onPressed: () => unawaited(controller.setBilibiliSubtitlesEnabled(enabled: false, matchLrclib: false)),
      ),
      BiliRowMenuAction(
        id: 'rematch',
        icon: DsIcons.search,
        label: t.bilimusic.lyricRematch,
        onPressed: () => setState(() {
          _tab = _BiliStageTab.lyrics;
          _trackPanelOpen = true;
          _manualMatchOpen = true;
        }),
      ),
    ];
  }

  Widget _buildTopBar(
    BuildContext context,
    BiliMusicPlayback playback,
    BiliSong? song, {
    required bool fullscreen,
    required bool isTv,
  }) {
    final t = context.t;
    final w = MediaQuery.sizeOf(context).width;
    final trackActions = _trackMenuActions(playback, t);
    final qualityTiers = biliQualityMenuTiers(playback);
    final qualityBadge = playback.offline
        ? t.bilimusic.downloadedBadge
        : biliQualityShortLabel(t, playback.servedQuality ?? playback.quality);
    final downgraded = !playback.offline &&
        playback.servedQuality != null &&
        playback.quality != BiliAudioQuality.auto &&
        playback.servedQuality != playback.quality;

    Widget trackDropdown({required bool iconOnly}) {
      final currentLabel = playback.lyricName.trim().isNotEmpty
          ? playback.lyricName
          : switch (playback.lyricSource) {
              BiliLyricSource.bilibili => t.bilimusic.lyricSourceBili,
              BiliLyricSource.lrclib => t.bilimusic.lyricSourceLrclib,
              BiliLyricSource.none => t.bilimusic.lyricPickTrack,
            };
      return DsMenuAnchor(
        semanticLabel: t.bilimusic.subtitleAndLyric,
        items: biliDsMenuItems(trackActions),
        builder: (context, menu, _) {
          if (iconOnly) {
            return WindowCaptionButton(
              semanticLabel: t.bilimusic.subtitleAndLyric,
              icon: DsIcons.captions,
              size: 44,
              ink: OnVideoColors.foreground,
              onPressed: menu.toggle,
            );
          }
          return DsPressable(
            onPressed: menu.toggle,
            semanticLabel: t.bilimusic.subtitleAndLyric,
            builder: (context, states, _) => Container(
              height: 32,
              margin: const EdgeInsetsDirectional.only(start: DsSpace.s4),
              padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8),
              decoration: BoxDecoration(
                color: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                    ? OnVideoColors.foreground.withValues(alpha: 0.14)
                    : OnVideoColors.foreground.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const DsIcon(DsIcons.captions, size: 14, color: OnVideoColors.foreground),
                  const SizedBox(width: DsSpace.s6),
                  Flexible(
                    child: Text(
                      currentLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DsTheme.of(context).typography.caption.copyWith(
                        color: OnVideoColors.foreground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: DsSpace.s4),
                  const DsIcon(DsIcons.chevronDown, size: 13, color: OnVideoColors.inkMuted),
                ],
              ),
            ),
          );
        },
      );
    }

    final leading = <Widget>[
      if (song != null && w >= 600)
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 200),
          child: trackDropdown(iconOnly: false),
        ),
    ];

    final actions = <Widget>[
      if (song != null && !playback.offline && w >= 420)
        DsTooltip(
          message: downgraded
              ? t.bilimusic.qualityDowngraded(
                  requested: biliQualityLabel(t, playback.quality),
                  served: biliQualityLabel(t, playback.servedQuality!),
                )
              : t.bilimusic.qualityLabel,
          excludeFromSemantics: true,
          child: DsMenuAnchor(
            semanticLabel: t.bilimusic.qualityLabel,
            items: [
              for (final tier in qualityTiers)
                DsMenuItem(
                  checked: tier == playback.quality,
                  label: Text(biliQualityLabel(t, tier)),
                  onPressed: () => unawaited(ref.read(biliMusicPlaybackProvider.notifier).setQuality(tier)),
                ),
            ],
            builder: (context, menu, _) => DsPressable(
              onPressed: menu.toggle,
              semanticLabel: t.bilimusic.qualityLabel,
              builder: (context, states, _) => Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8),
                decoration: BoxDecoration(
                  color: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                      ? OnVideoColors.foreground.withValues(alpha: 0.14)
                      : null,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: DsSpace.s4,
                  children: [
                    Text(
                      qualityBadge,
                      maxLines: 1,
                      style: DsTheme.of(context).typography.caption.copyWith(
                        color: downgraded ? DsTheme.colorsOf(context).warning.text : OnVideoColors.foreground,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const DsIcon(DsIcons.chevronDown, size: 12, color: OnVideoColors.inkMuted),
                  ],
                ),
              ),
            ),
          ),
        ),
      if (song != null && w < 600) trackDropdown(iconOnly: true),
      if (w >= 480)
        WindowCaptionButton(
          semanticLabel: fullscreen ? t.player.fullscreenOff : t.player.fullscreen,
          icon: fullscreen ? DsIcons.minimize : DsIcons.maximize,
          size: isTv ? 44 : 40,
          ink: OnVideoColors.foreground,
          onPressed: () => unawaited(_toggleFullscreen()),
        ),
      WindowCaptionButton(
        semanticLabel: t.common.more,
        icon: DsIcons.ellipsisVertical,
        size: isTv ? 44 : 40,
        ink: OnVideoColors.foreground,
        onPressed: () => unawaited(_showPlayerMorePanel(playback, song, showFullscreenItem: w < 480, fullscreen: fullscreen)),
      ),
    ];

    return StageTopBar(
      onBack: _handleBack,
      title: Text(t.music.nowPlaying),
      leading: leading,
      actions: actions,
      fullscreen: fullscreen,
      height: 44,
      backgroundColor: OnVideoColors.solidBar.withValues(alpha: 0.92),
    );
  }

  Widget _emptyStage(Translations t, BiliMusicPlayback playback) {
    final loggedIn = ref.watch(accountsProvider.select((a) => a.credentials[SiteIds.bilibili] != null));
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(DsSpace.s24),
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.music),
          title: Text(playback.error ?? t.bilimusic.nothingPlaying),
          description: Text(loggedIn ? t.bilimusic.recentEmptyDescription : t.bilimusic.discoverRadioEmpty),
          actions: [
            DsButton(
              variant: DsButtonVariant.primary,
              leading: const DsIcon(DsIcons.music, size: 16),
              onPressed: () => popPageOrOpenModule(
                context,
                ref,
                fallbackModule: AppModule.biliMusic,
                fallbackItem: NavigationItem.biliMusicHome,
              ),
              child: Text(t.bilimusic.navSearch),
            ),
            if (playback.queue.isNotEmpty)
              DsButton(
                variant: DsButtonVariant.secondary,
                leading: const DsIcon(DsIcons.play, size: 16),
                onPressed: () => unawaited(ref.read(biliMusicPlaybackProvider.notifier).playAt(playback.index.clamp(0, playback.queue.length - 1))),
                child: Text(t.bilimusic.playAll),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStageBody(
    BuildContext context,
    BiliMusicPlayback playback,
    BiliSong song, {
    required bool isTv,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cw = constraints.maxWidth;
        final bodyH = constraints.maxHeight;
        final wide = cw >= 820 && bodyH >= 340;
        final shortLandscape = bodyH < 340 && cw >= 560;

        final tabs = _stageTabs(playback, isTv: isTv);

        if (wide) {
          final leftW = math.min<double>(400, math.max<double>(280, cw * 0.38));
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1180),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: DsSpace.s24, vertical: DsSpace.s8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: DsSpace.s32,
                  children: [
                    SizedBox(
                      width: leftW,
                      child: _leftStageColumn(
                        context,
                        playback,
                        song,
                        bodyH: bodyH,
                        leftW: leftW,
                        isTv: isTv,
                        includeToolRow: true,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: DsSpace.s8,
                        children: [
                          Align(alignment: AlignmentDirectional.centerStart, child: tabs),
                          Expanded(child: _stagePanelBody(context, playback, song, isTv: isTv)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        if (shortLandscape) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s16,
              children: [
                SizedBox(
                  width: math.min<double>(196, math.max<double>(120, (bodyH - 48) * 16 / 9)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _StageCover(
                        song: song,
                        playing: playback.playing,
                        maxWidth: math.min<double>(196, math.max<double>(120, (bodyH - 48) * 16 / 9)),
                        onToggle: () => unawaited(ref.read(biliMusicPlaybackProvider.notifier).toggle()),
                      ),
                      const SizedBox(height: DsSpace.s6),
                      Text(
                        song.displayTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DsTheme.of(context).typography.labelStrong.copyWith(color: DsTheme.colorsOf(context).text),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: DsSpace.s4,
                    children: [
                      Row(
                        children: [
                          Expanded(child: tabs),
                          const SizedBox(width: DsSpace.s6),
                          ..._compactToolButtons(song, isTv: isTv, compact: true),
                        ],
                      ),
                      Expanded(child: _stagePanelBody(context, playback, song, isTv: isTv)),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        // Narrow portrait / medium window: compact title -> segmented + 3 tools
        // (mutually exclusive with wide left tool row) -> optional bounded cover
        // -> Expanded lyrics / related / chapters floor.
        final titleReserve = MediaQuery.textScalerOf(context).scale(1) > 1.15 ? 140.0 : 118.0;
        final showCover = bodyH >= 470;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s16, vertical: DsSpace.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s6,
            children: [
              Text(
                song.displayTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DsTheme.of(context).typography.title.copyWith(color: DsTheme.colorsOf(context).text, fontSize: 17),
              ),
              Text(
                [
                  if (song.up.trim().isNotEmpty) song.up,
                  if (song.archiveTitle.trim().isNotEmpty && song.archiveTitle.trim() != song.title.trim()) song.archiveTitle,
                ].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DsTheme.of(context).typography.caption.copyWith(color: OnVideoColors.inkMuted),
              ),
              Row(
                children: [
                  Expanded(child: tabs),
                  const SizedBox(width: DsSpace.s8),
                  ..._compactToolButtons(song, isTv: isTv),
                ],
              ),
              if (showCover)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: DsSpace.s4),
                  child: Center(
                    child: _StageCover(
                      song: song,
                      playing: playback.playing,
                      maxWidth: math.min(280, math.min(cw - 40, (bodyH - titleReserve - 120) * 16 / 9)),
                      onToggle: () => unawaited(ref.read(biliMusicPlaybackProvider.notifier).toggle()),
                    ),
                  ),
                ),
              Expanded(child: _stagePanelBody(context, playback, song, isTv: isTv)),
            ],
          ),
        );
      },
    );
  }

  Widget _stageTabs(BiliMusicPlayback playback, {required bool isTv}) {
    final t = context.t;
    final chaptersAvailable = playback.chapters.isNotEmpty;
    final value = _tab == _BiliStageTab.chapters && !chaptersAvailable ? _BiliStageTab.lyrics : _tab;
    return DsSegmentedControl<_BiliStageTab>(
      value: value,
      onChanged: (next) {
        setState(() => _tab = next);
        if (next == _BiliStageTab.related) {
          final bvid = playback.song?.bvid;
          if (bvid != null && bvid.isNotEmpty) unawaited(_ensureRelated(bvid));
        }
      },
      style: DsSegmentedControlStyle(height: isTv ? 48 : 34),
      segments: [
        DsSegment(value: _BiliStageTab.lyrics, label: Text(t.bilimusic.stageLyrics, maxLines: 1, overflow: TextOverflow.ellipsis)),
        DsSegment(value: _BiliStageTab.related, label: Text(t.bilimusic.relatedShort, maxLines: 1, overflow: TextOverflow.ellipsis)),
        if (chaptersAvailable)
          DsSegment(value: _BiliStageTab.chapters, label: Text(t.bilimusic.chapters, maxLines: 1, overflow: TextOverflow.ellipsis)),
      ],
    );
  }

  Widget _leftStageColumn(
    BuildContext context,
    BiliMusicPlayback playback,
    BiliSong song, {
    required double bodyH,
    required double leftW,
    required bool isTv,
    required bool includeToolRow,
  }) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final reserve = (isTv ? 236 : 196) * math.max<double>(1, scale * 0.85);
    final maxCoverByHeight = math.max<double>(110, (bodyH - reserve) * 16 / 9);
    final coverMaxW = math.min<double>(leftW - 16, math.min<double>(380, maxCoverByHeight));
    final curQueueIndex = playback.index >= 0 && playback.queue.isNotEmpty
        ? playback.index.clamp(0, playback.queue.length - 1) + 1
        : 1;

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s8,
      children: [
        Center(
          child: _StageCover(
            song: song,
            playing: playback.playing,
            maxWidth: coverMaxW,
            onToggle: () => unawaited(ref.read(biliMusicPlaybackProvider.notifier).toggle()),
          ),
        ),
        Text(
          playback.queue.length > 1
              ? '${t.music.nowPlaying} · ${t.bilimusic.nowPlayingPart(index: curQueueIndex, total: playback.queue.length)}'
              : t.music.nowPlaying,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.typography.caption.copyWith(color: colors.accentText, fontWeight: FontWeight.w600),
        ),
        Text(
          song.displayTitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.typography.heading.copyWith(color: colors.text, fontSize: 20),
        ),
        if (song.archiveTitle.trim().isNotEmpty && song.archiveTitle.trim() != song.title.trim())
          Text(
            song.archiveTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.caption.copyWith(color: OnVideoColors.inkMuted),
          ),
        if (song.up.trim().isNotEmpty)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: DsPressable(
              onPressed: () => unawaited(_openUploaderOf(song)),
              semanticLabel: t.bilimusic.uploaderHome,
              builder: (context, states, _) {
                final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                return Container(
                  constraints: const BoxConstraints(maxWidth: 240, minHeight: 30),
                  padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s4),
                  decoration: BoxDecoration(
                    color: lit
                        ? OnVideoColors.foreground.withValues(alpha: 0.16)
                        : OnVideoColors.foreground.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: DsSpace.s4,
                    children: [
                      const DsIcon(DsIcons.user, size: 13, color: OnVideoColors.foreground),
                      Flexible(
                        child: Text(
                          song.up,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.caption.copyWith(color: OnVideoColors.foreground),
                        ),
                      ),
                      const DsIcon(DsIcons.chevronRight, size: 12, color: OnVideoColors.inkMuted),
                    ],
                  ),
                );
              },
            ),
          ),
        if (includeToolRow)
          Row(
            children: _wideToolButtons(song, isTv: isTv),
          ),
        ],
      ),
    );
  }

  List<Widget> _wideToolButtons(BiliSong song, {required bool isTv}) {
    final t = context.t;
    final size = isTv ? 48.0 : 42.0;
    final fav = ref.watch(biliMusicLibraryProvider.select((lib) => lib.isFavorite(song)));
    final followEq = ref.watch(biliMusicSettingsProvider.select((s) => s.followMusicEq));
    final eqEnabled = ref.watch((followEq ? musicEqProvider : biliMusicEqProvider).select((eq) => eq.enabled));
    return [
      _StageIconBtn(
        icon: DsIcons.heart,
        label: fav ? t.bilimusic.unlikeLocal : t.bilimusic.likeLocal,
        size: size,
        active: fav,
        onPressed: () => _toggleLocalFav(song),
      ),
      const SizedBox(width: DsSpace.s6),
      _StageIconBtn(
        icon: DsIcons.messageCircle,
        label: t.vod.comments,
        size: size,
        onPressed: () => unawaited(_openCommentsPanel(song)),
      ),
      const SizedBox(width: DsSpace.s6),
      _StageIconBtn(
        icon: DsIcons.captions,
        label: t.bilimusic.subtitleAndLyric,
        size: size,
        active: _trackPanelOpen && _tab == _BiliStageTab.lyrics,
        onPressed: () => setState(() {
          final open = _trackPanelOpen && _tab == _BiliStageTab.lyrics;
          _tab = _BiliStageTab.lyrics;
          _trackPanelOpen = !open;
        }),
      ),
      const SizedBox(width: DsSpace.s6),
      _StageIconBtn(
        icon: DsIcons.waves,
        label: t.bilimusic.effectsTitle,
        size: size,
        active: eqEnabled,
        onPressed: () => unawaited(biliOpenEqQuickSheet(context, bottomClearance: _dockHeight + 4)),
      ),
    ];
  }

  List<Widget> _compactToolButtons(BiliSong song, {required bool isTv, bool compact = false}) {
    final t = context.t;
    final size = isTv ? 48.0 : 38.0;
    final fav = ref.watch(biliMusicLibraryProvider.select((lib) => lib.isFavorite(song)));
    return [
      _StageIconBtn(
        icon: DsIcons.heart,
        label: fav ? t.bilimusic.unlikeLocal : t.bilimusic.likeLocal,
        size: size,
        active: fav,
        onPressed: () => _toggleLocalFav(song),
      ),
      _StageIconBtn(
        icon: DsIcons.messageCircle,
        label: t.vod.comments,
        size: size,
        onPressed: () => unawaited(_openCommentsPanel(song)),
      ),
      _StageIconBtn(
        icon: DsIcons.captions,
        label: t.bilimusic.subtitleAndLyric,
        size: size,
        active: _trackPanelOpen && _tab == _BiliStageTab.lyrics,
        onPressed: () => setState(() {
          final open = _trackPanelOpen && _tab == _BiliStageTab.lyrics;
          _tab = _BiliStageTab.lyrics;
          _trackPanelOpen = !open;
        }),
      ),
    ];
  }

  void _toggleLocalFav(BiliSong song) {
    final added = ref.read(biliMusicLibraryProvider.notifier).toggleFavorite(song);
    showDsToast(
      context: context,
      title: added ? context.t.bilimusic.likeLocalAdded : context.t.bilimusic.likeLocalRemoved,
      status: added ? DsStatus.success : DsStatus.neutral,
    );
  }

  Widget _stagePanelBody(BuildContext context, BiliMusicPlayback playback, BiliSong song, {required bool isTv}) {
    final effectiveTab = _tab == _BiliStageTab.chapters && playback.chapters.isEmpty ? _BiliStageTab.lyrics : _tab;
    return switch (effectiveTab) {
      _BiliStageTab.lyrics => _lyricFloor(context, playback, isTv: isTv),
      _BiliStageTab.related => _relatedFloor(context),
      _BiliStageTab.chapters => _chaptersFloor(context, playback.chapters),
    };
  }

  Widget _lyricFloor(BuildContext context, BiliMusicPlayback playback, {required bool isTv}) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final lyricsSettings = ref.watch(musicLyricsSettingsProvider);
    final lyricFallback = ref.watch(biliMusicSettingsProvider.select((s) => s.lyricFallback));

    final sourceLabel = playback.lyricName.trim().isNotEmpty
        ? playback.lyricName
        : switch (playback.lyricSource) {
            BiliLyricSource.bilibili => t.bilimusic.lyricSourceBili,
            BiliLyricSource.lrclib => t.bilimusic.lyricSourceLrclib,
            BiliLyricSource.none => t.bilimusic.lyricPickTrack,
          };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: DsPressable(
                  onPressed: () => setState(() => _trackPanelOpen = !_trackPanelOpen),
                  semanticLabel: t.bilimusic.subtitleAndLyric,
                  builder: (context, states, _) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s4),
                    decoration: BoxDecoration(
                      color: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                          ? OnVideoColors.foreground.withValues(alpha: 0.14)
                          : OnVideoColors.foreground.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: DsSpace.s4,
                      children: [
                        const DsIcon(DsIcons.captions, size: 13, color: OnVideoColors.foreground),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 200),
                          child: Text(
                            sourceLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.caption.copyWith(color: OnVideoColors.foreground, fontWeight: FontWeight.w600),
                          ),
                        ),
                        DsIcon(_trackPanelOpen ? DsIcons.chevronUp : DsIcons.chevronDown, size: 12, color: OnVideoColors.inkMuted),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_trackPanelOpen)
          Padding(
            padding: const EdgeInsets.only(top: DsSpace.s6),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: math.min<double>(300, MediaQuery.sizeOf(context).height * 0.46)),
              child: SingleChildScrollView(
                child: _trackAndStylePanel(playback, lyricsSettings, t, colors),
              ),
            ),
          ),
        Expanded(child: _lyricBody(context, playback, lyricsSettings, lyricFallback, isTv: isTv)),
      ],
    );
  }

  Widget _trackAndStylePanel(
    BiliMusicPlayback playback,
    MusicLyricsSettings lyricsSettings,
    Translations t,
    DsColors colors,
  ) {
    final controller = ref.read(biliMusicPlaybackProvider.notifier);
    final lyricSettings = ref.read(musicLyricsSettingsProvider.notifier);
    final isTv = ref.watch(adaptiveDeviceProvider.select((d) => d.isTv));

    return Container(
      padding: const EdgeInsets.all(DsSpace.s12),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s8,
        children: [
          if (playback.subtitleTracks.isNotEmpty) ...[
            Text(t.bilimusic.lyricPickTrack, style: DsTheme.of(context).typography.caption.copyWith(color: colors.textMuted)),
            Wrap(
              spacing: DsSpace.s6,
              runSpacing: DsSpace.s6,
              children: [
                for (final track in playback.subtitleTracks)
                  DsChip(
                    label: Text(track.auto ? '${track.languageName} · AI' : track.languageName, maxLines: 1),
                    selected: playback.selectedSubtitleUrl == track.url &&
                        playback.lyricSource == BiliLyricSource.bilibili,
                    onChanged: (_) => unawaited(controller.selectSubtitleTrack(track)),
                  ),
              ],
            ),
          ],
          Wrap(
            spacing: DsSpace.s6,
            runSpacing: DsSpace.s6,
            children: [
              DsChip(
                label: Text(t.bilimusic.subtitleOffPure, maxLines: 1),
                selected: !playback.subtitleEnabled && playback.lyricSource == BiliLyricSource.lrclib,
                onChanged: (_) => unawaited(controller.setBilibiliSubtitlesEnabled(enabled: false)),
              ),
              DsChip(
                label: Text(t.bilimusic.subtitleOffNone, maxLines: 1),
                selected: playback.lyricSource == BiliLyricSource.none && !playback.lyricsLoading,
                onChanged: (_) => unawaited(controller.setBilibiliSubtitlesEnabled(enabled: false, matchLrclib: false)),
              ),
            ],
          ),
          Wrap(
            spacing: DsSpace.s8,
            runSpacing: DsSpace.s6,
            children: [
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: () => setState(() => _manualMatchOpen = !_manualMatchOpen),
                child: Text(t.bilimusic.lyricManualTitle),
              ),
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: () => unawaited(controller.reloadLyrics()),
                child: Text(t.common.retry),
              ),
            ],
          ),
          if (_manualMatchOpen) ...[
            LayoutBuilder(
              builder: (context, box) {
                Widget titleField() => tvField(
                  isTv: isTv,
                  controller: _manualTitle,
                  label: t.bilimusic.lyricTitleLabel,
                );
                Widget artistField() => tvField(
                  isTv: isTv,
                  controller: _manualArtist,
                  label: t.bilimusic.lyricArtistLabel,
                );
                if (box.maxWidth < 360) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: DsSpace.s6,
                    children: [
                      titleField(),
                      artistField(),
                    ],
                  );
                }
                return Row(
                  spacing: DsSpace.s8,
                  children: [
                    Expanded(child: titleField()),
                    Expanded(child: artistField()),
                  ],
                );
              },
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    t.music.lyricSearchHint,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: DsTheme.of(context).typography.caption.copyWith(color: colors.textMuted),
                  ),
                ),
                DsButton(
                  variant: DsButtonVariant.primary,
                  size: DsSize.sm,
                  loading: _manualMatching,
                  onPressed: _manualMatching ? null : () => unawaited(_runManualMatch()),
                  child: Text(t.music.lyricSearchAction),
                ),
              ],
            ),
          ],
          const DsDivider(),
          // Lyric offset (pure local controller offset)
          Row(
            children: [
              Expanded(
                child: Text(
                  t.music.lyricOffset,
                  maxLines: 1,
                  style: DsTheme.of(context).typography.caption.copyWith(color: colors.text),
                ),
              ),
              Text(
                t.bilimusic.lyricOffsetValue(ms: _lyricOffsetMs),
                style: DsTheme.of(context).typography.numeric(DsTheme.of(context).typography.caption.copyWith(color: colors.textMuted)),
              ),
              DsButton(
                variant: DsButtonVariant.ghost,
                size: DsSize.xs,
                onPressed: () {
                  setState(() => _lyricOffsetMs = 0);
                  _lyricController.timeOffset = Duration.zero;
                },
                child: Text(t.music.lyricOffsetReset),
              ),
            ],
          ),
          DsSlider(
            value: _lyricOffsetMs.toDouble(),
            min: -2000,
            max: 2000,
            semanticLabel: t.music.lyricOffset,
            semanticFormatter: (v) => t.bilimusic.lyricOffsetValue(ms: v.round()),
            onChanged: (v) {
              final ms = (v / 10).round() * 10;
              setState(() => _lyricOffsetMs = ms);
              _lyricController.timeOffset = Duration(milliseconds: ms);
            },
          ),
          // Font scale (shared lyrics settings, one quick panel)
          Row(
            children: [
              Expanded(
                child: Text(t.music.lyricFontScale, style: DsTheme.of(context).typography.caption.copyWith(color: colors.text)),
              ),
              Text('${lyricsSettings.lyricFontScale}%', style: DsTheme.of(context).typography.caption.copyWith(color: colors.textMuted)),
            ],
          ),
          DsSlider(
            value: lyricsSettings.lyricFontScale.toDouble().clamp(100.0, 200.0),
            min: 100,
            max: 200,
            divisions: 20,
            semanticLabel: t.music.lyricFontScale,
            semanticFormatter: (v) => '${v.round()}%',
            onChanged: (v) => unawaited(lyricSettings.setLyricFontScale(v.round())),
          ),
          Text(t.music.lyricAlignment, style: DsTheme.of(context).typography.caption.copyWith(color: colors.text)),
          DsSegmentedControl<MusicLyricAlignment>(
            value: lyricsSettings.lyricAlignment,
            onChanged: (alignment) => unawaited(lyricSettings.setLyricAlignment(alignment)),
            style: const DsSegmentedControlStyle(height: 34),
            segments: [
              DsSegment(value: MusicLyricAlignment.left, label: Text(t.music.desktopLyricAlignLeft, maxLines: 1)),
              DsSegment(value: MusicLyricAlignment.center, label: Text(t.music.desktopLyricAlignCenter, maxLines: 1)),
              DsSegment(value: MusicLyricAlignment.right, label: Text(t.music.desktopLyricAlignRight, maxLines: 1)),
            ],
          ),
        ],
      ),
    );
  }

  Widget tvField({required bool isTv, required TextEditingController controller, required String label}) {
    if (isTv) {
      return TvInputField(controller: controller, placeholder: label, semanticLabel: label);
    }
    return DsTextField(controller: controller, placeholder: label, semanticLabel: label, clearable: true);
  }

  Widget _lyricBody(
    BuildContext context,
    BiliMusicPlayback playback,
    MusicLyricsSettings lyricsSettings,
    bool lyricFallback, {
    required bool isTv,
  }) {
    final t = context.t;
    final lines = playback.lyrics;
    if (playback.lyricsLoading && lines.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s12,
          children: [
            const DsSpinner(),
            Text(t.bilimusic.lyricLoading, style: DsTheme.of(context).typography.body.copyWith(color: OnVideoColors.inkMuted)),
          ],
        ),
      );
    }
    if (lines.isEmpty) {
      final loggedIn = ref.watch(accountsProvider.select((a) => a.credentials[SiteIds.bilibili] != null));
      final needsLogin = playback.needsLoginForSubtitles || !loggedIn;
      final emptyTitle = playback.lyricSource == BiliLyricSource.none &&
              !playback.subtitleEnabled &&
              playback.lyricName.isEmpty
          ? t.bilimusic.subtitleOffNone
          : playback.needsLoginForSubtitles
          ? t.vod.subtitleNeedsLogin
          : playback.lyricName.isNotEmpty
          ? t.bilimusic.lyricsEmpty
          : lyricFallback
          ? t.bilimusic.lyricsNoMatch
          : t.bilimusic.lyricsNoSubtitle;

      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(DsSpace.s16),
          child: DsEmptyState(
            icon: const DsIcon(DsIcons.captions),
            title: Text(emptyTitle),
            actions: [
              if (needsLogin)
                DsButton(
                  variant: DsButtonVariant.primary,
                  size: DsSize.sm,
                  onPressed: () => unawaited(showBiliMusicLoginPrompt(context, reason: t.bilimusic.lyricLoginUnlock)),
                  child: Text(t.bilimusic.lyricLoginUnlock),
                ),
              if (playback.subtitleTracks.isNotEmpty)
                DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  onPressed: () => setState(() => _trackPanelOpen = true),
                  child: Text('${t.bilimusic.lyricPickTrack} (${playback.subtitleTracks.length})'),
                ),
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: () => setState(() {
                  _trackPanelOpen = true;
                  _manualMatchOpen = true;
                }),
                child: Text(t.bilimusic.lyricManualTitle),
              ),
              if (!lyricFallback)
                DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  onPressed: () {
                    ref.read(biliMusicSettingsProvider.notifier).setLyricFallback(value: true);
                    unawaited(ref.read(biliMusicPlaybackProvider.notifier).reloadLyrics(forceLrclib: true));
                  },
                  child: Text(t.bilimusic.settingsLyricFallback),
                ),
              DsButton(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                onPressed: () => unawaited(ref.read(biliMusicPlaybackProvider.notifier).reloadLyrics()),
                child: Text(t.common.retry),
              ),
            ],
          ),
        ),
      );
    }

    // Respect the user's lyricAlignment — never override wide?left:center.
    final preset = buildPureLyricPreset(
      context: context,
      settings: lyricsSettings,
      onDarkStage: true,
      disableBlur: isTv,
      selectionForegroundBuilder: (context, details) =>
          buildPureLyricSelectionOverlay(context, details, playLabel: t.music.lyricScrubPlay, onDarkStage: true),
    );
    return RepaintBoundary(
      child: fl.LyricView(
        controller: _lyricController,
        preset: preset,
        onLineTap: (details) {
          final target = details.seekPosition.isNegative ? Duration.zero : details.seekPosition;
          unawaited(ref.read(biliMusicPlaybackProvider.notifier).seek(target));
          _lyricController.setPosition(target);
          unawaited(_lyricController.resumeFollow());
        },
      ),
    );
  }

  Widget _relatedFloor(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);

    if (_relatedLoading && _related.isEmpty) {
      return const Center(child: DsSpinner());
    }
    if (_relatedError != null && _related.isEmpty) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.radio),
          title: Text(t.bilimusic.relatedFailed),
          description: Text(_relatedError!),
          actions: [
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              onPressed: _relatedBvid.isEmpty ? null : () => unawaited(_ensureRelated(_relatedBvid, force: true)),
              child: Text(t.common.retry),
            ),
          ],
        ),
      );
    }
    if (_related.isEmpty) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.radio),
          title: Text(t.bilimusic.noRelated),
          actions: [
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              onPressed: _relatedBvid.isEmpty ? null : () => unawaited(_ensureRelated(_relatedBvid, force: true)),
              child: Text(t.common.retry),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      key: PageStorageKey('bili-stage-related-$_relatedBvid'),
      padding: const EdgeInsets.symmetric(vertical: DsSpace.s4),
      itemCount: _related.length,
      itemBuilder: (context, index) {
        final video = _related[index];
        final song = biliQuickSongOf(video);
        final isFav = ref.watch(biliMusicLibraryProvider.select((lib) => lib.isFavorite(song)));
        final menu = buildBiliSongMenuActions(
          context,
          ref,
          song: song,
          favorite: isFav,
          includePlayNow: true,
          onPlayNow: () => unawaited(_playRelatedMerged(video)),
          includeOpenStage: false,
        );
        final coverUrl = (video.coverUrl ?? '').trim();
        final relDur = video.duration;
        const coverFallback = ColoredBox(
          color: OnVideoColors.solidBar,
          child: Center(child: DsIcon(DsIcons.music, size: 14, color: OnVideoColors.inkMuted)),
        );
        return Padding(
          padding: const EdgeInsets.only(bottom: DsSpace.s4),
          child: DsTooltip(
            message: t.bilimusic.playMergeQueueHint,
            excludeFromSemantics: true,
            child: DsPressable(
              onPressed: () => unawaited(_playRelatedMerged(video)),
              builder: (context, states, _) {
                final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s6),
                  decoration: BoxDecoration(
                    color: lit
                        ? OnVideoColors.foreground.withValues(alpha: 0.1)
                        : OnVideoColors.foreground.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    spacing: DsSpace.s8,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: SizedBox(
                          width: 72,
                          height: 40,
                          child: coverUrl.isEmpty
                              ? coverFallback
                              : DsImage(
                                  image: cachedImage(coverUrl, policy: ImageCachePolicies.videoCover),
                                  width: 72,
                                  height: 40,
                                  semanticLabel: video.title,
                                  fallback: coverFallback,
                                ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          spacing: 2,
                          children: [
                            Text(
                              video.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.body.copyWith(color: colors.text),
                            ),
                            Text(
                              [
                                if ((video.uploader ?? '').isNotEmpty) video.uploader!,
                                if (relDur != null && relDur > Duration.zero) biliFormatClock(relDur.inMilliseconds),
                              ].join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.caption.copyWith(color: OnVideoColors.inkMuted),
                            ),
                          ],
                        ),
                      ),
                      biliOverflowButton(context, actions: menu, semanticLabel: t.common.more),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _chaptersFloor(BuildContext context, List<VodChapter> chapters) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final controller = ref.read(biliMusicPlaybackProvider.notifier);
    if (chapters.isEmpty) {
      return Center(
        child: DsEmptyState(icon: const DsIcon(DsIcons.clock), title: Text(context.t.bilimusic.chapters)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: DsSpace.s4),
      itemCount: chapters.length,
      itemBuilder: (context, index) {
        final chapter = chapters[index];
        final cover = (chapter.coverUrl ?? '').trim();
        const fallback = ColoredBox(color: OnVideoColors.solidBar, child: Center(child: DsIcon(DsIcons.clock, size: 16, color: OnVideoColors.inkMuted)));
        return DsPressable(
          onPressed: () => unawaited(controller.seek(chapter.at)),
          semanticLabel: '${biliFormatClock(chapter.at.inMilliseconds)} ${chapter.title}',
          builder: (context, states, _) => Container(
            margin: const EdgeInsets.only(bottom: DsSpace.s4),
            padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s6),
            decoration: BoxDecoration(
              color: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                  ? OnVideoColors.foreground.withValues(alpha: 0.1)
                  : OnVideoColors.foreground.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              spacing: DsSpace.s8,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                    width: 72,
                    height: 40,
                    child: cover.isEmpty
                        ? fallback
                        : DsImage(image: cachedImage(cover, policy: ImageCachePolicies.videoCover), width: 72, height: 40, fallback: fallback),
                  ),
                ),
                Expanded(
                  child: Text(chapter.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.typography.body.copyWith(color: colors.text)),
                ),
                Text(
                  biliFormatClock(chapter.at.inMilliseconds),
                  style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.accentText)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDock(
    BuildContext context,
    BiliMusicPlayback playback, {
    required BiliSong? song,
    required bool singleLine,
    required bool isTv,
    required DsColors colors,
  }) {
    final t = context.t;
    final controller = ref.read(biliMusicPlaybackProvider.notifier);
    final total = playback.duration;
    final clock = playback.position.inMilliseconds;
    final totalMs = total.inMilliseconds;
    final progress = totalMs > 0 ? (clock / totalMs).clamp(0.0, 1.0) : 0.0;
    final shownProgress = _drag ?? progress;
    final buttonSize = isTv ? 48.0 : 40.0;

    Widget progressSlider() => LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        return Stack(
          children: [
            DsSlider(
              value: shownProgress.clamp(0.0, 1.0),
              semanticLabel: t.player.progress,
              semanticFormatter: (v) => biliFormatClock((totalMs * v).round()),
              style: _kStageWhiteSlider,
              onChanged: totalMs == 0 ? null : (v) => setState(() => _drag = v),
              onChangeEnd: totalMs == 0
                  ? null
                  : (v) {
                      setState(() => _drag = null);
                      unawaited(controller.seek(Duration(milliseconds: (totalMs * v).round())));
                    },
            ),
            if (playback.chapters.isNotEmpty && totalMs > 0)
              Positioned.fill(
                child: IgnorePointer(
                  child: Stack(
                    children: [
                      for (final chapter in playback.chapters)
                        if (chapter.at.inMilliseconds > 0 && chapter.at.inMilliseconds < totalMs)
                          Positioned(
                            left: (w * chapter.at.inMilliseconds / totalMs) - 1,
                            top: 12,
                            width: 2,
                            height: 4,
                            child: ColoredBox(color: OnVideoColors.foreground.withValues(alpha: 0.7)),
                          ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );

    Widget timeText(String text) => Text(
      text,
      maxLines: 1,
      style: DsTheme.of(context).typography.numeric(DsTheme.of(context).typography.caption.copyWith(color: OnVideoColors.inkMuted)),
    );

    Widget playDisc({double size = 48}) => SizedBox(
      width: size + 4,
      height: size + 4,
      child: Center(
        child: DsPressable(
          onPressed: playback.loading || song == null ? null : () => unawaited(controller.toggle()),
          semanticLabel: playback.playing ? t.player.pause : t.player.play,
          builder: (context, states, _) {
            final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
            final motion = DsTheme.motionOf(context);
            return DsFocusRing(
              focused: states.contains(WidgetState.focused),
              borderRadius: BorderRadius.circular(999),
              child: AnimatedScale(
                scale: states.contains(WidgetState.pressed) ? 0.94 : lit ? 1.06 : 1,
                duration: motion.moveDuration,
                curve: motion.moveCurve,
                child: Container(
                  width: size,
                  height: size,
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: OnVideoColors.foreground),
                  child: Center(
                    child: playback.loading
                        ? const DsSpinner()
                        : DsIcon(
                            playback.playing ? DsIcons.pause : DsIcons.play,
                            size: size * 0.42,
                            color: OnVideoColors.ground,
                          ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );

    void cycleMode() => controller.cycleMode();

    Widget queueBtn() => _StageIconBtn(
      icon: DsIcons.listMusic,
      label: '${t.bilimusic.queue} (${playback.queue.length})',
      size: isTv ? 48 : 42,
      onPressed: () => unawaited(biliOpenQueuePanel(context, bottomClearance: _dockHeight + 4)),
    );

    List<Widget> transportRow5() => [
      _StageIconBtn(
        icon: biliPlayModeIcon(playback.mode),
        label: biliPlayModeLabel(t, playback.mode),
        size: buttonSize,
        onPressed: cycleMode,
      ),
      _StageIconBtn(
        icon: DsIcons.skipBack,
        label: t.bilimusic.previous,
        size: buttonSize,
        onPressed: playback.canStepPrevious ? () => unawaited(controller.previous()) : null,
      ),
      playDisc(size: isTv ? 52 : 48),
      _StageIconBtn(
        icon: DsIcons.skipForward,
        label: t.bilimusic.next,
        size: buttonSize,
        onPressed: playback.canStepNext ? () => unawaited(controller.next()) : null,
      ),
      queueBtn(),
    ];

    return Container(
      color: OnVideoColors.solidBar.withValues(alpha: 0.88),
      padding: EdgeInsets.fromLTRB(
        isTv ? DsSpace.s24 : DsSpace.s16,
        DsSpace.s8,
        isTv ? DsSpace.s24 : DsSpace.s16,
        DsSpace.s8 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final dockW = box.maxWidth;
          final banner = <Widget>[
            if (playback.error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: DsSpace.s4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${t.bilimusic.errorTitle} · ${playback.error}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: DsTheme.of(context).typography.caption.copyWith(color: colors.danger.text),
                      ),
                    ),
                    if (song != null) ...[
                      const SizedBox(width: DsSpace.s8),
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        onPressed: () => unawaited(controller.play(song, queue: playback.queue, index: playback.index, forceReload: true, resumeAt: playback.position)),
                        child: Text(t.common.retry),
                      ),
                    ],
                  ],
                ),
              ),
            if (playback.loading)
              Padding(
                padding: const EdgeInsets.only(bottom: DsSpace.s4),
                child: Row(
                  children: [
                    const SizedBox(width: 14, height: 14, child: DsSpinner()),
                    const SizedBox(width: DsSpace.s8),
                    Text(t.bilimusic.opening, style: DsTheme.of(context).typography.caption.copyWith(color: OnVideoColors.inkMuted)),
                  ],
                ),
              ),
          ];

          if (singleLine) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...banner,
                SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      timeText(biliFormatClock(clock)),
                      Expanded(child: progressSlider()),
                      timeText(biliFormatClock(totalMs)),
                      const SizedBox(width: DsSpace.s8),
                      _StageIconBtn(
                        icon: DsIcons.skipBack,
                        label: t.bilimusic.previous,
                        size: 40,
                        onPressed: playback.canStepPrevious ? () => unawaited(controller.previous()) : null,
                      ),
                      playDisc(size: 40),
                      _StageIconBtn(
                        icon: DsIcons.skipForward,
                        label: t.bilimusic.next,
                        size: 40,
                        onPressed: playback.canStepNext ? () => unawaited(controller.next()) : null,
                      ),
                      queueBtn(),
                    ],
                  ),
                ),
              ],
            );
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s4,
            children: [
              ...banner,
              Row(
                spacing: DsSpace.s8,
                children: [
                  timeText(biliFormatClock(_drag == null ? clock : (totalMs * _drag!).round())),
                  Expanded(child: progressSlider()),
                  timeText(biliFormatClock(totalMs)),
                  _StageIconBtn(
                    icon: playback.muted || playback.volume <= 0.001 ? DsIcons.volumeX : DsIcons.volume2,
                    label: playback.muted ? t.player.unmute : t.player.mute,
                    size: 36,
                    onPressed: () => unawaited(controller.setMuted(muted: !playback.muted)),
                  ),
                ],
              ),
              if (dockW >= 760)
                Row(
                  children: [
                    // Left natural group: volume mute + slider (88).
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 96,
                          child: DsSlider(
                            value: playback.muted ? 0 : playback.volume,
                            semanticLabel: t.player.volume,
                            semanticFormatter: (v) => '${(v * 100).round()}%',
                            style: _kStageWhiteSlider,
                            onChanged: (v) => unawaited(biliStageSetVolume(ref, v)),
                          ),
                        ),
                      ],
                    ),
                    Expanded(
                      child: Center(
                        child: Row(mainAxisSize: MainAxisSize.min, spacing: DsSpace.s6, children: transportRow5()),
                      ),
                    ),
                    // Right natural group: speed pill, seek on wide, sleep, EQ, More.
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: DsSpace.s4,
                      children: [
                        if (dockW >= 900 || isTv) ...[
                          _StageIconBtn(
                            icon: DsIcons.rewind,
                            label: t.bilimusic.rewindSeconds(seconds: 15),
                            size: 36,
                            onPressed: () => unawaited(controller.seek(Duration(seconds: math.max(0, playback.position.inSeconds - 15)))),
                          ),
                          _StageIconBtn(
                            icon: DsIcons.fastForward,
                            label: t.bilimusic.forwardSeconds(seconds: 15),
                            size: 36,
                            onPressed: () => unawaited(controller.seek(playback.position + const Duration(seconds: 15))),
                          ),
                        ],
                        if (dockW >= 840)
                          _StageRateButton(
                            rate: playback.rate,
                            onSelected: (r) => unawaited(controller.setRate(r)),
                          ),
                        _StageIconBtn(
                          icon: DsIcons.timer,
                          label: t.bilimusic.sleepTimer,
                          size: 36,
                          active: playback.sleepRemaining != null || playback.pauseAfterCurrent,
                          onPressed: () => unawaited(biliOpenSleepMenu(context, ref, bottomClearance: _dockHeight + 4)),
                        ),
                        _StageIconBtn(
                          icon: DsIcons.waves,
                          label: t.bilimusic.effectsTitle,
                          size: 36,
                          onPressed: () => unawaited(biliOpenEqQuickSheet(context, bottomClearance: _dockHeight + 4)),
                        ),
                        _StageIconBtn(
                          icon: DsIcons.ellipsisVertical,
                          label: t.common.more,
                          size: 36,
                          onPressed: () => unawaited(_showPlayerMorePanel(playback, song, showFullscreenItem: false, fullscreen: false)),
                        ),
                      ],
                    ),
                  ],
                )
              else
                // Narrow / phone: strict 5 equal columns, fixed-size buttons, no FittedBox.
                Row(
                  children: [
                    for (final child in transportRow5())
                      Expanded(child: Center(child: child)),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showPlayerMorePanel(BiliMusicPlayback playback, BiliSong? song, {required bool showFullscreenItem, required bool fullscreen}) async {
    final t = context.t;
    await showAppPanel<void>(
      context: context,
      builder: (panelContext) => AppPanel(
        title: Text(t.bilimusic.title),
        bottomClearance: _dockHeight + 4,
        minChildHeight: 0,
        child: _PlayerMoreBody(
          showFullscreenItem: showFullscreenItem,
          fullscreen: fullscreen,
          onClosePanel: () {
            if (panelContext.mounted) Navigator.of(panelContext).pop();
          },
          onToggleFullscreen: () => unawaited(_toggleFullscreen()),
          onOpenUploader: song == null
              ? null
              : () => unawaited(_openUploaderOf(song)),
          onOpenEq: () => unawaited(biliOpenEqQuickSheet(context, bottomClearance: _dockHeight + 4)),
          onOpenSleep: () => unawaited(biliOpenSleepMenu(context, ref, bottomClearance: _dockHeight + 4)),
        ),
      ),
    );
  }
}

Future<void> biliStageSetVolume(WidgetRef ref, double v) async {
  final controller = ref.read(biliMusicPlaybackProvider.notifier);
  await controller.setVolume(v);
  final muted = ref.read(biliMusicPlaybackProvider).muted;
  if (muted && v > 0) await controller.setMuted(muted: false);
}

/// Full-proportion 16:9 cover stage card: blurred cover ambience behind a
/// `BoxFit.contain` image so text printed on the sides is never cut off.
final class _StageCover extends StatelessWidget {
  const _StageCover({
    required this.song,
    required this.playing,
    required this.maxWidth,
    required this.onToggle,
  });

  final BiliSong song;
  final bool playing;
  final double maxWidth;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final w = maxWidth.isFinite && maxWidth > 40 ? maxWidth : 180.0;
    final coverUrl = song.cover.trim();
    final image = coverUrl.isEmpty ? null : cachedImage(coverUrl, policy: ImageCachePolicies.videoCover);

    return SizedBox(
      width: w,
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: DsPressable(
          onPressed: onToggle,
          semanticLabel: playing ? context.t.player.pause : context.t.player.play,
          builder: (context, states, _) => DsFocusRing(
            focused: states.contains(WidgetState.focused),
            borderRadius: BorderRadius.circular(14),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: OnVideoColors.ground),
                  if (image != null)
                    Positioned.fill(
                      child: Opacity(
                        opacity: 0.35,
                        child: ImageFiltered(
                          imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                          child: Image(image: image, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox.shrink()),
                        ),
                      ),
                    ),
                  if (image != null)
                    Padding(
                      padding: const EdgeInsets.all(DsSpace.s4),
                      child: LayoutBuilder(
                        builder: (context, box) => DsImage(
                          image: image,
                          width: box.maxWidth,
                          height: box.maxHeight,
                          fit: BoxFit.contain,
                          semanticLabel: song.title,
                          fallback: const Center(child: DsIcon(DsIcons.music, size: 32, color: OnVideoColors.inkMuted)),
                        ),
                      ),
                    )
                  else
                    const Center(child: DsIcon(DsIcons.music, size: 36, color: OnVideoColors.inkMuted)),
                  if (states.contains(WidgetState.hovered) || states.contains(WidgetState.focused))
                    Center(
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: OnVideoColors.solidBar.withValues(alpha: 0.75),
                        ),
                        child: Center(
                          child: DsIcon(playing ? DsIcons.pause : DsIcons.play, size: 20, color: OnVideoColors.foreground),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _StageIconBtn extends StatelessWidget {
  const _StageIconBtn({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.size = 40,
    this.active = false,
  });

  final DsIconData icon;
  final String label;
  final VoidCallback? onPressed;
  final double size;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: DsTooltip(
        message: label,
        excludeFromSemantics: true,
        child: DsPressable(
          onPressed: onPressed,
          semanticLabel: label,
          selected: active,
          builder: (context, states, _) {
            final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
            return DsFocusRing(
              focused: states.contains(WidgetState.focused),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                decoration: BoxDecoration(
                  color: active
                      ? OnVideoColors.foreground.withValues(alpha: 0.2)
                      : lit
                      ? OnVideoColors.foreground.withValues(alpha: 0.12)
                      : null,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: DsIcon(
                    icon,
                    size: size >= 48 ? 20 : 17,
                    color: onPressed == null ? OnVideoColors.inkSubtle : OnVideoColors.foreground,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

final class _StageRateButton extends StatelessWidget {
  const _StageRateButton({required this.rate, required this.onSelected});

  final double rate;
  final ValueChanged<double> onSelected;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return DsMenuAnchor(
      semanticLabel: t.bilimusic.rateLabel,
      items: [
        for (final r in kMusicRates)
          DsMenuItem(
            checked: (rate - r).abs() < 0.01,
            label: Text(playerRateLabel(r)),
            onPressed: () => onSelected(r),
          ),
      ],
      builder: (context, menu, _) => DsPressable(
        onPressed: menu.toggle,
        semanticLabel: t.bilimusic.rateLabel,
        builder: (context, states, _) => Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8),
          decoration: BoxDecoration(
            color: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                ? OnVideoColors.foreground.withValues(alpha: 0.12)
                : null,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s4,
            children: [
              Text(
                playerRateLabel(rate),
                maxLines: 1,
                style: DsTheme.of(context).typography.numeric(
                  DsTheme.of(context).typography.caption.copyWith(color: OnVideoColors.foreground, fontWeight: FontWeight.w600),
                ),
              ),
              const DsIcon(DsIcons.chevronDown, size: 12, color: OnVideoColors.inkMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Player More panel: volume slider & mute, real `DsSelect` rows for quality /
/// rate and direct rows for sleep, EQ, download, add-to-playlist, detail pages
/// and folded fullscreen. Route jumps use `pushFromOverlay` (never push
/// underneath the panel), and post-pop callbacks belong to the host State —
/// never to this panel's disposed `ref`.
final class _PlayerMoreBody extends ConsumerWidget {
  const _PlayerMoreBody({
    required this.showFullscreenItem,
    required this.fullscreen,
    required this.onClosePanel,
    required this.onToggleFullscreen,
    required this.onOpenUploader,
    required this.onOpenEq,
    required this.onOpenSleep,
  });

  final bool showFullscreenItem;
  final bool fullscreen;
  final VoidCallback onClosePanel;
  final VoidCallback onToggleFullscreen;
  final VoidCallback? onOpenUploader;
  final VoidCallback onOpenEq;
  final VoidCallback onOpenSleep;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final playback = ref.watch(biliMusicPlaybackProvider);
    final song = playback.song;
    final controller = ref.read(biliMusicPlaybackProvider.notifier);
    final tiers = biliQualityMenuTiers(playback);

    void closeThenRun(VoidCallback action) {
      onClosePanel();
      unawaited(Future<void>.microtask(action));
    }

    final upVerb = onOpenUploader;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s12,
      children: [
        Row(
          spacing: DsSpace.s8,
          children: [
            DsButton.icon(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              semanticLabel: playback.muted ? t.player.unmute : t.player.mute,
              onPressed: () => unawaited(controller.setMuted(muted: !playback.muted)),
              icon: DsIcon(playback.muted ? DsIcons.volumeX : DsIcons.volume2, size: 16),
            ),
            Expanded(
              child: DsSlider(
                value: playback.muted ? 0 : playback.volume,
                semanticLabel: t.player.volume,
                semanticFormatter: (v) => '${(v * 100).round()}%',
                onChanged: (v) => unawaited(biliStageSetVolume(ref, v)),
              ),
            ),
          ],
        ),
        DsListSection(
          children: [
            DsListRow(
              leading: const DsIcon(DsIcons.audioLines),
              title: Text(t.bilimusic.qualityLabel),
              trailing: SizedBox(
                width: 136,
                child: DsSelect<BiliAudioQuality>(
                  value: tiers.contains(playback.quality) ? playback.quality : tiers.first,
                  options: [for (final tier in tiers) DsSelectOption(value: tier, label: biliQualityLabel(t, tier))],
                  onChanged: (q) {
                    if (q != null) unawaited(controller.setQuality(q));
                  },
                ),
              ),
            ),
            DsListRow(
              leading: const DsIcon(DsIcons.gauge),
              title: Text(t.bilimusic.rateLabel),
              trailing: SizedBox(
                width: 112,
                child: DsSelect<double>(
                  value: kMusicRates.contains(playback.rate) ? playback.rate : 1,
                  options: [for (final r in kMusicRates) DsSelectOption(value: r, label: playerRateLabel(r))],
                  onChanged: (r) {
                    if (r != null) unawaited(controller.setRate(r));
                  },
                ),
              ),
            ),
            DsListRow(
              leading: const DsIcon(DsIcons.timer),
              title: Text(t.bilimusic.sleepTimer),
              onPressed: () => closeThenRun(onOpenSleep),
            ),
            DsListRow(
              leading: const DsIcon(DsIcons.waves),
              title: Text(t.bilimusic.effectsTitle),
              onPressed: () => closeThenRun(onOpenEq),
            ),
          ],
        ),
        DsListSection(
          children: [
            if (song != null) ...[
              DsListRow(
                leading: const DsIcon(DsIcons.download),
                title: Text(t.bilimusic.download),
                onPressed: () => unawaited(biliDownloadSongsWithToast(context, ref, [song])),
              ),
              DsListRow(
                leading: const DsIcon(DsIcons.listPlus),
                title: Text(t.bilimusic.addToPlaylist),
                onPressed: () => unawaited(biliShowAddToPlaylistDialog(context, ref, [song])),
              ),
              DsListRow(
                leading: const DsIcon(DsIcons.fileText),
                title: Text(t.bilimusic.workDetail),
                onPressed: () => pushFromOverlay(
                  context,
                  RouteNames.biliMusicVideoFor(song.bvid, page: song.partIndex),
                ),
              ),
              DsListRow(
                leading: const DsIcon(DsIcons.tv),
                title: Text(t.bilimusic.openFullVideoPage),
                onPressed: () => pushFromOverlay(context, RouteNames.vodVideoFor(song.bvid, part: song.partIndex)),
              ),
            ],
            if (upVerb != null)
              DsListRow(
                leading: const DsIcon(DsIcons.user),
                title: Text(t.bilimusic.uploaderHome),
                onPressed: () => closeThenRun(upVerb),
              ),
            if (showFullscreenItem)
              DsListRow(
                leading: DsIcon(fullscreen ? DsIcons.minimize : DsIcons.maximize),
                title: Text(fullscreen ? t.player.fullscreenOff : t.player.fullscreen),
                onPressed: onToggleFullscreen,
              ),
          ],
        ),
      ],
    );
  }
}
