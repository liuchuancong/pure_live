import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/hongguo/account/hongguo_account_state.dart' show hongguoReservationsProvider;
import 'package:pure_live/modules/hongguo/cards/hongguo_card_settings.dart' show hongguoCardSettingsProvider;
import 'package:pure_live/modules/hongguo/models/hongguo_models.dart' show HongguoSeries;
import 'package:pure_live/modules/hongguo/settings/hongguo_session_prefs.dart' show hongguoSubmittedReservationsProvider;
import 'package:pure_live/modules/hongguo/social/hongguo_social_families.dart' show hongguoRelatedFamilyProvider;
import 'package:pure_live/modules/hongguo/widgets/hongguo_card_menu.dart' show HongguoCardMenu;
import 'package:pure_live/modules/hongguo/widgets/hongguo_reservation_preview.dart';
import 'package:pure_live/modules/hongguo/widgets/hongguo_widgets.dart' show HongguoSeriesCard, HongguoShelf;

/// A series' related works shelf: cached per `seriesId` (A -> B -> A never
/// clears or flashes), shows every item (horizontal scroll / 查看全部 grid),
/// and gives every card a real `onOpen` plus context menu (and TV `⋮`).
///
/// Live works open their detail page; upcoming works open the reservation
/// preview panel with the real `reserve` verb and never call `detail` on an
/// unpublished entry.
final class HongguoRelatedSection extends ConsumerWidget {
  const HongguoRelatedSection({required this.seriesId, super.key});

  final String seriesId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final state = ref.watch(hongguoRelatedFamilyProvider(seriesId));
    final previewOn = ref.watch(hongguoCardSettingsProvider.select((v) => v.hoverPreview));
    final reservations = ref.watch(hongguoReservationsProvider);
    final pendingIds = ref.watch(hongguoSubmittedReservationsProvider);

    final seriesList = <HongguoSeries>[
      for (final work in state.items)
        work.series.copyWith(
          hot: [
            if (work.season.isNotEmpty) work.season,
            if (work.upcoming) t.hongguo.reservationsUpcoming else work.series.hot,
          ].where((s) => s.isNotEmpty).join(' · '),
        ),
    ];
    final workBySeries = {for (var i = 0; i < state.items.length; i++) seriesList[i]: state.items[i]};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        if (state.error != null && state.items.isNotEmpty)
          Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(
                child: Text(
                  state.error!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
              ),
              DsButton(
                size: DsSize.sm,
                variant: DsButtonVariant.ghost,
                onPressed: () => unawaited(ref.read(hongguoRelatedFamilyProvider(seriesId).notifier).retry()),
                child: Text(t.common.retry),
              ),
            ],
          ),
        HongguoShelf(
          title: t.hongguo.related,
          items: seriesList,
          loading: state.loading,
          error: state.error,
          onRetry: () => unawaited(ref.read(hongguoRelatedFamilyProvider(seriesId).notifier).retry()),
          cardBuilder: (context, series) {
            final work = workBySeries[series];
            if (work == null) return HongguoSeriesCard(series: series);
            if (!work.upcoming) {
              void open() => unawaited(context.push(RouteNames.hongguoSeriesFor(work.series.seriesId)));
              return HongguoCardMenu(
                series: series,
                onOpen: open,
                child: HongguoSeriesCard(series: series, onOpen: open, preview: previewOn),
              );
            }
            void openPreview() => unawaited(
              showHongguoReservationPreview(
                context,
                title: work.series.title,
                cover: work.series.cover,
                intro: work.series.intro,
                episodeCount: work.series.episodeCount,
                seriesId: work.series.seriesId,
                reservable: true,
              ),
            );
            final id = work.series.seriesId;
            final confirmed = hongguoReservationConfirmed(reservations, id);
            final pending = pendingIds.contains(id);
            return HongguoCardMenu(
              series: series,
              onOpen: openPreview,
              openMenuLabel: t.hongguo.reservationPreviewOpen,
              items: [
                DsMenuItem(
                  leading: const DsIcon(DsIcons.bell),
                  label: Text(
                    confirmed
                        ? t.hongguo.reserved
                        : pending
                        ? t.hongguo.reserveSubmittedPending
                        : t.hongguo.relatedReserve,
                  ),
                  onPressed: confirmed || pending
                      ? null
                      : () => unawaited(
                          reserveHongguoSeriesItem(
                            context,
                            ref,
                            seriesId: id,
                            title: work.series.title,
                            cover: work.series.cover,
                            intro: work.series.intro,
                            episodeCount: work.series.episodeCount,
                          ),
                        ),
                ),
              ],
              child: HongguoSeriesCard(series: series, onOpen: openPreview),
            );
          },
        ),
        if (!state.loading && state.items.isEmpty && state.error == null)
          Text(t.hongguo.relatedNone, style: theme.typography.caption.copyWith(color: colors.textMuted)),
      ],
    );
  }
}
