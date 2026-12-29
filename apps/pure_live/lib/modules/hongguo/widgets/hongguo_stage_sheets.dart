import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pure_live/features/settings/playback/playback/playback_settings_providers.dart'
    show PlaybackFit, fitLabels;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/hongguo/danmaku/hongguo_danmaku.dart' show hongguoDanmakuSettingsProvider;
import 'package:pure_live/modules/hongguo/downloads/hongguo_downloads.dart'
    show HongguoDownloadEnqueue, hongguoDownloadQualityProvider, hongguoDownloadsProvider;
import 'package:pure_live/modules/hongguo/models/hongguo_models.dart' show HongguoEpisode, HongguoSeriesDetail;
import 'package:pure_live/modules/hongguo/official/hongguo_official.dart' show kHongguoSite;
import 'package:pure_live/modules/hongguo/pages/hongguo_settings_pane.dart' show HongguoDanmakuPane;
import 'package:pure_live/modules/hongguo/settings/hongguo_home_prefs.dart'
    show hongguoDefaultSpeedProvider, kHongguoSpeedChoices;
import 'package:pure_live/modules/hongguo/settings/hongguo_session_prefs.dart' show hongguoAutoPlayNextProvider;
import 'package:pure_live/modules/hongguo/settings/hongguo_settings.dart'
    show HongguoQualityChoice, hongguoSettingsProvider;
import 'package:pure_live/modules/hongguo/widgets/hongguo_comment_panel.dart' show HongguoCommentPanel;
import 'package:pure_live/modules/hongguo/widgets/hongguo_episode_shelf.dart' show HongguoEpisodeShelf;
import 'package:pure_live/modules/hongguo/widgets/hongguo_widgets.dart' show shareHongguoSeries;
import 'package:pure_live/shared/network/failure_text.dart' show downloadFailureText;
import 'package:pure_live/shared/player/control_bar/player_rate_label.dart' show playerRateLabel;
import 'package:pure_live/shared/player/overlay/player_more_container.dart'
    show PlayerMoreHues, PlayerMoreTile, PlayerMoreTiles;
import 'package:pure_live/shared/share/app_share.dart' show copyText;
import 'package:pure_live/shared/widgets/app_panel.dart';

/// What a sleep pick says: zero and zero turns the timer off, minutes above
/// zero stop after them, episodes above zero stop once they have ended.
typedef HongguoSleepPick = ({int minutes, int episodes});

/// Everything a stage sheet needs about the drama on the picture, handed by
/// the surface that plays it in one object rather than a dozen parameters.
final class HongguoStageContext {
  const HongguoStageContext({
    required this.seriesId,
    required this.title,
    required this.detail,
    required this.episode,
    required this.speed,
    required this.onSpeed,
    required this.onPlayEpisode,
    required this.onOpenDetail,
    this.fit,
    this.onFit,
    this.sleepLabel,
    this.onPickSleep,
    this.onDismiss,
  });

  final String seriesId;
  final String title;
  final HongguoSeriesDetail? detail;

  /// The episode on the picture; null before one is resolved.
  final HongguoEpisode? episode;

  /// The pace the picture runs at now.
  final double speed;

  /// Sets the pace.
  final ValueChanged<double> onSpeed;

  /// Puts another episode of the drama on the picture.
  final void Function(HongguoEpisode episode) onPlayEpisode;

  /// Opens the drama's details page.
  final VoidCallback onOpenDetail;

  /// The fit the picture was given this session; null while the surface
  /// follows the frame's own shape.
  final PlaybackFit? fit;

  /// Gives the picture a fit for this session; null clears it.
  final ValueChanged<PlaybackFit?>? onFit;

  /// The sleep timer's own words; null where the surface keeps no timer.
  final String? sleepLabel;

  /// Sets the surface's sleep timer.
  final ValueChanged<HongguoSleepPick>? onPickSleep;

  /// 不感兴趣: puts the drama away from the feed. Null where the surface has
  /// no feed to put it away from.
  final VoidCallback? onDismiss;
}

/// One dark panel for the stage's sheets — the picture's own ink whatever the
/// app's theme says, the way the official app's sheets read over the drama.
Widget _stagePanel(Widget panel, DsThemeData dark) => DsTheme(data: dark, child: panel);

