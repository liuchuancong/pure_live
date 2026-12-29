import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pure_live/app/navigation/shell_navigation.dart' show openModuleLanding, pushFromOverlay;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/hongguo/account/hongguo_account_state.dart'
    show HongguoReservationsState, hongguoAccountProvider, hongguoReservationsProvider;
import 'package:pure_live/modules/hongguo/client/hongguo_client.dart' show hongguoFailureText;
import 'package:pure_live/modules/hongguo/covers/hongguo_covers.dart' show hongguoCoverImage;
import 'package:pure_live/modules/hongguo/models/hongguo_models.dart' show HongguoSeries;
import 'package:pure_live/modules/hongguo/official/hongguo_related.dart' show HongguoRelatedWork;
import 'package:pure_live/modules/hongguo/settings/hongguo_session_prefs.dart' show hongguoSubmittedReservationsProvider;
import 'package:pure_live/modules/hongguo/social/hongguo_social.dart' show hongguoRelatedClientProvider;
import 'package:pure_live/shared/enums/app_module.dart' show AppModule;
import 'package:pure_live/shared/enums/navigation_item.dart' show NavigationItem;
import 'package:pure_live/shared/widgets/app_dialog.dart' show showAppConfirm;
import 'package:pure_live/shared/widgets/app_panel.dart' show AppPanel, showAppPanel;
import 'package:pure_live/shared/widgets/cover_fallback.dart' show CoverFallback;

bool _numericSeriesId(String id) => RegExp(r'^[0-9]{1,19}$').hasMatch(id);

/// Whether the read-back reservation list already confirms [seriesId].
bool hongguoReservationConfirmed(HongguoReservationsState state, String seriesId) {
  for (final row in state.upcoming) {
    if (row.series.seriesId == seriesId) return true;
  }
  for (final row in state.online) {
    if (row.series.seriesId == seriesId) return true;
  }
  return false;
}

/// Runs the honest reserve flow:
/// 1. Requires a real numeric series id and a signed-in account (otherwise
///    offers a route to sign in, never a silent dead tap);
/// 2. Posts `reserve(op_type: 1)` single-flight — no cancel endpoint exists,
///    so this never offers a cancel and never claims list confirmation early;
/// 3. Re-reads the account reservation list and only calls it「已预约」when
///    the read-back list actually contains the series; otherwise keeps the
///   「已提交预约，待列表确认」pending wording.
Future<bool> reserveHongguoSeriesItem(
  BuildContext context,
  WidgetRef ref, {
  required String seriesId,
  required String title,
  required String cover,
  String intro = '',
  int episodeCount = 0,
}) async {
  final t = context.t;
  if (!_numericSeriesId(seriesId)) {
    showDsToast(context: context, title: t.hongguo.reserveFailed, status: DsStatus.danger);
    return false;
  }
  final container = ProviderScope.containerOf(context, listen: false);
  if (hongguoReservationConfirmed(container.read(hongguoReservationsProvider), seriesId)) return true;
  final submitted = container.read(hongguoSubmittedReservationsProvider.notifier);
  if (container.read(hongguoSubmittedReservationsProvider).contains(seriesId) || submitted.isInFlight(seriesId)) {
    showDsToast(context: context, title: t.hongguo.reserveSubmittedPending);
    return false;
  }
  if (!container.read(hongguoAccountProvider).signedIn) {
    final goLogin = await showAppConfirm(
      context: context,
      title: t.hongguo.reserveLoginRequired,
      description: t.hongguo.accountSignInDesc,
      confirmLabel: t.hongguo.reserveLoginAction,
      cancelLabel: t.common.cancel,
    );
    if (!goLogin || !context.mounted) return false;
    openModuleLanding(context, ref, module: AppModule.hongguo, item: NavigationItem.hongguoAccount);
    return false;
  }

  submitted.begin(seriesId);
  final credentials = container.read(hongguoAccountProvider).credentials!;
  final work = HongguoRelatedWork(
    series: HongguoSeries(
      seriesId: seriesId,
      title: title,
      cover: cover,
      intro: intro,
      episodeCount: episodeCount,
    ),
    season: '',
    upcoming: true,
  );
  try {
    await container.read(hongguoRelatedClientProvider).reserve(credentials, work);
  } on Object catch (error) {
    submitted.endFlight(seriesId);
    if (context.mounted) {
      showDsToast(
        context: context,
        title: t.hongguo.reserveFailed,
        description: hongguoFailureText(error),
        status: DsStatus.danger,
      );
    }
    return false;
  }
  if (!context.mounted) {
    submitted.endFlight(seriesId);
    return false;
  }
  submitted.markPosted(seriesId);
  // Read the shelf back before saying 已预约.
  await container.read(hongguoReservationsProvider.notifier).refresh();
  if (!context.mounted) return false;
  final after = container.read(hongguoReservationsProvider);
  final confirmed = after.error == null && hongguoReservationConfirmed(after, seriesId);
  showDsToast(
    context: context,
    title: confirmed ? t.hongguo.reserved : t.hongguo.reserveSubmittedPending,
    status: confirmed ? DsStatus.success : DsStatus.neutral,
  );
  return confirmed;
}

