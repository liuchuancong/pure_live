import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pure_live/app/navigation/shell_navigation.dart' show pushFromOverlay;
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/hongguo/account/hongguo_account_state.dart'
    show hongguoAccountHistoryProvider, hongguoAccountProvider;
import 'package:pure_live/modules/hongguo/client/hongguo_client.dart' show hongguoClientProvider, hongguoFailureText;
import 'package:pure_live/modules/hongguo/downloads/hongguo_downloads.dart'
    show HongguoDownloadEnqueue, hongguoDownloadQualityProvider, hongguoDownloadsProvider;
import 'package:pure_live/modules/hongguo/library/hongguo_library.dart'
    show HongguoWatchProgress, hongguoLibraryProvider;
import 'package:pure_live/modules/hongguo/library/hongguo_resume.dart'
    show HongguoResumeTarget, hongguoCloudProgressOf, resolveHongguoResume;
import 'package:pure_live/modules/hongguo/models/hongguo_models.dart' show HongguoSeries, HongguoSeriesDetail;
import 'package:pure_live/modules/hongguo/official/hongguo_official.dart' show kHongguoSite;
import 'package:pure_live/modules/hongguo/widgets/hongguo_widgets.dart' show HongguoTvKeyScope;
import 'package:pure_live/shared/network/failure_text.dart' show downloadFailureText;

/// Whether a listing's row opens a detail page at all: `reservation:` ids are
/// reservation records, not published series ids, and must never be sent to
/// `detail` or pushed to the player.
bool hongguoSeriesOpenable(HongguoSeries series) =>
    series.seriesId.isNotEmpty && RegExp(r'^[0-9]{1,30}$').hasMatch(series.seriesId);

final class _HongguoMenuScope extends InheritedWidget {
  const _HongguoMenuScope({required this.toggle, required super.child});

  final VoidCallback toggle;

  @override
  bool updateShouldNotify(_HongguoMenuScope oldWidget) => oldWidget.toggle != toggle;
}

/// The series card/row context menu:
/// - desktop/touch: right-click and long-press (without a competing `DsTooltip`);
/// - TV: a visible 40x40 `⋮` button (or a row's own `⋮` via [openMenu]);
/// - shared pure menu list so `onOpen == null` never concatenates broken items
///   and menu items never use a crossed-out heart to mean a state.
final class HongguoCardMenu extends ConsumerStatefulWidget {
  const HongguoCardMenu({
    required this.series,
    required this.child,
    this.onOpen,
    this.items = const [],
    this.localFavorite = true,
    this.playable = true,
    this.openMenuLabel,
    this.showOverlayMenuButton = true,
    this.menuEndInset = DsSpace.s6,
    super.key,
  });

  /// The series shown.
  final HongguoSeries series;

  /// The card or row content this menu wraps.
  final Widget child;

  /// Opens the series (or preview panel); null means no detail open verb.
  final VoidCallback? onOpen;

  /// Page-specific menu items appended after a divider.
  final List<Widget> items;

  /// Whether the local shelf's favorite verb belongs in the default items
  /// (false on account-favorites shelves, where the page supplies the cloud
  /// remove verb instead so a cloud card's menu never silently toggles local).
  final bool localFavorite;

  /// Whether direct play and single-episode download verbs apply (false for
  /// unpublished reservation rows that have nothing to stream yet).
  final bool playable;

  /// Overrides the label of the `onOpen` menu item.
  final String? openMenuLabel;

  /// Whether TV draws its floating top-end `⋮` button over the card. Rows
  /// pass false and place their own `⋮` in `trailing` via [openMenu].
  final bool showOverlayMenuButton;

  /// End inset of the floating TV `⋮` button.
  final double menuEndInset;

  /// Opens the enclosing card's menu from a descendant `⋮` button; pass the
  /// button's own `BuildContext` (inside a `Builder`), never a page context
  /// above `HongguoCardMenu`.
  static bool openMenu(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<_HongguoMenuScope>();
    if (scope == null) return false;
    scope.toggle();
    return true;
  }

  @override
  ConsumerState<HongguoCardMenu> createState() => _HongguoCardMenuState();
}

