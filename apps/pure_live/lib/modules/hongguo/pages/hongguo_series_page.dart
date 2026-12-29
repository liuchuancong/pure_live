import 'dart:async' show unawaited;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:pure_live/app/navigation/shell_navigation.dart'
    show openModuleLanding, popPageOrOpenModule, pushFromOverlay;
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/module_route_chrome.dart' show ModuleRouteChrome;
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/hongguo/account/hongguo_account_state.dart'
    show hongguoAccountFavoritesProvider, hongguoAccountHistoryProvider, hongguoAccountProvider;
import 'package:pure_live/modules/hongguo/client/hongguo_client.dart' show hongguoFailureText;
import 'package:pure_live/modules/hongguo/covers/hongguo_covers.dart' show hongguoCoverImage;
import 'package:pure_live/modules/hongguo/downloads/hongguo_downloads.dart'
    show HongguoDownloadEnqueue, hongguoDownloadQualityProvider, hongguoDownloadsProvider;
import 'package:pure_live/modules/hongguo/feeds/hongguo_series_detail.dart'
    show
        hongguoSeriesDetailProvider,
        hongguoSeriesRailWidthProvider,
        kHongguoSeriesRailDefault,
        kHongguoSeriesRailMax,
        kHongguoSeriesRailMin,
        kHongguoSeriesRailStageFloor;
import 'package:pure_live/modules/hongguo/library/hongguo_library.dart'
    show HongguoWatchProgress, hongguoLibraryProvider;
import 'package:pure_live/modules/hongguo/library/hongguo_resume.dart';
import 'package:pure_live/modules/hongguo/models/hongguo_models.dart';
import 'package:pure_live/modules/hongguo/official/hongguo_account.dart' show HongguoCloudProgress;
import 'package:pure_live/modules/hongguo/social/hongguo_social_families.dart' show hongguoRelatedFamilyProvider;
import 'package:pure_live/modules/hongguo/widgets/hongguo_card_menu.dart' show hongguoSeriesOpenable;
import 'package:pure_live/modules/hongguo/widgets/hongguo_comment_panel.dart' show HongguoCommentPanel;
import 'package:pure_live/modules/hongguo/widgets/hongguo_episode_shelf.dart'
    show HongguoEpisodeList, HongguoEpisodeShelf;
import 'package:pure_live/modules/hongguo/widgets/hongguo_related_section.dart' show HongguoRelatedSection;
import 'package:pure_live/modules/hongguo/widgets/hongguo_widgets.dart';
import 'package:pure_live/modules/live/room/page/layout/chat_splitter.dart' show ChatSplitter;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart' show VodRailDoor;
import 'package:pure_live/shared/network/failure_text.dart' show downloadFailureText;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart' show OnVideoColors;
import 'package:pure_live/shared/shared.dart' show AppModule, AudienceFormat, CoverFallback, NavigationItem;
import 'package:pure_live/shared/widgets/app_panel.dart' show AppPanel, showAppPanel;

/// One series' pure detail page (no formal player handle): poster + info hero,
/// primary「继续观看」/「立即播放」into the player page, selectable episode grid
/// with breakpoint highlight (never disabled), segmented comments/reviews and
/// related works. Root is one `ModuleRouteChrome` bar with share and the `⋮`
/// account-favorites/download menu.
final class HongguoSeriesPage extends ConsumerStatefulWidget {
  const HongguoSeriesPage({required this.seriesId, super.key});

  /// The series' id.
  final String seriesId;

  @override
  ConsumerState<HongguoSeriesPage> createState() => _HongguoSeriesPageState();
}

final class _HongguoSeriesPageState extends ConsumerState<HongguoSeriesPage> {
  bool? _railOpenChoice;

  /// −1 until the station decides: a TV opens on the episodes, every other
  /// window on the reviews, its episodes one door away.
  int _section = -1;
  bool _cloudFavBusy = false;
  bool _downloadBusy = false;