/// A single-action reserve control: verb button「预约」while unreserved, a
/// pending status badge「已提交预约，待列表确认」after POST before read-back
/// confirmation, and「已预约」only when confirmed in the list. Never a cancel.
final class HongguoReserveButton extends ConsumerWidget {
  const HongguoReserveButton({
    required this.seriesId,
    required this.title,
    required this.cover,
    this.intro = '',
    this.episodeCount = 0,
    super.key,
  });

  final String seriesId;
  final String title;
  final String cover;
  final String intro;
  final int episodeCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final confirmed = ref.watch(hongguoReservationsProvider.select((s) => hongguoReservationConfirmed(s, seriesId)));
    final pending = ref.watch(hongguoSubmittedReservationsProvider.select((s) => s.contains(seriesId)));
    if (confirmed) {
      return DsBadge(label: Text(t.hongguo.reserved), status: DsStatus.success);
    }
    if (pending) {
      return DsBadge(label: Text(t.hongguo.reserveSubmittedPending), status: DsStatus.warning);
    }
    return DsButton(
      variant: DsButtonVariant.secondary,
      size: DsSize.sm,
      leading: const DsIcon(DsIcons.bell, size: 14),
      onPressed: () => unawaited(
        reserveHongguoSeriesItem(
          context,
          ref,
          seriesId: seriesId,
          title: title,
          cover: cover,
          intro: intro,
          episodeCount: episodeCount,
        ),
      ),
      child: Text(t.hongguo.relatedReserve),
    );
  }
}

/// Opens the reservation preview panel: renders only fields the list item
/// itself carries (cover via `hongguoCoverImage`, title, intro, real
/// `publishText` and status) and NEVER calls numeric `detail` for a
/// `reservation:` fake id. Numeric online items get a detail button via
/// `pushFromOverlay` (closes the panel before pushing).
Future<void> showHongguoReservationPreview(
  BuildContext context, {
  required String title,
  required String cover,
  String intro = '',
  String publishText = '',
  int episodeCount = 0,
  bool online = false,
  String seriesId = '',
  bool reservable = false,
}) {
  final t = context.t;
  final numeric = RegExp(r'^[0-9]{1,30}$').hasMatch(seriesId);
  return showAppPanel<void>(
    context: context,
    builder: (panelContext) {
      final theme = DsTheme.of(panelContext);
      final colors = DsTheme.colorsOf(panelContext);
      return AppPanel(
        title: Text(title),
        minChildHeight: 0,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s12,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: DsSpace.s12,
              children: [
                SizedBox(
                  width: 88,
                  height: 88 * 4 / 3,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(theme.radii.card),
                    child: cover.isEmpty
                        ? CoverFallback(title: title)
                        : DsImage(
                            image: hongguoCoverImage(cover),
                            width: 88,
                            height: 88 * 4 / 3,
                            semanticLabel: title,
                            fallback: CoverFallback(title: title),
                          ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: DsSpace.s6,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.heading.copyWith(color: colors.text),
                      ),
                      if (episodeCount > 0)
                        Text(
                          t.hongguo.allEpisodesCount(count: episodeCount),
                          maxLines: 1,
                          style: theme.typography.caption.copyWith(color: colors.textMuted),
                        ),
                      Text(
                        online ? t.hongguo.reservationsOnline : t.hongguo.reservationsUpcoming,
                        maxLines: 1,
                        style: theme.typography.caption.copyWith(color: colors.textMuted),
                      ),
                      if (publishText.isNotEmpty)
                        Text(
                          publishText,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.caption.copyWith(color: colors.accentText),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (intro.isNotEmpty)
              Text(intro, style: theme.typography.body.copyWith(color: colors.textMuted)),
            Wrap(
              spacing: DsSpace.s8,
              runSpacing: DsSpace.s8,
              children: [
                if (reservable && numeric)
                  HongguoReserveButton(
                    seriesId: seriesId,
                    title: title,
                    cover: cover,
                    intro: intro,
                    episodeCount: episodeCount,
                  )
                else if (!online)
                  // Already on the account's reservation list: list-confirmed,
                  // and there is no cancel endpoint so no cancel button.
                  DsBadge(label: Text(t.hongguo.reserved), status: DsStatus.success),
                if (numeric)
                  DsButton(
                    variant: DsButtonVariant.primary,
                    size: DsSize.sm,
                    leading: const DsIcon(DsIcons.listVideo, size: 14),
                    onPressed: () => pushFromOverlay(panelContext, RouteNames.hongguoSeriesFor(seriesId)),
                    child: Text(t.hongguo.openSeriesDetailVerb),
                  ),
              ],
            ),
            if (!numeric)
              Text(
                t.hongguo.reservationAppOnlyNote,
                style: theme.typography.caption.copyWith(color: colors.textMuted),
              ),
          ],
        ),
      );
    },
  );
}