final class _HongguoCardMenuState extends ConsumerState<HongguoCardMenu> {
  final DsOverlayController _anchorController = DsOverlayController();

  @override
  void dispose() {
    _anchorController.dispose();
    super.dispose();
  }

  void _toggleMenu() {
    if (mounted) _anchorController.toggle();
  }

  List<Widget> _cleanItems(List<Widget> raw) {
    final out = <Widget>[];
    for (final item in raw) {
      if (item is DsMenuDivider) {
        if (out.isEmpty || out.last is DsMenuDivider) continue;
      }
      out.add(item);
    }
    if (out.isNotEmpty && out.last is DsMenuDivider) out.removeLast();
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final tv = ref.watch(adaptiveDeviceProvider.select((d) => d.isTv));
    final series = widget.series;
    final openable = widget.onOpen != null && hongguoSeriesOpenable(series);
    final signedIn = ref.watch(hongguoAccountProvider.select((s) => s.signedIn));
    final (:seen, :favored) = openable
        ? ref.watch(
            hongguoLibraryProvider.select(
              (library) => (seen: library.progressOf(series.seriesId), favored: library.isFavorite(series.seriesId)),
            ),
          )
        : (seen: null, favored: false);
    final cloud = openable && signedIn
        ? ref.watch(
            hongguoAccountHistoryProvider.select((s) => hongguoCloudProgressOf(s.items, series.seriesId)),
          )
        : null;
    final resume = openable ? resolveHongguoResume(local: seen, cloud: cloud) : null;

    final raw = <Widget>[
      if (widget.onOpen != null)
        DsMenuItem(
          leading: const DsIcon(DsIcons.listVideo),
          label: Text(widget.openMenuLabel ?? t.hongguo.cardOpenSeries),
          onPressed: widget.onOpen,
        ),
      if (openable && widget.playable)
        DsMenuItem(
          leading: const DsIcon(DsIcons.play),
          label: Text(resume != null && resume.positionSeconds > 1 ? t.hongguo.continueWatching : t.player.play),
          onPressed: () => _play(resume),
        ),
      if (openable && widget.localFavorite)
        DsMenuItem(
          leading: DsIcon(DsIcons.heart, fill: favored),
          label: Text(favored ? t.hongguo.unfavorite : t.hongguo.favorite),
          onPressed: () => _toggleFavorite(context),
        ),
      if (openable && widget.playable)
        DsMenuItem(
          leading: const DsIcon(DsIcons.download),
          label: Text(
            seen != null && !seen.completed && seen.episodeIndex > 0
                ? t.hongguo.downloadEpisodeLastSeen(index: seen.episodeIndex)
                : t.hongguo.downloadEpisodeFirst,
          ),
          onPressed: () => unawaited(_startDownload(context, ref, seen)),
        ),
      if (openable)
        DsMenuItem(
          leading: const DsIcon(DsIcons.link),
          label: Text(t.hongguo.cardCopyLink),
          onPressed: () => unawaited(_copyLink(context)),
        ),
    ];
    final extra = widget.onOpen != null ? widget.items : const <Widget>[];
    final menu = _cleanItems([...raw, if (raw.isNotEmpty && extra.isNotEmpty) const DsMenuDivider(), ...extra]);
    if (menu.isEmpty) return widget.child;

    final scoped = _HongguoMenuScope(toggle: _toggleMenu, child: widget.child);
    final anchored = DsMenuAnchor(
      controller: _anchorController,
      items: menu,
      align: DsAlign.end,
      semanticLabel: t.common.more,
      child: scoped,
    );
    if (!tv) {
      return DsContextMenuRegion(semanticLabel: t.common.more, items: menu, child: anchored);
    }
    if (!widget.showOverlayMenuButton) return anchored;
    return HongguoTvKeyScope(
      child: Stack(
        children: [
          anchored,
          PositionedDirectional(
            top: DsSpace.s6,
            end: widget.menuEndInset,
            child: _TvMenuDisc(onPressed: _anchorController.toggle),
          ),
        ],
      ),
    );
  }

