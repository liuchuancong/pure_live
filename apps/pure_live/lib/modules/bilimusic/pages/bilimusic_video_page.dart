import 'dart:async' show Future, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_vod/live_vod.dart' show VodChapter, VodComment, VodDetail, VodPart, VodVideo;
import 'package:pure_live/app/navigation/shell_navigation.dart' show openModuleLanding, popPageOrOpenModule;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/app/windows/chrome/window_chrome.dart' show WindowChromeState;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/module_route_chrome.dart' show ModuleRouteChrome;
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/bilimusic/downloads/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_detail_cache.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_models.dart';
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/views/bili_comments_panel.dart';
import 'package:pure_live/modules/bilimusic/views/bili_row_menu.dart';
import 'package:pure_live/modules/bilimusic/views/bili_song_menu_actions.dart';
import 'package:pure_live/modules/bilimusic/views/bili_summary_card.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_actions.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_now_playing_bar.dart' show BiliMusicNowPlayingBar;
import 'package:pure_live/modules/bilimusic/views/bilimusic_song_row.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_video_actions.dart' show biliLocalFavoriteToggler;
import 'package:pure_live/modules/vod/social/vod_archive_actions.dart' show vodArchiveActionsProvider;
import 'package:pure_live/modules/vod/social/vod_social.dart'
    show vodCommentsProvider, vodWatchLaterProvider, vodWriteReadyProvider;
import 'package:pure_live/modules/vod/widgets/vod_archive_panels.dart'
    show confirmVodTriple, showVodCoinPanel, showVodFavPicker;
import 'package:pure_live/modules/vod/widgets/vod_follow_button.dart' show VodFollowButton;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart' show vodDurationText;
import 'package:pure_live/shared/enums/app_module.dart' show AppModule;
import 'package:pure_live/shared/network/failure_text.dart' show vodActionFailureText, vodFailureText;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';
import 'package:pure_live/shared/share/app_share.dart' show shareVideoLink;
import 'package:pure_live/shared/shared.dart' show NavigationItem, cachedImage;
import 'package:pure_live/shared/utils/audience_format.dart' show AudienceFormat;
import 'package:pure_live/shared/utils/avatar_initials.dart' show avatarInitials;

/// `/bilimusic/video/:bvid?p=` — B站音乐作品详情页。
///
/// 非自动播放作品文档 + 顶部 16:9 内嵌音频预览（点播放才起播，原地听不跳页）：
/// - 宽（`PageLayoutScope.contentWidthOf >= 840`）：左右两栏，左文档流 + 右 `选集(N)/评论(N)`；
/// - 窄（`<840`）：单一纵向文档流，`选集 / 评论 / 简介与章节`（选集在评论前），无内嵌定高滚动盒；
/// - UP 卡（真实头像首字兜底、进 UP 空间、真实关注/登录门禁）、B站互动行、本机喜欢/歌单；
/// - 分 P 真实 `cid` 队列、`播放本集`（并入当前队列）与 `全部连播`（替换队列）明确区分；
/// - 底部挂 `BiliMusicNowPlayingBar`（`publishTray: false` 避免重复托盘绑定）。
final class BiliMusicVideoPage extends ConsumerStatefulWidget {
  const BiliMusicVideoPage({required this.bvid, this.initialPage, super.key});

  final String bvid;
  final int? initialPage;

  @override
  ConsumerState<BiliMusicVideoPage> createState() => _BiliMusicVideoPageState();
}

enum _WorkTab { parts, comments, intro }

final class _BiliMusicVideoPageState extends ConsumerState<BiliMusicVideoPage> {
  late int _selectedPage = widget.initialPage != null && widget.initialPage! > 0 ? widget.initialPage! : 1;
  _WorkTab _tab = _WorkTab.parts;
  bool _descExpanded = false;
  final BiliCommentDraft _draft = BiliCommentDraft();