  final FocusNode _railDoorFocus = FocusNode(debugLabel: 'hongguo-series-rail-door');
  final FocusNode _railCloseFocus = FocusNode(debugLabel: 'hongguo-series-rail-close');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(hongguoSeriesDetailProvider(widget.seriesId).notifier).open());
      _ensureAccountShelves();
    });
  }

  @override
  void dispose() {
    _railDoorFocus.dispose();
    _railCloseFocus.dispose();
    super.dispose();
  }

  void _ensureAccountShelves() {
    if (!mounted || !ref.read(hongguoAccountProvider).signedIn) return;
    final fav = ref.read(hongguoAccountFavoritesProvider);
    if (!fav.read && !fav.loading) {
      unawaited(ref.read(hongguoAccountFavoritesProvider.notifier).refresh());
    }
    final cloud = ref.read(hongguoAccountHistoryProvider);
    if (!cloud.read && !cloud.loading) {
      unawaited(ref.read(hongguoAccountHistoryProvider.notifier).refresh());
    }
  }

  void _handleBack() {
    popPageOrOpenModule(context, ref, fallbackModule: AppModule.hongguo, fallbackItem: NavigationItem.hongguoHome);
  }

  void _playEpisode(HongguoEpisode episode, {double? resumeSeconds}) {
    if (!hongguoSeriesOpenable(HongguoSeries(seriesId: widget.seriesId, title: ''))) return;
    unawaited(
      context.push(
        RouteNames.hongguoPlayerFor(
          widget.seriesId,
          vid: episode.vid,
          resumeSeconds: resumeSeconds != null && resumeSeconds > 0 ? resumeSeconds : null,
          index: episode.index,
        ),
      ),
    );
  }

  Future<void> _toggleAccountFavorite(HongguoSeries snapshot) async {
    if (_cloudFavBusy) return;
    final account = ref.read(hongguoAccountProvider);
    if (!account.signedIn) {
      openModuleLanding(context, ref, module: AppModule.hongguo, item: NavigationItem.hongguoAccount);
      return;
    }
    final favState = ref.read(hongguoAccountFavoritesProvider);
    if (!favState.read && !favState.loading) {
      await ref.read(hongguoAccountFavoritesProvider.notifier).refresh();
      if (!mounted) return;
    }
    final current = ref.read(hongguoAccountFavoritesProvider);
    final inCloud = current.items.any((row) => row.series.seriesId == widget.seriesId);
    final add = !inCloud;
    setState(() => _cloudFavBusy = true);
    final ok = await ref.read(hongguoAccountFavoritesProvider.notifier).setFavorite(snapshot, add: add);
    if (!mounted) return;
    setState(() => _cloudFavBusy = false);
    final t = context.t;
    if (ok) {
      showDsToast(
        context: context,
        title: add ? t.hongguo.cloudFavoriteAddedDone : t.hongguo.cloudFavoriteRemovedDone,
        status: DsStatus.success,
      );
    } else {
      final error = ref.read(hongguoAccountFavoritesProvider).error;
      showDsToast(
        context: context,
        title: add ? t.hongguo.cloudFavoriteSaveFailed : t.hongguo.cloudFavoriteRemoveFailed,
        description: error,
        status: DsStatus.danger,
      );
    }
  }

  Future<void> _downloadEpisode(HongguoSeriesDetail detail, HongguoEpisode? preferred) async {
    if (_downloadBusy || detail.episodes.isEmpty) return;
    setState(() => _downloadBusy = true);
    final t = context.t;
    final chosen = preferred ?? detail.episodes.first;
    try {
      final result = await ref
          .read(hongguoDownloadsProvider.notifier)
          .download(
            vid: chosen.vid,
            seriesId: widget.seriesId,
            title: detail.meta.title,
            part: chosen.title.isEmpty ? t.hongguo.episodeLabel(index: chosen.index) : chosen.title,
            index: chosen.index,
            parts: detail.episodes.length,
            maxHeight: ref.read(hongguoDownloadQualityProvider).maxHeight,
            cover: detail.meta.cover,
          );
      if (!mounted) return;
      switch (result.outcome) {
        case HongguoDownloadEnqueue.queued:
          showDsToast(context: context, title: t.settings.downloadQueuedNotice, status: DsStatus.success);
        case HongguoDownloadEnqueue.duplicate:
          showDsToast(context: context, title: t.hongguo.downloadDuplicate);
        case HongguoDownloadEnqueue.failed:
          showDsToast(
            context: context,
            title: t.settings.downloadStatusFailed,
            description: downloadFailureText(result.error),
            status: DsStatus.danger,
          );
      }
    } on Object catch (error) {
      if (mounted) {
        showDsToast(
          context: context,
          title: t.hongguo.loadFailed,
          description: hongguoFailureText(error),
          status: DsStatus.danger,
        );
      }
    } finally {
      if (mounted) setState(() => _downloadBusy = false);
    }
  }

  /// The episode shelf as a sheet over the dark room: the same shelf the TV
  /// page shows inline, downloads and all, opened as the official app's 选集.
  Future<void> _openEpisodePanel(
    HongguoSeriesDetail detail,
    HongguoEpisode? current,
    String Function(HongguoEpisode episode) location,
  ) {
    final t = context.t;
    final dark = DsTheme.of(context).copyWith(brightness: Brightness.dark);
    return showAppPanel<void>(
      context: context,
      builder: (panelContext) => DsTheme(
        data: dark,
        child: AppPanel(
          title: Text('${t.hongguo.episodes} · ${t.hongguo.allEpisodesCount(count: detail.episodes.length)}'),
          minChildHeight: 0,
          child: HongguoEpisodeShelf(
            detail: detail,
            current: current,
            showDownload: true,
            onOpen: (episode) => pushFromOverlay(panelContext, location(episode)),
          ),
        ),
      ),
    );
  }

  List<Widget> _chromeActions(HongguoSeriesDetail? detail, HongguoResumeTarget? resumeTarget) {
    final t = context.t;
    final signedIn = ref.watch(hongguoAccountProvider.select<bool>((s) => s.signedIn));
    final favState = ref.watch(hongguoAccountFavoritesProvider);
    final inCloud = favState.items.any((row) => row.series.seriesId == widget.seriesId);
    final snapshot = detail == null
        ? null
        : HongguoSeries(
            seriesId: detail.meta.seriesId,
            title: detail.meta.title,
            cover: detail.meta.cover,
            intro: detail.meta.intro,
            episodeCount: detail.meta.episodeCount,
          );
    return [
      DsTooltip(
        message: t.hongguo.share,
        excludeFromSemantics: true,
        child: DsButton.icon(
          variant: DsButtonVariant.ghost,
          size: DsSize.sm,
          icon: const DsIcon(DsIcons.share, size: 18),
          semanticLabel: t.hongguo.share,
          onPressed: () =>
              unawaited(shareHongguoSeries(context, title: detail?.meta.title ?? '', seriesId: widget.seriesId)),
        ),
      ),
      DsMenuAnchor(
        align: DsAlign.end,
        semanticLabel: t.common.more,
        items: [
          DsMenuItem(
            leading: const DsIcon(DsIcons.heart),
            label: Text(
              !signedIn
                  ? t.hongguo.cloudFavoriteAdd
                  : inCloud
                  ? t.hongguo.cloudFavoriteRemove
                  : t.hongguo.cloudFavoriteAdd,
            ),
            onPressed: _cloudFavBusy || snapshot == null ? null : () => unawaited(_toggleAccountFavorite(snapshot)),
          ),
          if (detail != null && detail.episodes.isNotEmpty)
            DsMenuItem(
              leading: const DsIcon(DsIcons.download),
              label: Text(
                resumeTarget != null
                    ? t.hongguo.downloadEpisodeLastSeen(index: resumeTarget.episode.index)
                    : t.hongguo.downloadEpisodeFirst,
              ),
              onPressed: _downloadBusy ? null : () => unawaited(_downloadEpisode(detail, resumeTarget?.episode)),
            ),
          DsMenuItem(
            leading: const DsIcon(DsIcons.refreshCw),
            label: Text(t.common.refresh),
            onPressed: () => unawaited(ref.read(hongguoSeriesDetailProvider(widget.seriesId).notifier).retry()),
          ),
        ],
        builder: (context, controller, child) => DsTooltip(
          message: t.common.more,
          excludeFromSemantics: true,
          child: DsButton.icon(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            icon: const DsIcon(DsIcons.ellipsisVertical, size: 18),
            semanticLabel: t.common.more,
            onPressed: controller.toggle,
          ),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final state = ref.watch(hongguoSeriesDetailProvider(widget.seriesId));
    final detail = state.detail;
    final body = state.loading && detail == null
        ? const _SeriesSkeleton()
        : state.error != null && detail == null
        ? _DetailFailure(
            error: state.error!,
            onRetry: () => unawaited(ref.read(hongguoSeriesDetailProvider(widget.seriesId).notifier).retry()),
            onBack: _handleBack,
          )
        : detail == null
        ? const SizedBox.shrink()
        : _body(context, detail, t);
    // Every window but a TV's reads the page as the picture's own dark room:
    // the cover blurred behind a deep scrim, white ink over it, whatever the
    // app's theme is doing. A TV keeps the room's theme and its own layout.
    final tv = ref.watch(adaptiveDeviceProvider.select((d) => d.isTv));
    final chrome = ModuleRouteChrome(
      module: AppModule.hongguo,
      navItem: NavigationItem.hongguoHome,
      onBack: _handleBack,
      title: detail?.meta.title ?? t.hongguo.opening,
      actions: _chromeActions(detail, detail == null ? null : _resumeTargetOf(detail)),
      child: tv ? body : _SeriesBackdrop(cover: detail?.meta.cover ?? '', child: body),
    );
    return HongguoTvKeyScope(
      child: tv
          ? chrome
          : DsTheme(
              data: DsTheme.of(context).copyWith(brightness: Brightness.dark),
              child: chrome,
            ),
    );
  }

  HongguoResumeTarget? _resumeTargetOf(HongguoSeriesDetail detail) {
    final local = ref.watch(
      hongguoLibraryProvider.select<HongguoWatchProgress?>((library) => library.progressOf(widget.seriesId)),
    );
    final signedIn = ref.watch(hongguoAccountProvider.select<bool>((s) => s.signedIn));
    final cloud = signedIn
        ? ref.watch(
            hongguoAccountHistoryProvider.select<HongguoCloudProgress?>(
              (s) => hongguoCloudProgressOf(s.items, widget.seriesId),
            ),
          )
        : null;
    return resolveHongguoResume(episodes: detail.episodes, local: local, cloud: cloud);
  }

  Widget _body(BuildContext context, HongguoSeriesDetail detail, Translations t) {
    final resumeTarget = _resumeTargetOf(detail);
    final tv = ref.watch(adaptiveDeviceProvider.select((d) => d.isTv));
    final section = _section < 0 ? (tv ? 0 : 1) : _section;
    final inset = PageLayoutScope.insetOf(context);
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final commentVid = resumeTarget?.episode.vid ?? (detail.episodes.isNotEmpty ? detail.episodes.first.vid : '');

    String shelfLocation(HongguoEpisode episode) {
      final target = resumeTarget;
      final seconds = target != null && target.episode.vid == episode.vid && target.positionSeconds > 0
          ? target.positionSeconds
          : null;
      return RouteNames.hongguoPlayerFor(
        widget.seriesId,
        vid: episode.vid,
        resumeSeconds: seconds,
        index: episode.index,
      );
    }

    void openEpisodeFromShelf(HongguoEpisode episode) {
      unawaited(context.push(shelfLocation(episode)));
    }

    final head = HongguoSeriesHead(
      detail: detail,
      seriesId: widget.seriesId,
      resumeTarget: resumeTarget,
      onPlayEpisode: (episode, seconds) => _playEpisode(episode, resumeSeconds: seconds),
    );

    Widget sectionContent() {
      return switch (section) {
        0 => HongguoEpisodeShelf(
          detail: detail,
          current: resumeTarget?.episode,
          showDownload: true,
          onOpen: openEpisodeFromShelf,
        ),
        1 => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s12,
          children: [
            if (detail.meta.rating > 0) _RatingBar(rating: detail.meta.rating),
            HongguoCommentPanel(seriesId: widget.seriesId, episodeVid: commentVid, episodes: detail.episodes),
          ],
        ),
        _ => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s20,
          children: [
            if (tv && detail.meta.intro.isNotEmpty)
              Text(
                detail.meta.intro,
                style: DsTheme.of(context).typography.body.copyWith(color: DsTheme.colorsOf(context).textMuted),
              ),
            HongguoRelatedSection(seriesId: widget.seriesId),
          ],
        ),
      };
    }

    Widget tabsBar() {
      return DsTabs<int>(
        value: section,
        onChanged: (value) => setState(() => _section = value),
        semanticLabel: detail.meta.title,
        style: const DsTabsStyle(height: 44, padding: EdgeInsets.zero),
        tabs: [
          if (tv) DsTab(value: 0, label: Text(t.hongguo.episodes)),
          DsTab(
            value: 1,
            label: Text(tv ? '${t.hongguo.comments} · ${t.hongguo.seriesReviewsTab}' : t.hongguo.seriesReviewsTab),
          ),
          DsTab(value: 2, label: Text(tv ? '${t.hongguo.introLabel} · ${t.hongguo.related}' : t.hongguo.related)),
        ],
      );
    }

    /// The episodes' door on every window but a TV's: one row naming the shelf
    /// and the episode to resume, opening the shelf as a sheet — the download
    /// picks stay inside it.
    Widget episodeDoor() {
      final theme = DsTheme.of(context);
      final colors = DsTheme.colorsOf(context);
      final target = resumeTarget;
      return DsPressable(
        semanticLabel: t.hongguo.episodes,
        onPressed: () => unawaited(_openEpisodePanel(detail, target?.episode, shelfLocation)),
        builder: (context, states, _) => Container(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s12),
          decoration: BoxDecoration(
            color: states.contains(WidgetState.hovered) ? colors.hover : colors.surface,
            borderRadius: BorderRadius.circular(theme.radii.card),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            spacing: DsSpace.s8,
            children: [
              DsIcon(DsIcons.listVideo, size: 18, color: colors.accentText),
              Expanded(
                child: Text(
                  '${t.hongguo.episodes} · ${t.hongguo.allEpisodesCount(count: detail.episodes.length)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.bodyStrong.copyWith(color: colors.text),
                ),
              ),
              if (target != null)
                Text(
                  t.hongguo.continueEpisodeNumber(index: target.episode.index),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
              DsIcon(DsIcons.chevronUp, size: 16, color: colors.textMuted),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final areaWidth = constraints.maxWidth.isFinite ? constraints.maxWidth : MediaQuery.sizeOf(context).width;
        final wideLayout = areaWidth >= 1080;
        final wantRail = _railOpenChoice ?? (areaWidth >= 1080);
        final storedRailWidth = ref.watch(hongguoSeriesRailWidthProvider);
        final rawRailMax = areaWidth - kHongguoSeriesRailStageFloor - inset * 2;
        final railMax = math.max(kHongguoSeriesRailMin, math.min(kHongguoSeriesRailMax, rawRailMax));
        final railWidth = storedRailWidth.clamp(kHongguoSeriesRailMin, railMax);
        final leftIfRail = areaWidth - railWidth - inset * 2 - DsSpace.s16;
        final sideRailFits = wideLayout && leftIfRail >= kHongguoSeriesRailStageFloor;
        final railShown = wantRail && sideRailFits;

        void setRailOpen(bool open) {
          if (open && !sideRailFits) {
            // Narrower window: open the episode rail as a drawer rather than
            // squeezing the reading column below its floor.
            unawaited(
              showAppPanel<void>(
                context: context,
                builder: (panelContext) => AppPanel(
                  title: Text(t.hongguo.episodes),
                  scrollable: false,
                  minChildHeight: 0,
                  child: SizedBox(
                    height: math.min<double>(560, MediaQuery.sizeOf(panelContext).height * 0.65),
                    child: HongguoEpisodeList(
                      detail: detail,
                      current: resumeTarget?.episode,
                      currentIsPlaying: false,
                      padding: const EdgeInsetsDirectional.only(bottom: DsSpace.s16),
                      onOpen: (episode) => pushFromOverlay(panelContext, shelfLocation(episode)),
                    ),
                  ),
                ),
              ),
            );
            return;
          }
          if ((_railOpenChoice ?? wantRail) == open) return;
          setState(() => _railOpenChoice = open);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) (open ? _railCloseFocus : _railDoorFocus).requestFocus();
          });
        }

        Widget mainColumn({required bool wideLeft}) {
          final content = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s16,
            children: [
              head,
              if (!tv) episodeDoor(),
              tabsBar(),
              KeyedSubtree(
                key: PageStorageKey('hongguo-series-section-${widget.seriesId}-$section'),
                child: sectionContent(),
              ),
            ],
          );
          return SingleChildScrollView(
            key: PageStorageKey('hongguo-series-scroll-${widget.seriesId}-$section'),
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s24 + bottomSafe),
            child: wideLeft
                ? content
                : Center(
                    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1100), child: content),
                  ),
          );
        }

        if (!wideLayout) return mainColumn(wideLeft: false);

        final railLeft = math.max<double>(280, leftIfRail);
        final clampedRailWidth = math.min(railWidth, math.max<double>(0, railLeft - 120));
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: mainColumn(wideLeft: true)),
            if (!railShown)
              // Independent door column (fixed Row slot): never floats over
              // the hero's share/favorite buttons or related cards.
              SizedBox(
                width: VodRailDoor.widthOf(context),
                child: Stack(
                  children: [
                    VodRailDoor(label: t.hongguo.episodes, focusNode: _railDoorFocus, onOpen: () => setRailOpen(true)),
                  ],
                ),
              ),
            if (railShown) ...[
              ChatSplitter(
                width: clampedRailWidth,
                minWidth: kHongguoSeriesRailMin,
                maxWidth: math.max(kHongguoSeriesRailMin, railMax),
                onResize: ref.read(hongguoSeriesRailWidthProvider.notifier).preview,
                onResizeEnd: (value) => unawaited(ref.read(hongguoSeriesRailWidthProvider.notifier).set(value)),
                onReset: () =>
                    unawaited(ref.read(hongguoSeriesRailWidthProvider.notifier).set(kHongguoSeriesRailDefault)),
                label: t.hongguo.episodes,
              ),
              SizedBox(
                width: clampedRailWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s8, DsSpace.s8, DsSpace.s8, 0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${t.hongguo.episodes} · ${t.hongguo.allEpisodesCount(count: detail.episodes.length)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: DsTheme.of(context).typography.caption
                                  .copyWith(color: DsTheme.colorsOf(context).textMuted),
                            ),
                          ),
                          DsTooltip(
                            message: t.common.previewCollapseList,
                            excludeFromSemantics: true,
                            child: DsButton.icon(
                              variant: DsButtonVariant.ghost,
                              size: DsSize.sm,
                              focusNode: _railCloseFocus,
                              semanticExpanded: true,
                              onPressed: () => setRailOpen(false),
                              icon: const DsIcon(DsIcons.panelRightClose),
                              semanticLabel: t.common.previewCollapseList,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: detail.episodes.isEmpty
                          ? const SizedBox.shrink()
                          : HongguoEpisodeList(
                              detail: detail,
                              current: resumeTarget?.episode,
                              currentIsPlaying: false,
                              onOpen: openEpisodeFromShelf,
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// The blurred cover under a deep scrim, one still filter — never a
/// per-frame one — so the page reads as the picture's own room.
final class _SeriesBackdrop extends StatelessWidget {
  const _SeriesBackdrop({required this.cover, required this.child});

  final String cover;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (cover.isNotEmpty)
          ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: DsImage(
              image: hongguoCoverImage(cover),
              width: double.infinity,
              height: double.infinity,
              fallback: const CoverFallback(title: ''),
            ),
          ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [OnVideoColors.scrim, OnVideoColors.scrimDeep],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// The score over the reviews: the number and a bar filled to it, read only —
/// the platform takes no rating from here.
final class _RatingBar extends StatelessWidget {
  const _RatingBar({required this.rating});

  final double rating;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final label = t.hongguo.rating(score: rating.toStringAsFixed(1));
    return Row(
      spacing: DsSpace.s12,
      children: [
        Text(label, style: theme.typography.bodyStrong.copyWith(color: colors.accentText)),
        Expanded(
          child: DsProgressBar(value: (rating / 10).clamp(0.0, 1.0), semanticLabel: label),
        ),
      ],
    );
  }
}

/// The detail failure pane: error + primary retry + quiet back to module.
final class _DetailFailure extends StatelessWidget {
  const _DetailFailure({required this.error, required this.onRetry, required this.onBack});

  final String error;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(DsSpace.s24),
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.cloudOff),
          title: Text(t.hongguo.loadFailed),
          description: Text(error),
          actions: [
            DsButton(variant: DsButtonVariant.primary, onPressed: onRetry, child: Text(t.common.retry)),
            DsButton(variant: DsButtonVariant.secondary, onPressed: onBack, child: Text(t.common.back)),
          ],
        ),
      ),
    );
  }
}

