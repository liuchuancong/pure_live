import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pure_live/features/settings/surface/settings_preview.dart';
import 'package:pure_live/features/settings/surface/settings_widgets.dart' show SettingsConfigRow;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/hongguo/cards/hongguo_card_settings.dart';
import 'package:pure_live/modules/hongguo/models/hongguo_models.dart' show HongguoSeries;
import 'package:pure_live/modules/hongguo/widgets/hongguo_widgets.dart';
import 'package:pure_live/shared/grids/layout_toggle.dart' show LayoutFilterRow;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// The switches for a poster card's fixed design: the original 9 visibility
/// pieces plus the 10th desktop hover-preview switch. When `meta` (the info
/// lines master switch) is off, its four child switches render disabled with
/// the shared hint text rather than toggling invisibly.
final class HongguoCardSettings extends ConsumerWidget {
  const HongguoCardSettings({required this.coverPieces, super.key});

  /// Whether cover-only switches are offered (true for poster cards).
  final bool coverPieces;

  /// The info-line child switches folded away by `meta`.
  static const Set<HongguoCardElement> _metaChildren = {
    HongguoCardElement.category,
    HongguoCardElement.episodes,
    HongguoCardElement.hot,
    HongguoCardElement.score,
  };

  static const Set<HongguoCardElement> _coverOnly = {
    HongguoCardElement.rank,
    HongguoCardElement.coverTags,
    HongguoCardElement.today,
    HongguoCardElement.favorite,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final appearance = ref.watch(hongguoCardSettingsProvider);
    final controller = ref.read(hongguoCardSettingsProvider.notifier);
    final metaOn = appearance.shows(HongguoCardElement.meta);

    void update(HongguoCardElement element, {required bool visible}) =>
        unawaited(controller.setElement(element, visible: visible));

    final rows = <Widget>[
      for (final element in HongguoCardElement.values)
        if (coverPieces || !_coverOnly.contains(element))
          () {
            final enabled = !_metaChildren.contains(element) || metaOn;
            final label = _elementLabel(t, element);
            return SettingsConfigRow(
              leading: DsIcon(_elementIcon(element)),
              title: label,
              description: enabled ? null : t.hongguo.metaChildDisabledHint,
              control: DsSwitch(
                value: appearance.shows(element),
                onChanged: enabled ? (visible) => update(element, visible: visible) : null,
                semanticLabel: label,
              ),
            );
          }(),
      SettingsConfigRow(
        leading: const DsIcon(DsIcons.eye),
        title: t.hongguo.hoverPreviewSwitch,
        description: t.hongguo.hoverPreviewSwitchDesc,
        control: DsSwitch(
          value: appearance.hoverPreview,
          onChanged: (value) => unawaited(controller.setHoverPreview(value: value)),
          semanticLabel: t.hongguo.hoverPreviewSwitch,
        ),
      ),
    ];
    return DsListSection(header: Text(t.settings.hongguoCardVisibleContent), children: rows);
  }
}

/// Opens the poster card's sample full-window and alone.
Future<void> showHongguoCardPreview(BuildContext context) {
  return Navigator.of(
    context,
    rootNavigator: true,
  ).push(DsPageRoute<void>(fullscreenDialog: true, builder: (context) => const HongguoCardPreviewPage()));
}

/// The card preview: real `HongguoSeriesCard` widgets at 140px and 164px side
/// by side plus a real `HongguoSeriesRow` below, drawn on a vertical 3:4
/// vector poster (never a 16:9 banner cropped into a 3:4 frame and never an
/// offline-broken external image URL). Sample fields default to what a normal
/// listing sends, with a switch for board-only fields labelled as such.
final class HongguoCardPreviewPage extends ConsumerStatefulWidget {
  const HongguoCardPreviewPage({super.key});

  @override
  ConsumerState<HongguoCardPreviewPage> createState() => _HongguoCardPreviewPageState();
}