  @override
  void didUpdateWidget(covariant BiliMusicVideoPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bvid != widget.bvid || oldWidget.initialPage != widget.initialPage) {
      _selectedPage = widget.initialPage != null && widget.initialPage! > 0 ? widget.initialPage! : 1;
    }
  }

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (_draft.focus.hasFocus) {
      _draft.focus.unfocus();
      return;
    }
    popPageOrOpenModule(context, ref, fallbackModule: AppModule.biliMusic, fallbackItem: NavigationItem.biliMusicHome);
  }

  void _refresh() {
    invalidateBiliDetailCache(widget.bvid);
    ref.invalidate(biliMusicDetailProvider(widget.bvid));
  }

  /// `播放本集`：把该分 P 并入当前队列（已在队列则定位到它），从当前进度或头播，
  /// 不清空用户队列、不强制跳播放器页。
  Future<void> _playThisPart(VodDetail detail, List<BiliSong> allSongs, int index) async {
    if (allSongs.isEmpty || index < 0 || index >= allSongs.length) return;
    final target = allSongs[index];
    final playback = ref.read(biliMusicPlaybackProvider);
    final controller = ref.read(biliMusicPlaybackProvider.notifier);
    final queue = [...playback.queue];
    var at = queue.indexWhere((entry) => biliSongMatches(entry, target));
    if (at < 0) {
      final insertAt = queue.isEmpty ? 0 : (playback.index + 1).clamp(0, queue.length);
      queue.insert(insertAt, target);
      at = insertAt;
    }
    await controller.play(target, queue: queue, index: at, forceReload: true);
  }

  /// `全部连播`：明确替换整个队列为本作品全部分 P，从所选分 P 连播。
  Future<void> _playAllParts(List<BiliSong> allSongs, int fromIndex) async {
    if (allSongs.isEmpty) return;
    await ref
        .read(biliMusicPlaybackProvider.notifier)
        .play(
          allSongs[fromIndex.clamp(0, allSongs.length - 1)],
          queue: allSongs,
          index: fromIndex.clamp(0, allSongs.length - 1),
          forceReload: true,
        );
  }

  Future<void> _enqueueAllParts(List<BiliSong> allSongs) async {
    if (allSongs.isEmpty) return;
    final added = await ref.read(biliMusicPlaybackProvider.notifier).enqueue(allSongs);
    if (!mounted) return;
    final t = context.t;
    showDsToast(
      context: context,
      title: added > 0 ? t.bilimusic.queuedTail : t.bilimusic.alreadyInList,
      status: added > 0 ? DsStatus.success : DsStatus.neutral,
    );
  }

  /// Chapter / summary point seek: seeks in place when this part is already
  /// on the B站 engine, else starts playing this part from [at].
  Future<void> _seekTo(VodDetail detail, List<BiliSong> allSongs, int partIndex, Duration at) async {
    final playback = ref.read(biliMusicPlaybackProvider);
    final target = allSongs[partIndex.clamp(0, allSongs.length - 1)];
    if (playback.song != null &&
        playback.song!.bvid == target.bvid &&
        (playback.song!.cid == target.cid || target.cid <= 0)) {
      await ref.read(biliMusicPlaybackProvider.notifier).seek(at);
      return;
    }
    final queue = [...playback.queue];
    var atIdx = queue.indexWhere((entry) => biliSongMatches(entry, target));
    if (atIdx < 0) {
      atIdx = queue.isEmpty ? 0 : (playback.index + 1).clamp(0, queue.length);
      queue.insert(atIdx, target);
    }
    await ref
        .read(biliMusicPlaybackProvider.notifier)
        .play(target, queue: queue, index: atIdx, forceReload: true, resumeAt: at);
  }

  void _searchTag(String tag) {
    ref.read(biliMusicSearchHandoffProvider.notifier).hand(tag);
    openModuleLanding(context, ref, module: AppModule.biliMusic, item: NavigationItem.biliMusicHome);
  }

  Future<void> _openUploader(int mid) async {
    if (mid <= 0) return;
    await context.push('/vod/u/$mid');
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final detailAsync = ref.watch(biliMusicDetailProvider(widget.bvid));
    final title = detailAsync.value?.title ?? t.bilimusic.workDetail;

    final chromeActions = <Widget>[
      if (WindowChromeState.drawsStrip && MediaQuery.sizeOf(context).width < 520)
        // Very narrow self-drawn window: fold refresh into More to leave the title room.
        const SizedBox.shrink()
      else
        DsButton.icon(
          variant: DsButtonVariant.ghost,
          size: DsSize.sm,
          semanticLabel: t.common.refresh,
          icon: const DsIcon(DsIcons.refresh, size: 16),
          onPressed: _refresh,
        ),
      _buildMoreButton(detailAsync.value, t),
    ];

    return ModuleRouteChrome(
      module: AppModule.biliMusic,
      navItem: NavigationItem.biliMusicHome,
      title: title,
      onBack: _handleBack,
      actions: chromeActions,
      child: PopScope(
        canPop: context.canPop(),
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _handleBack();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: detailAsync.when(
                loading: () => const Center(child: DsSpinner()),
                error: (error, _) => Center(
                  child: DsEmptyState(
                    icon: const DsIcon(DsIcons.music),
                    title: Text(t.bilimusic.loadFailed),
                    description: Text(vodFailureText(error)),
                    actions: [
                      DsButton(variant: DsButtonVariant.secondary, onPressed: _refresh, child: Text(t.common.retry)),
                    ],
                  ),
                ),
                data: _buildDocument,
              ),
            ),
            const BiliMusicNowPlayingBar(publishTray: false),
          ],
        ),
      ),
    );
  }

  Widget _buildMoreButton(VodDetail? detail, Translations t) {
    final actions = <BiliRowMenuAction>[
      if (detail != null) ...[
        BiliRowMenuAction(
          id: 'copyLink',
          icon: DsIcons.link,
          label: t.bilimusic.copyLink,
          onPressed: () => unawaited(_copyShareLink(detail)),
        ),
        BiliRowMenuAction(
          id: 'fullVideo',
          icon: DsIcons.tv,
          label: t.bilimusic.openFullVideoPage,
          onPressed: () => unawaited(context.push(RouteNames.vodVideoFor(detail.bvid, part: _selectedPage))),
        ),
        BiliRowMenuAction(
          id: 'openStage',
          icon: DsIcons.music,
          label: t.bilimusic.openStagePlayer,
          onPressed: () => unawaited(context.push(RouteNames.biliMusicPlayer)),
        ),
        BiliRowMenuAction(
          id: 'downloadAll',
          icon: DsIcons.download,
          label: t.bilimusic.downloadAll,
          onPressed: () => unawaited(biliDownloadSongsWithToast(context, ref, biliSongsFromDetail(detail))),
        ),
      ] else
        BiliRowMenuAction(id: 'refresh', icon: DsIcons.refresh, label: t.common.refresh, onPressed: _refresh),
    ];
    return biliOverflowButton(context, actions: actions, semanticLabel: t.common.more, width: 40);
  }

  String _shareUrl(VodDetail detail) {
    final page = _selectedPage > 1 ? '?p=$_selectedPage' : '';
    return 'https://www.bilibili.com/video/${detail.bvid}$page';
  }

  Future<void> _copyShareLink(VodDetail detail) async {
    final link = _shareUrl(detail);
    await Clipboard.setData(ClipboardData(text: link));
    if (!mounted) return;
    unawaited(ref.read(vodArchiveActionsProvider(detail.aid).notifier).reportShare());
    showDsToast(context: context, title: context.t.bilimusic.shareLinkCopied, status: DsStatus.success);
  }

  Widget _buildDocument(VodDetail detail) {
    final allSongs = biliSongsFromDetail(detail);
    final partsCount = allSongs.length;
    final selectedIndex = partsCount == 0 ? 0 : (_selectedPage - 1).clamp(0, partsCount - 1);
    final effectivePage = allSongs.isEmpty ? 1 : allSongs[selectedIndex].partIndex;
    final partSong = allSongs.isEmpty ? null : allSongs[selectedIndex];
    final currentCid = partSong?.cid ?? 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final contentW = PageLayoutScope.contentWidthOf(context);
        final wide = contentW >= 840 && constraints.maxWidth >= 840;
        if (wide) return _buildWide(detail, allSongs, selectedIndex, effectivePage, currentCid);
        return _buildNarrow(detail, allSongs, selectedIndex, effectivePage, currentCid);
      },
    );
  }

  Widget _buildWide(VodDetail detail, List<BiliSong> allSongs, int selectedIndex, int effectivePage, int currentCid) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final inset = PageLayoutScope.insetOf(context);
    final rightTab = _tab == _WorkTab.intro ? _WorkTab.parts : _tab;
    final railWidth = contentWForRail(wideWidth(context));

    final commentsTotal = ref.watch(vodCommentsProvider.select((m) => m[detail.aid]?.total)) ?? detail.replyCount ?? 0;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: inset),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: CustomScrollView(
              key: const PageStorageKey('bili-work-wide-doc'),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(top: DsSpace.s12, bottom: DsSpace.s24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: DsSpace.s12,
                      children: _leftDocumentChildren(detail, allSongs, selectedIndex, currentCid, includeIntro: true),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: DsSpace.s20),
          SizedBox(
            width: railWidth,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(vertical: DsSpace.s12),
              child: Container(
                decoration: DsBoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(theme.radii.card),
                  shadows: [DsShadow.innerRing(colors.border)],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s12, DsSpace.s12, DsSpace.s8),
                      child: DsSegmentedControl<_WorkTab>(
                        value: rightTab,
                        onChanged: (next) => setState(() => _tab = next),
                        segments: [
                          DsSegment(
                            value: _WorkTab.parts,
                            label: Text(
                              '${t.vod.episodes} (${allSongs.length})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          DsSegment(
                            value: _WorkTab.comments,
                            label: Text(
                              commentsTotal > 0 ? '${t.vod.comments} ($commentsTotal)' : t.vod.comments,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: rightTab == _WorkTab.parts
                          ? ListView.builder(
                              key: const PageStorageKey('bili-work-wide-parts'),
                              padding: const EdgeInsets.symmetric(horizontal: DsSpace.s4),
                              itemCount: allSongs.length,
                              itemBuilder: (context, index) => _partRow(detail, allSongs, selectedIndex, index),
                            )
                          : BiliCommentsList(aid: detail.aid, draft: _draft, onReply: _onReply),
                    ),
                    if (rightTab == _WorkTab.comments)
                      BiliCommentComposerBar(aid: detail.aid, bvid: detail.bvid, draft: _draft),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  double wideWidth(BuildContext context) => MediaQuery.sizeOf(context).width;

  double contentWForRail(double windowW) => windowW >= 1180 ? 400 : 340;

  Widget _buildNarrow(VodDetail detail, List<BiliSong> allSongs, int selectedIndex, int effectivePage, int currentCid) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final commentsTotal = ref.watch(vodCommentsProvider.select((m) => m[detail.aid]?.total)) ?? detail.replyCount ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: CustomScrollView(
            key: const PageStorageKey('bili-work-narrow-doc'),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s8),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: DsSpace.s12,
                    children: _leftDocumentChildren(detail, allSongs, selectedIndex, currentCid, includeIntro: false),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: inset),
                  child: DsSegmentedControl<_WorkTab>(
                    value: _tab,
                    onChanged: (next) => setState(() => _tab = next),
                    segments: [
                      DsSegment(
                        value: _WorkTab.parts,
                        label: Text(
                          '${t.vod.episodes} (${allSongs.length})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DsSegment(
                        value: _WorkTab.comments,
                        label: Text(
                          commentsTotal > 0 ? '${t.vod.comments} ($commentsTotal)' : t.vod.comments,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DsSegment(
                        value: _WorkTab.intro,
                        label: Text(t.bilimusic.introAndChapters, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: DsSpace.s8)),
              if (_tab == _WorkTab.parts)
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: inset),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _partRow(detail, allSongs, selectedIndex, index),
                      childCount: allSongs.length,
                    ),
                  ),
                )
              else if (_tab == _WorkTab.comments)
                BiliCommentsList(aid: detail.aid, draft: _draft, onReply: _onReply, sliver: true)
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: _introChildren(detail, allSongs, selectedIndex, currentCid),
                    ),
                  ),
                ),
              SliverToBoxAdapter(child: SizedBox(height: MediaQuery.paddingOf(context).bottom + DsSpace.s16)),
            ],
          ),
        ),
        if (_tab == _WorkTab.comments) BiliCommentComposerBar(aid: detail.aid, bvid: detail.bvid, draft: _draft),
      ],
    );
  }

  void _onReply(VodComment comment, int root) {
    setState(() {
      _draft.replyComment = comment;
      _draft.replyRoot = root;
      _draft.error = null;
    });
    _draft.focus.requestFocus();
  }

  List<Widget> _leftDocumentChildren(
    VodDetail detail,
    List<BiliSong> allSongs,
    int selectedIndex,
    int currentCid, {
    required bool includeIntro,
  }) {
    final t = context.t;
    final partSong = allSongs.isEmpty ? null : allSongs[selectedIndex];
    return [
      if (partSong != null)
        BiliWorkPreviewCard(
          bvid: detail.bvid,
          title: partSong.title,
          archiveTitle: detail.title,
          up: detail.uploader ?? '',
          coverUrl: detail.coverUrl ?? partSong.cover,
          song: partSong,
          queue: allSongs,
          selectedIndex: selectedIndex,
          onPlayInPlace: () => _playThisPart(detail, allSongs, selectedIndex),
          onOpenStage: () => unawaited(context.push(RouteNames.biliMusicPlayer)),
        ),
      Wrap(
        spacing: DsSpace.s8,
        runSpacing: DsSpace.s8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          DsButton(
            variant: DsButtonVariant.primary,
            size: DsSize.md,
            leading: const DsIcon(DsIcons.play, size: 16),
            onPressed: partSong == null ? null : () => unawaited(_playThisPart(detail, allSongs, selectedIndex)),
            child: Text(t.bilimusic.playThisPart),
          ),
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.md,
            leading: const DsIcon(DsIcons.listVideo, size: 16),
            onPressed: allSongs.isEmpty ? null : () => unawaited(_playAllParts(allSongs, selectedIndex)),
            child: Text(t.bilimusic.playAllParts),
          ),
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.md,
            leading: const DsIcon(DsIcons.listEnd, size: 16),
            onPressed: allSongs.isEmpty ? null : () => unawaited(_enqueueAllParts(allSongs)),
            child: Text(t.bilimusic.enqueue),
          ),
          if (partSong != null)
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.md,
              leading: const DsIcon(DsIcons.download, size: 16),
              onPressed: () => unawaited(biliDownloadSongsWithToast(context, ref, [partSong])),
              child: Text(t.bilimusic.downloadPart),
            ),
        ],
      ),
      _TitleAndStats(detail: detail, page: effectivePageOf(partSong, detail)),
      _UploaderCard(detail: detail, onOpenUploader: (mid) => unawaited(_openUploader(mid))),
      BiliPlatformActionRow(detail: detail, currentPart: _partForIndex(detail, selectedIndex)),
      _LocalLibraryRow(partSong: partSong, allSongs: allSongs),
      if (includeIntro) ..._introChildren(detail, allSongs, selectedIndex, currentCid),
    ];
  }

  int effectivePageOf(BiliSong? song, VodDetail detail) => song?.partIndex ?? 1;

  VodPart? _partForIndex(VodDetail detail, int index) {
    if (detail.parts.isEmpty || index < 0 || index >= detail.parts.length) return null;
    return detail.parts[index];
  }

  Widget _partRow(VodDetail detail, List<BiliSong> allSongs, int selectedIndex, int index) {
    final library = ref.watch(biliMusicLibraryProvider);
    final downloads = ref.watch(biliMusicDownloadsProvider);
    final playback = ref.watch(
      biliMusicPlaybackProvider.select((s) => (key: s.song?.key, bvid: s.song?.bvid, playing: s.playing)),
    );
    final song = allSongs[index];
    final isSelected = index == selectedIndex;
    final isPlaying = playback.bvid == song.bvid && (playback.key == song.key || song.cid <= 0) && playback.playing;
    final isFav = library.isFavorite(song);
    final offline = biliSongOfflineFromTasks(downloads, song);
    final colors = DsTheme.colorsOf(context);

    final menu = buildBiliSongMenuActions(
      context,
      ref,
      song: song,
      favorite: isFav,
      offline: offline,
      includePlayNow: true,
      onPlayNow: () => unawaited(_playThisPart(detail, allSongs, index)),
      includeFullVideo: true,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: DecoratedBox(
        decoration: DsBoxDecoration(
          color: isSelected ? colors.accentTint.withValues(alpha: 0.45) : null,
          borderRadius: BorderRadius.circular(DsTheme.of(context).radii.control(10)),
          shadows: isSelected ? [DsShadow.innerRing(colors.accent)] : const [],
        ),
        child: BiliSongRow(
          key: ValueKey('bili-part-${song.bvid}-${song.cid}-$index'),
          song: song,
          playing: isPlaying,
          favorite: isFav,
          offline: offline,
          leadingIndex: index + 1,
          indexLabel: 'P${song.partIndex}',
          onToggleFavorite: biliLocalFavoriteToggler(ref, context, song),
          menuActions: menu,
          onPlay: () => unawaited(_playThisPart(detail, allSongs, index)),
        ),
      ),
    );
  }

  List<Widget> _introChildren(VodDetail detail, List<BiliSong> allSongs, int selectedIndex, int currentCid) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);

    final playbackChapters = ref.watch(
      biliMusicPlaybackProvider.select((s) => (bvid: s.song?.bvid, cid: s.song?.cid, chapters: s.chapters)),
    );
    var chapters = const <VodChapter>[];
    if (playbackChapters.bvid == detail.bvid &&
        playbackChapters.cid == currentCid &&
        playbackChapters.chapters.isNotEmpty) {
      chapters = playbackChapters.chapters;
    } else if (currentCid > 0) {
      chapters =
          ref.watch(biliMusicPlayerExtraProvider((bvid: detail.bvid, cid: currentCid))).value?.chapters ??
          const <VodChapter>[];
    }

    final desc = detail.description.trim();
    final mid = detail.uploaderMid ?? 0;

    return [
      if (desc.isNotEmpty) ...[
        Row(
          children: [
            Expanded(
              child: Text(t.bilimusic.introLabel, style: theme.typography.labelStrong.copyWith(color: colors.text)),
            ),
            if (desc.length > 64 || desc.contains('\n'))
              DsButton(
                variant: DsButtonVariant.ghost,
                size: DsSize.xs,
                onPressed: () => setState(() => _descExpanded = !_descExpanded),
                child: Text(_descExpanded ? t.common.collapse : t.common.expand),
              ),
          ],
        ),
        Text(
          desc,
          maxLines: _descExpanded ? null : 3,
          overflow: _descExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
          style: theme.typography.body.copyWith(color: colors.textMuted, height: 1.5),
        ),
        const SizedBox(height: DsSpace.s8),
      ],
      BiliSummaryCard(
        aid: detail.aid,
        cid: currentCid,
        upMid: mid,
        onSeek: (at) => unawaited(_seekTo(detail, allSongs, selectedIndex, at)),
      ),
      if (chapters.isNotEmpty) ...[
        const SizedBox(height: DsSpace.s8),
        Text(
          '${t.bilimusic.chapters} (${chapters.length})',
          style: theme.typography.labelStrong.copyWith(color: colors.text),
        ),
        const SizedBox(height: DsSpace.s4),
        for (final chapter in chapters)
          _ChapterRow(chapter: chapter, onSeek: () => unawaited(_seekTo(detail, allSongs, selectedIndex, chapter.at))),
      ],
      if (detail.tags.isNotEmpty) ...[
        const SizedBox(height: DsSpace.s12),
        Wrap(
          spacing: DsSpace.s6,
          runSpacing: DsSpace.s6,
          children: [
            for (final tag in detail.tags)
              DsChip(
                label: Text(tag, maxLines: 1, overflow: TextOverflow.ellipsis),
                selected: false,
                onChanged: (_) => _searchTag(tag),
              ),
          ],
        ),
      ],
      const SizedBox(height: DsSpace.s12),
    ];
  }
}