DsThemeData _darkOf(BuildContext context) => DsTheme.of(context).copyWith(brightness: Brightness.dark);

Future<void> _show(BuildContext context, Widget Function(BuildContext context) panel, {List<double>? detents}) {
  final dark = _darkOf(context);
  return showAppPanel<void>(
    context: context,
    detents: detents,
    builder: (context) => _stagePanel(panel(context), dark),
  );
}

// ---------------------------------------------------------------------------
// More
// ---------------------------------------------------------------------------

/// The ⋮ sheet — the official app's: the share row, the pace and the
/// rendition as inline chips, then the switches and the quieter doors.
Future<void> showHongguoMoreSheet(BuildContext context, HongguoStageContext stage) => _show(
  context,
  (context) => AppPanel(
    title: Text(stage.title, maxLines: 1, overflow: TextOverflow.ellipsis),
    child: _MoreSheet(stage: stage),
  ),
  detents: const [0.62, 0.95],
);

final class _MoreSheet extends ConsumerStatefulWidget {
  const _MoreSheet({required this.stage});

  final HongguoStageContext stage;

  @override
  ConsumerState<_MoreSheet> createState() => _MoreSheetState();
}

final class _MoreSheetState extends ConsumerState<_MoreSheet> {
  late double _speed = widget.stage.speed;