final class _HongguoCardPreviewPageState extends ConsumerState<HongguoCardPreviewPage> {
  bool _rankSample = false;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final metaOn = ref.watch(hongguoCardSettingsProvider.select((v) => v.shows(HongguoCardElement.meta)));
    final series = _sampleSeries(t, rankFields: _rankSample);
    return SettingsPreviewPage(
      icon: DsIcons.idCard,
      title: t.settings.hongguoCardPreview,
      barTrailing: DsTooltip(
        message: t.settings.hongguoCardResetCurrent,
        excludeFromSemantics: true,
        child: DsButton.icon(
          variant: DsButtonVariant.ghost,
          icon: const DsIcon(DsIcons.rotateCcw),
          semanticLabel: t.settings.hongguoCardResetCurrent,
          onPressed: () => unawaited(_confirmReset(context)),
        ),
      ),
      stageColor: colors.canvas,
      stage: LayoutBuilder(
        builder: (context, constraints) {
          final rowWidth = math.max<double>(120, math.min<double>(constraints.maxWidth - 32, 520));
          return SingleChildScrollView(
            padding: const EdgeInsets.all(DsSpace.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s16,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: DsSpace.s6,
                  children: [
                    Row(
                      spacing: DsSpace.s8,
                      children: [
                        Expanded(
                          child: Text(
                            t.hongguo.cardSampleRankMode,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.bodyStrong.copyWith(color: colors.text),
                          ),
                        ),
                        DsSwitch(
                          value: _rankSample,
                          semanticLabel: t.hongguo.cardSampleRankMode,
                          onChanged: (value) => setState(() => _rankSample = value),
                        ),
                      ],
                    ),
                    // Exactly one caption line — never a four-line banner.
                    Text(
                      _rankSample ? t.hongguo.cardSampleRankCaption : t.hongguo.cardSamplePlainCaption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                    ),
                  ],
                ),
                Wrap(
                  spacing: DsSpace.s16,
                  runSpacing: DsSpace.s16,
                  children: [
                    for (final width in const <double>[140, 164])
                      SizedBox(
                        width: width,
                        height: hongguoSeriesTileHeightOf(context, width, meta: metaOn),
                        child: HongguoSeriesCard(
                          series: series,
                          posterWidget: _SampleVerticalPoster(title: series.title),
                          favorited: true,
                          favoritable: true,
                        ),
                      ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: DsSpace.s8,
                  children: [
                    Text(
                      t.common.layoutList,
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                    ),
                    SizedBox(
                      width: rowWidth,
                      height: hongguoSeriesRowExtentOf(context),
                      child: HongguoSeriesRow(
                        series: series,
                        posterWidget: _SampleVerticalPoster(title: series.title),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
      settings: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s12,
        children: [
          DsListSection(
            header: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: DsSpace.s4,
              children: [
                Text(t.common.layoutName),
                Text(
                  t.hongguo.globalLayoutPrefCaption,
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
              ],
            ),
            children: const [LayoutFilterRow()],
          ),
          const HongguoCardSettings(coverPieces: true),
        ],
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final t = context.t;
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(t.settings.hongguoCardResetConfirmTitle),
        description: Text(t.settings.hongguoCardResetConfirmBody),
        style: const DsDialogStyle(width: 420),
        actions: [
          DsButton(
            variant: DsButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(t.common.cancel),
          ),
          DsButton(
            variant: DsButtonVariant.danger,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(t.settings.hongguoCardResetCurrent),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false) || !mounted) return;
    await ref.read(hongguoCardSettingsProvider.notifier).reset();
    if (!mounted) return;
    showDsToast(context: this.context, title: t.hongguo.resetDefaultsDone, status: DsStatus.success);
  }
}

/// Honest sample fields: normal list fields by default; board-only fields
/// (`score`, `rank`, `coverTags`, heat, follower figure) only behind the
/// explicit board-field switch. `today` stays false because no endpoint sends
/// it — it is never fabricated even for the sample.
HongguoSeries _sampleSeries(Translations t, {required bool rankFields}) => HongguoSeries(
  seriesId: 'preview',
  title: t.settings.hongguoCardPreviewTitle,
  episodeCount: 80,
  score: rankFields ? '8.6' : '',
  intro: t.settings.hongguoCardPreviewIntro,
  category: t.settings.hongguoCardPreviewCategory,
  hot: rankFields ? t.settings.hongguoCardPreviewHot : '',
  favoriteText: rankFields ? t.settings.hongguoCardPreviewHot : '',
  coverTags: rankFields ? [t.settings.hongguoCardPreviewTag] : const [],
  rank: rankFields ? 2 : null,
);

DsIconData _elementIcon(HongguoCardElement element) => switch (element) {
  HongguoCardElement.rank => DsIcons.trophy,
  HongguoCardElement.coverTags => DsIcons.badge,
  HongguoCardElement.today => DsIcons.calendar,
  HongguoCardElement.score => DsIcons.star,
  HongguoCardElement.episodes => DsIcons.listVideo,
  HongguoCardElement.favorite => DsIcons.heart,
  HongguoCardElement.hot => DsIcons.flame,
  HongguoCardElement.category => DsIcons.tag,
  HongguoCardElement.meta => DsIcons.info,
};

String _elementLabel(Translations t, HongguoCardElement element) => switch (element) {
  HongguoCardElement.rank => t.settings.hongguoCardRank,
  HongguoCardElement.coverTags => t.settings.hongguoCardTags,
  HongguoCardElement.today => t.settings.hongguoCardToday,
  HongguoCardElement.score => t.settings.hongguoCardScore,
  HongguoCardElement.episodes => t.settings.hongguoCardEpisodes,
  HongguoCardElement.favorite => t.settings.hongguoCardFavorite,
  HongguoCardElement.hot => t.settings.hongguoCardHot,
  HongguoCardElement.category => t.settings.hongguoCardCategory,
  HongguoCardElement.meta => t.settings.hongguoCardMeta,
};

/// A self-contained vertical 3:4 illustration used as sample poster artwork:
/// dusk sky gradient, moon and layered mountain silhouettes — a real vertical
/// poster composition at any resolution, with zero bundled asset changes.
final class _SampleVerticalPoster extends StatelessWidget {
  const _SampleVerticalPoster({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const CustomPaint(painter: _PosterArtPainter()),
        PositionedDirectional(
          bottom: 8,
          start: 8,
          end: 8,
          child: IgnorePointer(
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: OnVideoColors.foreground,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.25,
                shadows: [Shadow(color: Color(0x88000000), blurRadius: 6)],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

final class _PosterArtPainter extends CustomPainter {
  const _PosterArtPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final sky = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF223056), Color(0xFF5E4B8B), Color(0xFFD9836B)],
      ).createShader(rect);
    canvas.drawRect(rect, sky);

    // Moon glow and moon disc.
    final moonCenter = Offset(size.width * 0.68, size.height * 0.27);
    canvas
      ..drawCircle(moonCenter, size.width * 0.2, Paint()..color = const Color(0x22FFF2D6))
      ..drawCircle(moonCenter, size.width * 0.12, Paint()..color = const Color(0xFFFFF1D0));

    Path ridge(double baseY, List<double> peaks) {
      final path = Path()
        ..moveTo(0, size.height)
        ..lineTo(0, baseY);
      for (var i = 0; i < peaks.length; i++) {
        final x = size.width * (i / (peaks.length - 1));
        path.lineTo(x, baseY - size.height * peaks[i]);
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      return path;
    }

    canvas
      ..drawPath(ridge(size.height * 0.62, [0.06, 0.14, 0.08, 0.18, 0.09, 0.12, 0.05]), Paint()..color = const Color(0xFF5A4C7E))
      ..drawPath(ridge(size.height * 0.76, [0.1, 0.04, 0.15, 0.07, 0.12, 0.05, 0.09]), Paint()..color = const Color(0xFF38335E))
      ..drawPath(ridge(size.height * 0.9, [0.05, 0.09, 0.03, 0.08, 0.04, 0.07, 0.03]), Paint()..color = const Color(0xFF1D1A36));
  }

  @override
  bool shouldRepaint(covariant _PosterArtPainter oldDelegate) => false;
}