/// The 16:9 inline audio preview of the selected part — default cover, tap
/// plays audio in place (no autoplay on entry); once playing shows a live
/// mini transport & seek line right on the preview card.
final class BiliWorkPreviewCard extends ConsumerWidget {
  const BiliWorkPreviewCard({
    required this.bvid,
    required this.title,
    required this.archiveTitle,
    required this.up,
    required this.coverUrl,
    required this.song,
    required this.queue,
    required this.selectedIndex,
    required this.onPlayInPlace,
    required this.onOpenStage,
    super.key,
  });

  final String bvid;
  final String title;
  final String archiveTitle;
  final String up;
  final String coverUrl;
  final BiliSong song;
  final List<BiliSong> queue;
  final int selectedIndex;
  final VoidCallback onPlayInPlace;
  final VoidCallback onOpenStage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final playback = ref.watch(
      biliMusicPlaybackProvider.select(
        (s) => (
          key: s.song?.key,
          cid: s.song?.cid,
          bvid: s.song?.bvid,
          playing: s.playing,
          loading: s.loading,
          position: s.position,
          duration: s.duration,
        ),
      ),
    );
    final backend = ref.watch(biliMusicActiveBackendProvider);
    final isThisSong =
        backend == BiliMusicBackend.bili &&
        playback.bvid == bvid &&
        (playback.key == song.key || playback.cid == song.cid);
    final playing = isThisSong && playback.playing;
    final loading =
        (isThisSong && playback.loading) || ref.watch(biliSongActionBusyProvider.select((set) => set.contains(bvid)));
    final position = isThisSong ? playback.position : Duration.zero;
    final duration = isThisSong && playback.duration > Duration.zero
        ? playback.duration
        : Duration(milliseconds: song.durationMs);