  void _pick(double? speed) {
    if (speed == null) return;
    setState(() => _speed = speed);
    widget.stage.onSpeed(speed);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final stage = widget.stage;
    final quality = ref.watch(hongguoSettingsProvider).quality;
    final autoNext = ref.watch(hongguoAutoPlayNextProvider);
    final danmaku = ref.watch(hongguoDanmakuSettingsProvider).enabled;
    final detail = stage.detail;
    final episode = stage.episode;
    final fit = stage.fit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        // The share row: where the link goes, and the two downloads.
        PlayerMoreTiles(
          perRow: 4,
          tiles: [
            PlayerMoreTile(
              icon: DsIcons.share,
              label: t.hongguo.share,
              color: PlayerMoreHues.share,
              onTap: () => unawaited(shareHongguoSeries(context, title: stage.title, seriesId: stage.seriesId)),
            ),
            PlayerMoreTile(
              icon: DsIcons.copyLink,
              label: t.hongguo.cardCopyLink,
              color: PlayerMoreHues.copyLink,
              onTap: () =>
                  unawaited(copyText(context, '$kHongguoSite/detail?series_id=${Uri.encodeComponent(stage.seriesId)}')),
            ),
            if (detail != null && episode != null)
              PlayerMoreTile(
                icon: DsIcons.download,
                label: t.hongguo.feedDownloadEpisode,
                color: PlayerMoreHues.download,
                onTap: () => unawaited(_enqueue(context, detail, [episode])),
              ),
            if (detail != null)
              PlayerMoreTile(
                icon: DsIcons.layers,
                label: t.hongguo.feedDownloadSeries,
                color: PlayerMoreHues.watchLater,
                onTap: () => unawaited(_enqueue(context, detail, detail.episodes)),
              ),
          ],
        ),
        DsListSection(
          children: [
            _ChipRow(
              icon: DsIcons.timer,
              label: t.player.speed,
              value: _speed,
              options: [
                for (final choice in kHongguoSpeedChoices.reversed)
                  DsChipOption(value: choice, label: Text(playerRateLabel(choice))),
              ],
              onChanged: _pick,
              semanticLabel: t.player.speed,
            ),
            _ChipRow<HongguoQualityChoice>(
              icon: DsIcons.hd,
              label: t.player.quality,
              // 自动最佳 is 1080P in practice; the chip says the tier.
              value: quality == HongguoQualityChoice.best ? HongguoQualityChoice.p1080 : quality,
              options: [
                for (final choice in const [
                  HongguoQualityChoice.p1080,
                  HongguoQualityChoice.p720,
                  HongguoQualityChoice.p540,
                  HongguoQualityChoice.p480,
                  HongguoQualityChoice.p360,
                ])
                  DsChipOption(value: choice, label: Text(choice.label(t))),
              ],
              onChanged: (choice) {
                if (choice != null) unawaited(ref.read(hongguoSettingsProvider.notifier).setQuality(choice));
              },
              semanticLabel: t.player.quality,
            ),
            DsListRow(
              leading: const DsIcon(DsIcons.repeat),
              title: Text(t.hongguo.autoPlayNextLabel),
              trailing: DsSwitch(
                semanticLabel: t.hongguo.autoPlayNextLabel,
                value: autoNext,
                onChanged: (value) => unawaited(ref.read(hongguoAutoPlayNextProvider.notifier).set(value: value)),
              ),
            ),
            DsListRow(
              leading: const DsIcon(DsIcons.messageCircle),
              title: Text(t.hongguo.danmaku),
              trailing: DsSwitch(
                semanticLabel: t.hongguo.danmaku,
                value: danmaku,
                onChanged: (value) =>
                    unawaited(ref.read(hongguoDanmakuSettingsProvider.notifier).setEnabled(value: value)),
              ),
            ),
            DsListRow(
              leading: const DsIcon(DsIcons.slidersHorizontal),
              title: Text(t.hongguo.feedDanmakuSettingsTitle),
              showChevron: true,
              onPressed: () => _openOver(
                context,
                (context) => _show(
                  context,
                  (context) =>
                      AppPanel(title: Text(t.hongguo.feedDanmakuSettingsTitle), child: const HongguoDanmakuPane()),
                ),
              ),
            ),
            if (stage.onFit case final onFit?)
              DsListRow(
                leading: const DsIcon(DsIcons.proportions),
                title: Text(t.hongguo.feedFitTitle),
                detail: fit == null ? null : Text(_fitLabel(t, fit)),
                showChevron: true,
                onPressed: () =>
                    _openOver(context, (context) => showHongguoFitSheet(context, value: fit, onChanged: onFit)),
              ),
            if (stage.sleepLabel case final sleepLabel?)
              DsListRow(
                leading: const DsIcon(DsIcons.timerOff),
                title: Text(t.hongguo.sleep),
                detail: Text(sleepLabel),
                showChevron: true,
                onPressed: () =>
                    _openOver(context, (context) => showHongguoSleepSheet(context, onPick: stage.onPickSleep)),
              ),
            DsListRow(
              leading: const DsIcon(DsIcons.clapperboard),
              title: Text(t.hongguo.feedDetailPage),
              showChevron: true,
              onPressed: () => _openOver(context, (_) async => stage.onOpenDetail()),
            ),
            if (stage.onDismiss case final onDismiss?)
              DsListRow(
                leading: const DsIcon(DsIcons.thumbsDown),
                title: Text(t.hongguo.feedDislike),
                destructive: true,
                onPressed: () => _openOver(context, (_) async => onDismiss()),
              ),
          ],
        ),
      ],
    );
  }
}

/// Closes the sheet standing over [context] and opens the next one over the
/// page — two sheets never stack.
Future<void> _openOver(BuildContext context, Future<void> Function(BuildContext pageContext) open) async {
  Navigator.of(context, rootNavigator: true).pop();
  await Future<void>.delayed(const Duration(milliseconds: 80));
  if (!context.mounted) return;
  await open(context);
}

String _fitLabel(Translations t, PlaybackFit fit) {
  final labels = fitLabels(t);
  final index = PlaybackFit.values.indexOf(fit);
  return index < 0 || index >= labels.length ? '' : labels[index];
}

/// One setting as a row of chips under its own name — the official app's
/// 当前倍速 and 清晰度 rows.
final class _ChipRow<T> extends StatelessWidget {
  const _ChipRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    required this.semanticLabel,
  });

  final DsIconData icon;
  final String label;
  final T value;
  final List<DsChipOption<T>> options;
  final ValueChanged<T?> onChanged;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DsSpace.s16, vertical: DsSpace.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DsSpace.s8,
        children: [
          Row(
            spacing: DsSpace.s8,
            children: [
              DsIcon(icon, size: theme.sizes.iconSm),
              Text(label, style: theme.typography.body),
            ],
          ),
          DsChoiceChips<T>(value: value, semanticLabel: semanticLabel, options: options, onChanged: onChanged),
        ],
      ),
    );
  }
}