  void _play(HongguoResumeTarget? resume) {
    final series = widget.series;
    final vid = resume?.episode.vid ?? '';
    final index = resume?.episode.index ?? 0;
    pushFromOverlay(
      context,
      RouteNames.hongguoPlayerFor(
        series.seriesId,
        vid: vid.isEmpty ? null : vid,
        resumeSeconds: resume != null && resume.positionSeconds > 0 ? resume.positionSeconds : null,
        index: index > 0 ? index : null,
      ),
    );
  }

  void _toggleFavorite(BuildContext context) {
    final added = ref.read(hongguoLibraryProvider.notifier).toggleFavorite(widget.series);
    showDsToast(context: context, title: added ? context.t.hongguo.favoriteToggleOn : context.t.hongguo.favoriteToggleOff);
  }

  Future<void> _copyLink(BuildContext context) async {
    try {
      await Clipboard.setData(
        ClipboardData(text: '$kHongguoSite/detail?series_id=${Uri.encodeComponent(widget.series.seriesId)}'),
      );
    } on Object {
      if (context.mounted) {
        showDsToast(context: context, title: context.t.common.copyFailed, status: DsStatus.danger);
      }
      return;
    }
    if (!context.mounted) return;
    showDsToast(context: context, title: context.t.hongguo.shareCopied);
  }

  Future<void> _startDownload(BuildContext context, WidgetRef ref, HongguoWatchProgress? seen) async {
    final t = context.t;
    final downloads = ref.read(hongguoDownloadsProvider.notifier);
    final maxHeight = ref.read(hongguoDownloadQualityProvider).maxHeight;
    final HongguoSeriesDetail detail;
    try {
      detail = await ref.read(hongguoClientProvider).detail(widget.series.seriesId);
    } on Object catch (error) {
      if (!context.mounted) return;
      showDsToast(
        context: context,
        title: t.settings.downloadStatusFailed,
        description: hongguoFailureText(error),
        status: DsStatus.danger,
      );
      return;
    }
    final episodes = detail.episodes;
    if (episodes.isEmpty) {
      if (!context.mounted) return;
      showDsToast(context: context, title: t.hongguo.cardNoEpisodes, status: DsStatus.danger);
      return;
    }
    final resumeVid = seen != null && !seen.completed ? seen.episodeVid : '';
    final position = episodes.indexWhere((episode) => episode.vid == resumeVid);
    final chosen = position < 0 ? episodes.first : episodes[position];
    final result = await downloads.download(
      vid: chosen.vid,
      seriesId: widget.series.seriesId,
      title: detail.meta.title.isEmpty ? widget.series.title : detail.meta.title,
      part: chosen.title.isEmpty ? t.hongguo.episodeLabel(index: chosen.index) : chosen.title,
      index: chosen.index > 0 ? chosen.index : position + 1,
      parts: episodes.length,
      maxHeight: maxHeight,
      cover: detail.meta.cover.isEmpty ? widget.series.cover : detail.meta.cover,
    );
    if (!context.mounted) return;
    switch (result.outcome) {
      case HongguoDownloadEnqueue.queued:
        showDsToast(context: context, title: t.settings.downloadQueuedNotice, status: DsStatus.success);
      case HongguoDownloadEnqueue.duplicate:
        showDsToast(context: context, title: t.hongguo.downloadDuplicate);
      case HongguoDownloadEnqueue.failed:
        final reason = downloadFailureText(result.error);
        final spoken = reason.isNotEmpty && reason != result.error?.trim();
        showDsToast(
          context: context,
          title: t.settings.downloadStatusFailed,
          description: spoken ? reason : null,
          status: DsStatus.danger,
        );
    }
  }
}

/// The visible 40x40 TV `⋮` disc: a real focusable pressable on a subtle
/// plate so a remote's focus ring reads on any poster.
final class _TvMenuDisc extends StatelessWidget {
  const _TvMenuDisc({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    return DsPressable(
      semanticLabel: context.t.common.more,
      onPressed: onPressed,
      builder: (context, states, _) {
        final focused = states.contains(WidgetState.focused);
        final hovered = states.contains(WidgetState.hovered);
        return Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: focused || hovered ? colors.surface : colors.surface.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: focused ? colors.accent : colors.border, width: focused ? 2 : 1),
          ),
          child: DsIcon(DsIcons.ellipsisVertical, size: 18, color: colors.text),
        );
      },
    );
  }
}