    final cover = coverUrl.trim().isEmpty ? null : cachedImage(coverUrl, policy: ImageCachePolicies.videoCover);
    const fallback = ColoredBox(
      color: OnVideoColors.solidBar,
      child: Center(child: DsIcon(DsIcons.music, size: 36, color: OnVideoColors.inkMuted)),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(theme.radii.card),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Stack(
          fit: StackFit.expand,
          children: [
            DsPressable(
              onPressed: loading ? null : onPlayInPlace,
              semanticLabel: t.bilimusic.playAudioPreviewHint,
              builder: (context, states, _) => ColoredBox(
                color: OnVideoColors.ground,
                child: cover == null
                    ? fallback
                    : LayoutBuilder(
                        builder: (context, box) => DsImage(
                          image: cover,
                          width: box.maxWidth,
                          height: box.maxHeight,
                          semanticLabel: title,
                          fallback: fallback,
                        ),
                      ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        OnVideoColors.ground.withValues(alpha: 0.2),
                        OnVideoColors.ground.withValues(alpha: 0),
                        OnVideoColors.ground.withValues(alpha: 0.82),
                      ],
                      stops: const [0, 0.45, 1],
                    ),
                  ),
                ),
              ),
            ),
            // Center play / pause button — independent tap target.
            Center(
              child: SizedBox(
                width: 64,
                height: 64,
                child: DsPressable(
                  onPressed: loading ? null : onPlayInPlace,
                  semanticLabel: playing ? t.player.pause : t.bilimusic.playThisPart,
                  builder: (context, states, _) => DsFocusRing(
                    focused: states.contains(WidgetState.focused),
                    borderRadius: BorderRadius.circular(999),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: playing
                            ? DsTheme.colorsOf(context).accent
                            : OnVideoColors.solidBar.withValues(alpha: 0.82),
                        border: Border.all(color: OnVideoColors.foreground, width: 1.5),
                      ),
                      child: Center(
                        child: loading
                            ? const DsSpinner()
                            : DsIcon(playing ? DsIcons.pause : DsIcons.play, size: 26, color: OnVideoColors.foreground),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              end: DsSpace.s8,
              top: DsSpace.s8,
              child: DsTooltip(
                message: t.bilimusic.openStagePlayer,
                excludeFromSemantics: true,
                child: DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  semanticLabel: t.bilimusic.openStagePlayer,
                  style: const DsButtonStyle(
                    height: 34,
                    background: OnVideoColors.dimLight,
                    foreground: OnVideoColors.foreground,
                  ),
                  onPressed: onOpenStage,
                  icon: const DsIcon(DsIcons.maximize, size: 15, color: OnVideoColors.foreground),
                ),
              ),
            ),
            PositionedDirectional(
              start: DsSpace.s12,
              end: DsSpace.s12,
              bottom: DsSpace.s8,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsSpace.s4,
                children: [
                  if (isThisSong && duration > Duration.zero)
                    DsProgressBar(value: (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0))
                  else
                    const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          isThisSong
                              ? '${t.bilimusic.inlinePreviewPlaying} · ${vodDurationText(position)} / ${vodDurationText(duration)}'
                              : '$title${song.partCount > 1 ? ' · P${song.partIndex}' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.caption.copyWith(
                            color: OnVideoColors.foreground,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (song.partCount > 1)
                        Text(
                          'P${song.partIndex}/${song.partCount}',
                          style: theme.typography.caption.copyWith(color: OnVideoColors.inkMuted),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _TitleAndStats extends StatelessWidget {
  const _TitleAndStats({required this.detail, required this.page});

  final VodDetail detail;
  final int page;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final published = detail.publishedAt;
    String? dateText;
    if (published != null) {
      final local = published.toLocal();
      final m = local.month.toString().padLeft(2, '0');
      final d = local.day.toString().padLeft(2, '0');
      dateText = '${local.year}-$m-$d';
    }
    final playCount = detail.playCount;
    final danmakuCount = detail.danmakuCount;
    final replyCount = detail.replyCount;
    final stats = <Widget>[
      if (playCount != null)
        _StatIcon(icon: DsIcons.play, text: AudienceFormat.format(playCount), tooltip: t.vod.views),
      if (danmakuCount != null)
        _StatIcon(icon: DsIcons.messageSquare, text: AudienceFormat.format(danmakuCount), tooltip: t.player.danmaku),
      if (replyCount != null)
        _StatIcon(icon: DsIcons.messageCircle, text: AudienceFormat.format(replyCount), tooltip: t.vod.comments),
      if (detail.category.trim().isNotEmpty)
        _StatIcon(icon: DsIcons.folder, text: detail.category, tooltip: detail.category),
      if (dateText != null) _StatIcon(icon: DsIcons.clock, text: dateText, tooltip: dateText),
      if (detail.parts.length > 1)
        _StatIcon(
          icon: DsIcons.listMusic,
          text: 'P$page/${detail.parts.length}',
          tooltip: t.bilimusic.parts(count: detail.parts.length),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s6,
      children: [
        Text(
          detail.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.typography.title.copyWith(color: colors.text),
        ),
        Wrap(spacing: DsSpace.s12, runSpacing: DsSpace.s4, children: stats),
      ],
    );
  }
}

final class _StatIcon extends StatelessWidget {
  const _StatIcon({required this.icon, required this.text, required this.tooltip});

  final DsIconData icon;
  final String text;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DsTooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: DsSpace.s4,
        children: [
          DsIcon(icon, size: 14, color: colors.textSubtle),
          Text(text, maxLines: 1, style: theme.typography.caption.copyWith(color: colors.textMuted)),
        ],
      ),
    );
  }
}

final class _UploaderCard extends ConsumerWidget {
  const _UploaderCard({required this.detail, required this.onOpenUploader});

  final VodDetail detail;
  final ValueChanged<int> onOpenUploader;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final mid = detail.uploaderMid ?? 0;
    final name = (detail.uploader ?? '').trim().isEmpty ? t.vod.up : detail.uploader!.trim();
    final writable = ref.watch(vodWriteReadyProvider);
    final avatarUrl = (detail.uploaderAvatar ?? '').trim();

    return Container(
      padding: const EdgeInsets.all(DsSpace.s12),
      decoration: DsBoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(theme.radii.card),
        shadows: [DsShadow.innerRing(colors.border)],
      ),
      child: Row(
        children: [
          DsPressable(
            onPressed: mid > 0 ? () => onOpenUploader(mid) : null,
            semanticLabel: t.bilimusic.uploaderHome,
            builder: (context, states, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                DsAvatar(
                  initials: avatarInitials(name),
                  image: avatarUrl.isEmpty ? null : cachedImage(avatarUrl, policy: ImageCachePolicies.userAvatar),
                  size: DsSize.md,
                  toneIndex: DsAvatar.toneFor(name),
                  semanticLabel: name,
                ),
                const SizedBox(width: DsSpace.s8),
              ],
            ),
          ),
          Expanded(
            child: DsPressable(
              onPressed: mid > 0 ? () => onOpenUploader(mid) : null,
              semanticLabel: t.bilimusic.uploaderHome,
              builder: (context, states, _) {
                final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: 2,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.bodyStrong.copyWith(color: lit ? colors.accentText : colors.text),
                          ),
                        ),
                        if (mid > 0) ...[
                          const SizedBox(width: DsSpace.s4),
                          DsIcon(DsIcons.chevronRight, size: 14, color: colors.textSubtle),
                        ],
                      ],
                    ),
                    Text(t.vod.up, maxLines: 1, style: theme.typography.caption.copyWith(color: colors.textMuted)),
                  ],
                );
              },
            ),
          ),
          const SizedBox(width: DsSpace.s8),
          if (mid > 0)
            if (writable)
              VodFollowButton(mid: mid, name: name)
            else
              DsButton(
                variant: DsButtonVariant.primary,
                size: DsSize.sm,
                leading: const DsIcon(DsIcons.heartPlus, size: 14),
                onPressed: () => unawaited(showBiliMusicLoginPrompt(context, reason: t.bilimusic.loginToFollow)),
                child: Text(t.vod.followUp),
              ),
        ],
      ),
    );
  }
}