Future<void> _enqueue(BuildContext context, HongguoSeriesDetail detail, List<HongguoEpisode> episodes) async {
  final t = context.t;
  final queue = ProviderScope.containerOf(context, listen: false).read(hongguoDownloadsProvider.notifier);
  final maxHeight = ProviderScope.containerOf(context, listen: false).read(hongguoDownloadQualityProvider).maxHeight;
  var queued = 0;
  for (final episode in episodes) {
    if (!context.mounted) return;
    final position = detail.episodes.indexWhere((entry) => entry.vid == episode.vid);
    final result = await queue.download(
      vid: episode.vid,
      seriesId: detail.meta.seriesId,
      title: detail.meta.title,
      part: episode.title.isEmpty ? t.hongguo.episodeLabel(index: episode.index) : episode.title,
      index: episode.index > 0 ? episode.index : position + 1,
      parts: detail.episodes.isEmpty ? 1 : detail.episodes.length,
      maxHeight: maxHeight,
      cover: detail.meta.cover,
    );
    if (!context.mounted) return;
    if (result.outcome == HongguoDownloadEnqueue.queued) queued++;
    if (result.outcome == HongguoDownloadEnqueue.failed) {
      showDsToast(
        context: context,
        title: t.settings.downloadStatusFailed,
        description: downloadFailureText(result.error),
        status: DsStatus.danger,
      );
      return;
    }
  }
  if (!context.mounted) return;
  if (queued > 0) {
    showDsToast(context: context, title: t.settings.downloadQueuedNotice, status: DsStatus.success);
  } else {
    showDsToast(context: context, title: t.hongguo.downloadDuplicate);
  }
}

// ---------------------------------------------------------------------------
// Speed
// ---------------------------------------------------------------------------

/// The pace list — the official app's: fastest first, the current one
/// ticked, the default below.
Future<void> showHongguoSpeedSheet(BuildContext context, HongguoStageContext stage) => _show(
  context,
  (context) => AppPanel(
    title: Text(context.t.player.speed),
    child: _SpeedSheet(stage: stage),
  ),
);

final class _SpeedSheet extends ConsumerWidget {
  const _SpeedSheet({required this.stage});