/// Waiting silhouette matching the hero's compact/wide shapes (no narrow
/// right-column tower on phones).
final class _SeriesSkeleton extends StatelessWidget {
  const _SeriesSkeleton();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 640;
        final posterW = narrow ? 82.0 : 144.0;
        return SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            PageLayoutScope.insetOf(context),
            DsSpace.s16,
            PageLayoutScope.insetOf(context),
            DsSpace.s16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s16,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: DsSpace.s12,
                children: [
                  DsSkeleton.block(width: posterW, height: posterW * 4 / 3),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: DsSpace.s8,
                      children: [
                        DsSkeleton(width: 180, height: 22, strong: true),
                        DsSkeleton(width: 120, height: 14),
                        DsSkeleton(width: 160, height: 14),
                      ],
                    ),
                  ),
                ],
              ),
              if (narrow) ...[
                const DsSkeleton.block(width: double.infinity, height: 40),
                const Row(
                  spacing: DsSpace.s8,
                  children: [DsSkeleton(width: 110, height: 32), DsSkeleton(width: 96, height: 32)],
                ),
              ],
              const DsDivider(),
              Wrap(
                spacing: DsSpace.s8,
                runSpacing: DsSpace.s8,
                children: [for (var i = 0; i < 20; i++) const DsSkeleton.block(width: 44, height: 44)],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The detail hero:
/// - `areaWidth >= 640`: fixed 3:4 poster (`clamp(areaWidth*0.2, 116, 168)`)
///   beside the info column;
/// - `areaWidth < 640`: compact top row (76–88px poster + title 2 lines + status
///   + score/heat) then full-width primary CTA, secondary actions row, tags and
///   3-line intro — never a 164px narrow tower with dead space below poster;
/// - score shown ONCE (info stats row), stats only non-empty values with icons,
///   poster stamp carries status (`完结`/`连载`) instead of a duplicate score.
final class HongguoSeriesHead extends ConsumerStatefulWidget {
  const HongguoSeriesHead({
    required this.detail,
    required this.seriesId,
    required this.resumeTarget,
    required this.onPlayEpisode,
    super.key,
  });

  final HongguoSeriesDetail detail;
  final String seriesId;
  final HongguoResumeTarget? resumeTarget;
  final void Function(HongguoEpisode episode, double? resumeSeconds) onPlayEpisode;

  @override
  ConsumerState<HongguoSeriesHead> createState() => _HongguoSeriesHeadState();
}

final class _HongguoSeriesHeadState extends ConsumerState<HongguoSeriesHead> {
  bool _introExpanded = false;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final detail = widget.detail;
    final meta = detail.meta;
    final target = widget.resumeTarget;
    final hasEpisode = detail.episodes.isNotEmpty;
    final tv = ref.watch(adaptiveDeviceProvider.select((d) => d.isTv));
    final favored = ref.watch(hongguoLibraryProvider.select<bool>((library) => library.isFavorite(meta.seriesId)));
    final fallback = CoverFallback(title: meta.title, padding: const EdgeInsets.all(DsSpace.s8));
    final statusTag = meta.statusText.isNotEmpty ? meta.statusText : (meta.finished ? t.hongguo.finished : '');
    final statusLine = [
      if (meta.episodeCount > 0) t.hongguo.allEpisodesCount(count: meta.episodeCount),
      if (meta.statusText.isNotEmpty) meta.statusText,
    ].join(' · ');

    // The three figures the official card counts — score, heat, saves — each
    // only when the platform sent one; plays and likes ride under them.
    final columns = <({String value, String label})>[
      if (meta.rating > 0) (value: meta.rating.toStringAsFixed(1), label: t.hongguo.statRating),
      if (meta.hot.isNotEmpty) (value: meta.hot, label: t.hongguo.statHot),
      if (meta.followedCount > 0)
        (value: AudienceFormat.format(meta.followedCount), label: t.hongguo.detailCollectCount),
    ];
    final aside = [
      if (meta.playCount > 0) '${AudienceFormat.format(meta.playCount)} ${t.hongguo.plays}',
      if (meta.likeCount > 0) '${AudienceFormat.format(meta.likeCount)} ${t.hongguo.likes}',
    ].join(' · ');
    // The other seasons the platform labels under this series: a tap opens
    // that season's own page.
    final seasons = ref
        .watch(hongguoRelatedFamilyProvider(widget.seriesId))
        .items
        .where((work) => work.season.isNotEmpty)
        .toList();

    final snapshot = HongguoSeries(
      seriesId: meta.seriesId,
      title: meta.title,
      cover: meta.cover,
      intro: meta.intro,
      episodeCount: meta.episodeCount > 0 ? meta.episodeCount : detail.episodes.length,
    );

    final primaryLabel = target != null
        ? t.hongguo.continueEpisodeNumber(index: target.episode.index)
        : t.hongguo.playFirstEpisodeNow(index: hasEpisode ? detail.episodes.first.index : 1);

    void playPrimary() {
      if (!hasEpisode) return;
      final chosen = target?.episode ?? detail.episodes.first;
      widget.onPlayEpisode(chosen, target?.positionSeconds);
    }

    final primaryButton = DsButton(
      variant: DsButtonVariant.primary,
      size: DsSize.lg,
      autofocus: tv,
      leading: const DsIcon(DsIcons.play, size: 16),
      onPressed: hasEpisode ? playPrimary : null,
      child: Text(primaryLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
    );

    final secondaryWrap = Wrap(
      spacing: DsSpace.s8,
      runSpacing: DsSpace.s8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (target != null && hasEpisode)
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.md,
            leading: const DsIcon(DsIcons.rotateCcw, size: 16),
            onPressed: () => widget.onPlayEpisode(target.episode, 0),
            child: Text(t.hongguo.watchFromStartThis),
          ),
        DsButton(
          variant: DsButtonVariant.secondary,
          size: DsSize.md,
          leading: DsIcon(DsIcons.heart, size: 16, fill: favored, color: favored ? colors.danger.fill : null),
          onPressed: () {
            final added = ref.read(hongguoLibraryProvider.notifier).toggleFavorite(snapshot);
            showDsToast(context: context, title: added ? t.hongguo.favoriteToggleOn : t.hongguo.favoriteToggleOff);
          },
          child: Text(favored ? t.hongguo.favorited : t.hongguo.favorite),
        ),
      ],
    );

    Widget posterBox(double posterW) {
      return SizedBox(
        width: posterW,
        child: AspectRatio(
          aspectRatio: 3 / 4,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(theme.radii.card),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (meta.cover.isEmpty)
                  fallback
                else
                  DsImage(
                    image: hongguoCoverImage(meta.cover),
                    width: posterW,
                    height: posterW * 4 / 3,
                    semanticLabel: meta.title,
                    fallback: fallback,
                  ),
                if (statusTag.isNotEmpty)
                  PositionedDirectional(
                    top: DsSpace.s6,
                    start: DsSpace.s6,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: posterW - DsSpace.s12),
                      child: DsBadge(
                        label: Text(statusTag, maxLines: 1, overflow: TextOverflow.ellipsis),
                        dot: false,
                        style: DsBadgeStyle(
                          background: OnVideoColors.coverMark,
                          foreground: OnVideoColors.foreground,
                          borderRadius: BorderRadius.circular(6),
                          textStyle: theme.typography.caption.copyWith(fontSize: 11),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    final statColumns = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DsSpace.s4,
      children: [
        if (columns.isNotEmpty)
          Wrap(
            spacing: DsSpace.s16,
            runSpacing: DsSpace.s4,
            children: [
              for (final column in columns)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: DsSpace.s4,
                  children: [
                    Text(
                      column.value,
                      maxLines: 1,
                      style: theme.typography.numeric(theme.typography.bodyStrong.copyWith(color: colors.accentText)),
                    ),
                    Text(column.label, style: theme.typography.caption.copyWith(color: colors.textMuted)),
                  ],
                ),
            ],
          ),
        if (aside.isNotEmpty)
          Text(
            aside,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.caption.copyWith(color: colors.textMuted),
          ),
      ],
    );
    final seasonsWrap = seasons.isEmpty
        ? const SizedBox.shrink()
        : Wrap(
            spacing: DsSpace.s6,
            runSpacing: DsSpace.s6,
            children: [
              for (final work in seasons)
                DsChip(
                  label: Text(work.season, maxLines: 1, overflow: TextOverflow.ellipsis),
                  selected: work.series.seriesId == meta.seriesId,
                  onChanged: (_) {
                    if (hongguoSeriesOpenable(work.series)) {
                      unawaited(context.push(RouteNames.hongguoSeriesFor(work.series.seriesId)));
                    }
                  },
                ),
            ],
          );

    final tagsWrap = (meta.rankLabel.isEmpty && meta.categories.isEmpty)
        ? const SizedBox.shrink()
        : Wrap(
            spacing: DsSpace.s6,
            runSpacing: DsSpace.s6,
            children: [
              if (meta.rankLabel.isNotEmpty)
                DsBadge(
                  label: Text(meta.rankLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
                  status: DsStatus.warning,
                ),
              for (final category in meta.categories)
                DsBadge(label: Text(category, maxLines: 1, overflow: TextOverflow.ellipsis), dot: false),
            ],
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(theme.radii.card),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(theme.radii.card),
          border: Border.all(color: colors.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(DsSpace.s16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final areaWidth = constraints.maxWidth.isFinite ? constraints.maxWidth : 360.0;
              if (areaWidth >= 640) {
                final posterW = (areaWidth * 0.2).clamp(116.0, 168.0);
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s20,
                  children: [
                    posterBox(posterW),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: DsSpace.s8,
                        children: [
                          seasonsWrap,
                          Text(
                            meta.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.title.copyWith(color: colors.text),
                          ),
                          if (statusLine.isNotEmpty)
                            Text(
                              statusLine,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.caption.copyWith(color: colors.textMuted),
                            ),
                          statColumns,
                          Wrap(spacing: DsSpace.s8, runSpacing: DsSpace.s8, children: [primaryButton]),
                          secondaryWrap,
                          tagsWrap,
                          if (meta.intro.isNotEmpty) _intro(meta.intro),
                        ],
                      ),
                    ),
                  ],
                );
              }
              // Compact phone width: small poster + compact facts on top,
              // then full-width CTA and actions below — zero tall empty gap.
              final posterW = (areaWidth * 0.23).clamp(76.0, 88.0);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsSpace.s12,
                children: [
                  seasonsWrap,
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: DsSpace.s12,
                    children: [
                      posterBox(posterW),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: DsSpace.s6,
                          children: [
                            Text(
                              meta.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.title.copyWith(color: colors.text, fontSize: 20),
                            ),
                            if (statusLine.isNotEmpty)
                              Text(
                                statusLine,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.typography.caption.copyWith(color: colors.textMuted),
                              ),
                            statColumns,
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(width: double.infinity, child: primaryButton),
                  secondaryWrap,
                  tagsWrap,
                  if (meta.intro.isNotEmpty) _intro(meta.intro),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _intro(String text) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final style = theme.typography.body.copyWith(color: colors.textMuted);
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          maxLines: 3,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth.isFinite ? constraints.maxWidth : 300);
        final overflows = painter.didExceedMaxLines;
        painter.dispose();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: DsSpace.s4,
          children: [
            Text(
              text,
              maxLines: _introExpanded ? null : 3,
              overflow: _introExpanded ? null : TextOverflow.ellipsis,
              style: style,
            ),
            if (overflows)
              DsLink(
                label: _introExpanded ? context.t.hongguo.collapse : context.t.hongguo.expand,
                onPressed: () => setState(() => _introExpanded = !_introExpanded),
              ),
          ],
        );
      },
    );
  }
}