/// B站平台互动行：点赞（长按三连）、投币、收藏到 B站收藏夹、一键三连、分享、
/// 稍后再看。需 `aid`（`detail` 提供），未登录弹扫码/网页登录引导；所有写
/// 操作 busy 防连点、失败弹真实业务错误（如硬币不足），成功才更新状态。
final class BiliPlatformActionRow extends ConsumerWidget {
  const BiliPlatformActionRow({required this.detail, this.currentPart, super.key});

  final VodDetail detail;
  final VodPart? currentPart;

  String get _pageParam {
    final page = currentPart?.page ?? 1;
    return page > 1 ? '?p=$page' : '';
  }

  String get _url => 'https://www.bilibili.com/video/${detail.bvid}$_pageParam';

  Future<void> _shareSheet(BuildContext context) async {
    final t = context.t;
    final container = ProviderScope.containerOf(context, listen: false);
    final actions = [
      BiliRowMenuAction(
        id: 'copyLink',
        icon: DsIcons.link,
        label: t.bilimusic.copyLink,
        onPressed: () async {
          await Clipboard.setData(ClipboardData(text: _url));
          unawaited(container.read(vodArchiveActionsProvider(detail.aid).notifier).reportShare());
          if (context.mounted) {
            showDsToast(context: context, title: t.bilimusic.shareLinkCopied, status: DsStatus.success);
          }
        },
      ),
      BiliRowMenuAction(
        id: 'systemShare',
        icon: DsIcons.share2,
        label: t.bilimusic.shareNow,
        onPressed: () => unawaited(() async {
          final shareContext = context;
          await shareVideoLink(shareContext, detail.title, _url);
          unawaited(container.read(vodArchiveActionsProvider(detail.aid).notifier).reportShare());
        }()),
      ),
    ];
    await biliShowMenuPanel(context, title: t.vod.share, actions: actions);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final writable = ref.watch(vodWriteReadyProvider);
    final actions = ref.watch(vodArchiveActionsProvider(detail.aid));
    final controller = ref.read(vodArchiveActionsProvider(detail.aid).notifier);
    final watchLater = ref.watch(vodWatchLaterProvider).value ?? const <VodVideo>[];
    final inWatchLater = watchLater.any((v) => v.bvid == detail.bvid);
    final busy = actions.busy;

    String figure(int? base, int delta) {
      final total = (base ?? 0) + delta;
      final safe = total < 0 ? 0 : total;
      return safe > 0 ? AudienceFormat.format(safe) : '';
    }

    void needLogin() => unawaited(showBiliMusicLoginPrompt(context, reason: t.vod.signInToAct));

    Future<void> runGuarded(Future<void> Function() body) async {
      try {
        await body();
      } on Object catch (error) {
        if (context.mounted) {
          showDsToast(context: context, title: vodActionFailureText(error), status: DsStatus.danger);
        }
      }
    }

    return Wrap(
      spacing: DsSpace.s8,
      runSpacing: DsSpace.s8,
      children: [
        _VerdictChip(
          icon: DsIcons.thumbsUp,
          label: t.vod.likes,
          figure: figure(detail.likeCount, actions.likeDelta),
          active: actions.liked == true,
          busy: busy,
          onPressed: writable ? () => unawaited(runGuarded(controller.toggleLike)) : needLogin,
          onLongPress: writable && !busy ? () => unawaited(confirmVodTriple(context, ref, aid: detail.aid)) : null,
          tooltip: writable ? t.vod.tripleHint : t.vod.signInToAct,
        ),
        _VerdictChip(
          icon: DsIcons.coins,
          label: t.vod.coins,
          figure: figure(detail.coinCount, actions.coinDelta),
          active: actions.coined > 0,
          busy: busy,
          onPressed: writable ? () => unawaited(showVodCoinPanel(context, aid: detail.aid)) : needLogin,
          tooltip: t.vod.coinTitle,
        ),
        _VerdictChip(
          icon: DsIcons.star,
          label: t.vod.favorites,
          figure: figure(detail.favoriteCount, actions.favouriteDelta),
          active: actions.favoured == true,
          busy: busy,
          onPressed: writable ? () => unawaited(showVodFavPicker(context, aid: detail.aid)) : needLogin,
          tooltip: t.bilimusic.biliFavFolderAction,
        ),
        _VerdictChip(
          icon: DsIcons.bolt,
          label: t.vod.actionTriple,
          figure: '',
          active: false,
          busy: busy,
          onPressed: writable ? () => unawaited(confirmVodTriple(context, ref, aid: detail.aid)) : needLogin,
          tooltip: t.vod.tripleConfirmDesc,
        ),
        _VerdictChip(
          icon: DsIcons.share2,
          label: t.vod.share,
          figure: figure(detail.shareCount, actions.shareDelta),
          active: false,
          busy: false,
          onPressed: () => unawaited(_shareSheet(context)),
          tooltip: t.bilimusic.copyLink,
        ),
        _VerdictChip(
          icon: DsIcons.clock3,
          label: t.vod.toViewAdd,
          figure: '',
          active: inWatchLater,
          busy: busy,
          onPressed: writable
              ? () => unawaited(() async {
                  final target = detail;
                  bool ok;
                  if (inWatchLater) {
                    VodVideo? held;
                    for (final v in watchLater) {
                      if (v.bvid == target.bvid) {
                        held = v;
                        break;
                      }
                    }
                    ok = held != null && await ref.read(vodWatchLaterProvider.notifier).remove(held);
                  } else {
                    ok = await ref.read(vodWatchLaterProvider.notifier).add(target);
                  }
                  if (!context.mounted) return;
                  showDsToast(
                    context: context,
                    title: inWatchLater
                        ? (ok ? t.vod.toViewRemoveDone : t.vod.toViewRemoveFailed)
                        : (ok ? t.vod.toViewAddAdded : t.vod.toViewAddFailed),
                    status: ok ? DsStatus.success : DsStatus.danger,
                  );
                }())
              : needLogin,
          tooltip: t.vod.toViewAdd,
        ),
      ],
    );
  }
}