  final HongguoStageContext stage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final current = stage.speed;
    final fallback = ref.watch(hongguoDefaultSpeedProvider);
    Widget tick(bool on) => SizedBox(
      width: theme.sizes.iconLg,
      child: on ? DsIcon(DsIcons.check, size: theme.sizes.iconSm, color: colors.accentText) : null,
    );
    return DsListSection(
      children: [
        for (final choice in kHongguoSpeedChoices)
          DsListRow(
            leading: tick(choice == current),
            title: Text(
              playerRateLabel(choice),
              style: TextStyle(fontWeight: choice == current ? FontWeight.w600 : null),
            ),
            selected: choice == current,
            onPressed: () {
              Navigator.of(context, rootNavigator: true).pop();
              stage.onSpeed(choice);
            },
          ),
        DsListRow(
          leading: const DsIcon(DsIcons.timer),
          title: Text(t.hongguo.feedSpeedDefaultTitle),
          detail: Text(playerRateLabel(fallback)),
          showChevron: true,
          onPressed: () => unawaited(
            ProviderScope.containerOf(
              context,
              listen: false,
            ).read(hongguoDefaultSpeedProvider.notifier).set(current).then((_) {
              if (context.mounted) showDsToast(context: context, title: t.hongguo.feedSpeedDefaultTitle);
            }),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Episodes
// ---------------------------------------------------------------------------

/// 选集 · 全N集: the episode shelf in a panel — the numbered tiles in their
/// groups, the download pick and the auto-play switch riding with them.
Future<void> showHongguoEpisodeSheet(BuildContext context, HongguoStageContext stage) {
  final detail = stage.detail;
  if (detail == null) return Future.value();
  final t = context.t;
  return _show(
    context,
    (context) => AppPanel(
      title: Text('${t.hongguo.feedSelectEpisodes} · ${t.hongguo.allEpisodesCount(count: detail.episodes.length)}'),
      minChildHeight: 0,
      scrollable: false,
      child: HongguoEpisodeShelf(
        detail: detail,
        current: stage.episode,
        currentIsPlaying: true,
        showDownload: true,
        showAutoPlaySwitch: true,
        onOpen: (episode) {
          Navigator.of(context, rootNavigator: true).pop();
          stage.onPlayEpisode(episode);
        },
      ),
    ),
    detents: const [0.72, 0.96],
  );
}

// ---------------------------------------------------------------------------
// Comments
// ---------------------------------------------------------------------------

/// The comments sheet — the official app's — with the platform's read-only
/// note where its input bar stands.
Future<void> showHongguoCommentsSheet(BuildContext context, HongguoStageContext stage) {
  final detail = stage.detail;
  final episode = stage.episode;
  if (detail == null || episode == null) return Future.value();
  final t = context.t;
  return _show(
    context,
    (context) => AppPanel(
      title: Text(
        '${stage.title} · ${t.hongguo.episodeLabel(index: episode.index)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      minChildHeight: 0,
      scrollable: false,
      footer: Padding(
        padding: const EdgeInsets.symmetric(horizontal: DsSpace.s16, vertical: DsSpace.s8),
        child: Text(
          t.hongguo.reviewsReadonlyNote,
          style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textMuted),
        ),
      ),
      child: HongguoCommentPanel(
        seriesId: detail.meta.seriesId,
        episodeVid: episode.vid,
        episodes: detail.episodes,
        showTitle: false,
      ),
    ),
    detents: const [0.72, 0.96],
  );
}

// ---------------------------------------------------------------------------
// Sleep
// ---------------------------------------------------------------------------

/// 定时关闭: off, the quarter-hours, or the end of this episode.
Future<void> showHongguoSleepSheet(BuildContext context, {required ValueChanged<HongguoSleepPick>? onPick}) {
  final t = context.t;
  Future<void> show(BuildContext context) => _show(
    context,
    (context) => AppPanel(
      title: Text(t.hongguo.sleep),
      child: DsListSection(
        children: [
          DsListRow(
            leading: const DsIcon(DsIcons.timerOff),
            title: Text(t.hongguo.sleepOff),
            onPressed: () => _pick(context, onPick, (minutes: 0, episodes: 0)),
          ),
          for (final minutes in const [15, 30, 60, 90])
            DsListRow(
              leading: const DsIcon(DsIcons.timer),
              title: Text(t.hongguo.sleepAfter(minutes: minutes)),
              onPressed: () => _pick(context, onPick, (minutes: minutes, episodes: 0)),
            ),
          DsListRow(
            leading: const DsIcon(DsIcons.listVideo),
            title: Text(t.hongguo.sleepEpisodes(count: 1)),
            onPressed: () => _pick(context, onPick, (minutes: 0, episodes: 1)),
          ),
        ],
      ),
    ),
  );
  return show(context);
}

void _pick(BuildContext context, ValueChanged<HongguoSleepPick>? onPick, HongguoSleepPick pick) {
  Navigator.of(context, rootNavigator: true).pop();
  onPick?.call(pick);
}

// ---------------------------------------------------------------------------
// Fit
// ---------------------------------------------------------------------------

/// 画幅设置: how the frame meets its box for this session.
Future<void> showHongguoFitSheet(
  BuildContext context, {
  required PlaybackFit? value,
  required ValueChanged<PlaybackFit?> onChanged,
}) {
  final t = context.t;
  final labels = fitLabels(t);
  const fits = PlaybackFit.values;
  return _show(
    context,
    (context) => AppPanel(
      title: Text(t.hongguo.feedFitTitle),
      child: Padding(
        padding: const EdgeInsets.all(DsSpace.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: DsSpace.s12,
          children: [
            DsChoiceChips<PlaybackFit?>(
              value: value,
              semanticLabel: t.hongguo.feedFitTitle,
              options: [
                for (final (index, fit) in fits.indexed)
                  DsChipOption(value: fit, label: Text(index < labels.length ? labels[index] : fit.name)),
              ],
              onChanged: (fit) {
                Navigator.of(context, rootNavigator: true).pop();
                onChanged(fit);
              },
            ),
          ],
        ),
      ),
    ),
  );
}