final class _VerdictChip extends StatelessWidget {
  const _VerdictChip({
    required this.icon,
    required this.label,
    required this.figure,
    required this.active,
    required this.busy,
    required this.onPressed,
    required this.tooltip,
    this.onLongPress,
  });

  final DsIconData icon;
  final String label;
  final String figure;
  final bool active;
  final bool busy;
  final VoidCallback onPressed;
  final String tooltip;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DsTooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: DsPressable(
        onPressed: busy ? null : onPressed,
        onLongPress: busy ? null : onLongPress,
        busy: busy,
        selected: active,
        builder: (context, states, _) {
          final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
          return DsFocusRing(
            focused: states.contains(WidgetState.focused),
            borderRadius: BorderRadius.circular(theme.radii.control(10)),
            child: Container(
              constraints: const BoxConstraints(minHeight: 40),
              padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
              decoration: DsBoxDecoration(
                color: active
                    ? colors.accentTint
                    : lit
                    ? colors.hover
                    : colors.surface,
                borderRadius: BorderRadius.circular(theme.radii.control(10)),
                shadows: [DsShadow.innerRing(active ? colors.accent.withValues(alpha: 0.4) : colors.border)],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s6,
                children: [
                  DsIcon(icon, size: 16, color: active ? colors.accentText : colors.textMuted),
                  Text(
                    figure.isEmpty ? label : '$label $figure',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(
                      color: active ? colors.accentText : colors.text,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

final class _LocalLibraryRow extends ConsumerWidget {
  const _LocalLibraryRow({required this.partSong, required this.allSongs});

  final BiliSong? partSong;
  final List<BiliSong> allSongs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final song = partSong;
    final isFav = song != null && ref.watch(biliMusicLibraryProvider.select((lib) => lib.isFavorite(song)));
    return Row(
      children: [
        Expanded(
          child: Text(
            t.bilimusic.localLibrarySection,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textMuted),
          ),
        ),
        Wrap(
          spacing: DsSpace.s8,
          runSpacing: DsSpace.s8,
          children: [
            DsButton(
              variant: isFav ? DsButtonVariant.tinted : DsButtonVariant.secondary,
              size: DsSize.sm,
              leading: const DsIcon(DsIcons.heart, size: 14),
              onPressed: song == null
                  ? null
                  : () {
                      final added = ref.read(biliMusicLibraryProvider.notifier).toggleFavorite(song);
                      showDsToast(
                        context: context,
                        title: added ? t.bilimusic.likeLocalAdded : t.bilimusic.likeLocalRemoved,
                        status: added ? DsStatus.success : DsStatus.neutral,
                      );
                    },
              child: Text(isFav ? t.bilimusic.unlikeLocal : t.bilimusic.likeLocal),
            ),
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              leading: const DsIcon(DsIcons.listPlus, size: 14),
              onPressed: allSongs.isEmpty ? null : () => unawaited(biliShowAddToPlaylistDialog(context, ref, allSongs)),
              child: Text(t.bilimusic.addToPlaylist),
            ),
          ],
        ),
      ],
    );
  }
}

final class _ChapterRow extends StatelessWidget {
  const _ChapterRow({required this.chapter, required this.onSeek});

  final VodChapter chapter;
  final VoidCallback onSeek;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final cover = (chapter.coverUrl ?? '').trim();
    final image = cover.isEmpty ? null : cachedImage(cover, policy: ImageCachePolicies.videoCover);
    final fallback = ColoredBox(
      color: colors.control,
      child: Center(child: DsIcon(DsIcons.clock, size: 16, color: colors.textMuted)),
    );
    return DsPressable(
      onPressed: onSeek,
      semanticLabel: '${vodDurationText(chapter.at)} ${chapter.title}',
      builder: (context, states, _) => Container(
        padding: const EdgeInsets.symmetric(vertical: DsSpace.s6),
        color: states.contains(WidgetState.hovered) ? colors.hover : null,
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                width: 72,
                height: 40,
                child: image == null ? fallback : DsImage(image: image, width: 72, height: 40, fallback: fallback),
              ),
            ),
            const SizedBox(width: DsSpace.s8),
            Expanded(
              child: Text(
                chapter.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.body.copyWith(color: colors.text),
              ),
            ),
            const SizedBox(width: DsSpace.s8),
            Text(
              vodDurationText(chapter.at),
              style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.accentText)),
            ),
          ],
        ),
      ),
    );
  }
}
