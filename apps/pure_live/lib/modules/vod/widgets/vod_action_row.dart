/// The video page's action row — the station's own watch page's row carried
/// to the rail: the like, the coin, the save, the share and the 稍后再看,
/// each a glyph and its figure, standing between the rail's head and its
/// tabs. The row reads the archive's actions provider, so every verdict
/// lands here first and stays if the station takes it; the counts are the
/// detail's own figures plus what the viewer did since the page opened.
/// A viewer whose credential cannot write sees the figures and a door to
/// the sign-in instead of verbs the station would refuse.
library;

import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_vod/live_vod.dart' show VodDetail, VodVideo;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/vod/social/vod_archive_actions.dart'
    show VodArchiveActionsState, vodArchiveActionsProvider;
import 'package:pure_live/modules/vod/social/vod_social.dart'
    show vodSignInDoorProvider, vodWatchLaterProvider, vodWriteReadyProvider;
import 'package:pure_live/modules/vod/widgets/vod_app_login_dialog.dart' show showVodSignInPrompt;
import 'package:pure_live/modules/vod/widgets/vod_archive_panels.dart'
    show confirmVodTriple, showVodCoinPanel, showVodFavPicker;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart' show VodStatPill;
import 'package:pure_live/shared/network/failure_text.dart' show vodActionFailureText;
import 'package:pure_live/shared/share/app_share.dart' show shareVideoLink;
import 'package:pure_live/shared/utils/audience_format.dart' show AudienceFormat;

/// The figure a pair shows: the station's count moved by what the viewer
/// did, never below zero. A station that gave no count says nothing until
/// the viewer's own write is the count.
String _figure(int? base, int delta) {
  final total = math.max(0, (base ?? 0) + delta);
  return base == null && delta == 0 ? '' : AudienceFormat.format(total);
}

/// The archive's web page, the link every share carries; [part] appends the
/// `?p=` selector from the second part on — the first part's page needs no
/// selector, and the station's own share leaves it off, so the link a
/// viewer pastes opens as pasted.
String vodArchiveLink(String bvid, {int? part}) {
  if (bvid.isEmpty) return '';
  return part != null && part > 1
      ? 'https://www.bilibili.com/video/$bvid?p=$part'
      : 'https://www.bilibili.com/video/$bvid';
}

/// Draws the row for [detail]; [onWritten] runs each time a verdict write
/// finishes, so the page can re-read the archive's figures.
final class VodActionRow extends ConsumerWidget {
  /// The row over [detail].
  const VodActionRow({required this.detail, this.part, this.onWritten, super.key});

  /// The width under which only the glyphs stay.
  static const double kIconOnlyBelow = 320;

  /// The text scale over which only the glyphs stay.
  static const double kIconOnlyFromScale = 1.3;

  final VodDetail detail;

  /// The currently playing 1-based part, carried on the share link.
  final int? part;

  /// Runs after a like, coin, save or 三连 finished — landed or refused.
  final VoidCallback? onWritten;

  /// Opens the sign-in door for a viewer whose credential cannot write.
  Future<void> _askSignIn(BuildContext context) => showVodSignInPrompt(context);

  Future<void> _toggleLike(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(vodArchiveActionsProvider(detail.aid).notifier).toggleLike();
    } on Object catch (error) {
      if (!context.mounted) return;
      showDsToast(context: context, title: vodActionFailureText(error), status: DsStatus.danger);
    }
  }

  /// The station's 稍后再看 list: an archive it holds is taken off, one it
  /// does not hold is put on — the station's refusal reads as its own word.
  Future<void> _toggleWatchLater(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final list = ref.read(vodWatchLaterProvider).value ?? const <VodVideo>[];
    final held = list.where((video) => video.bvid == detail.bvid).firstOrNull;
    final bool landed;
    if (held == null) {
      landed = await ref.read(vodWatchLaterProvider.notifier).add(detail);
    } else {
      landed = await ref.read(vodWatchLaterProvider.notifier).remove(held);
    }
    if (!context.mounted) return;
    showDsToast(
      context: context,
      title: held == null
          ? (landed ? t.vod.toViewAddAdded : t.vod.toViewAddFailed)
          : (landed ? t.vod.toViewRemoveDone : t.vod.toViewRemoveFailed),
      status: landed ? DsStatus.success : DsStatus.danger,
    );
  }

  Future<void> _share(BuildContext context, WidgetRef ref) async {
    final link = vodArchiveLink(detail.bvid, part: part);
    // Report the share to the station BEFORE the copy / system share sheet,
    // while the share intent is still the viewer's own tap.
    if (ref.read(vodWriteReadyProvider)) {
      await ref.read(vodArchiveActionsProvider(detail.aid).notifier).reportShare();
    }
    if (!context.mounted) return;
    await shareVideoLink(context, detail.title, link);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final detail = this.detail;
    final writable = ref.watch(vodWriteReadyProvider);
    final door = ref.watch(vodSignInDoorProvider);
    final actions = ref.watch(vodArchiveActionsProvider(detail.aid));
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    // A write finishing is the page's cue to re-read the figures, whatever
    // the panel that ran it.
    ref.listen<VodArchiveActionsState>(vodArchiveActionsProvider(detail.aid), (previous, next) {
      if (previous?.busy == true && !next.busy) onWritten?.call();
    });
    return LayoutBuilder(
      builder: (context, constraints) {
        final iconOnly = constraints.maxWidth < kIconOnlyBelow || scale >= kIconOnlyFromScale;
        return SingleChildScrollView(
          // Five pairs at a large text scale run past the narrowest rail;
          // the row walks sideways rather than clipping its last door.
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsetsDirectional.symmetric(vertical: DsSpace.s4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s4,
            children: [
              // The pair's own padding is the first glyph's inset from the
              // row's edge: 4 + 8 keeps the glyph on the tab labels' line.
              const SizedBox(width: DsSpace.s4),
              DsTooltip(
                message: t.vod.tripleHint,
                excludeFromSemantics: true,
                child: VodStatPill(
                  icon: DsIcons.thumbsUp,
                  label: t.vod.likes,
                  value: _figure(detail.likeCount, actions.likeDelta),
                  iconOnly: iconOnly,
                  active: actions.liked == true,
                  onPressed: writable || !door
                      ? () => unawaited(_toggleLike(context, ref))
                      : () => unawaited(_askSignIn(context)),
                  onLongPress: writable ? () => unawaited(confirmVodTriple(context, ref, aid: detail.aid)) : null,
                ),
              ),
              VodStatPill(
                icon: DsIcons.coins,
                label: t.vod.coins,
                value: _figure(detail.coinCount, actions.coinDelta),
                iconOnly: iconOnly,
                active: actions.coined > 0,
                onPressed: writable || !door
                    ? () => unawaited(showVodCoinPanel(context, aid: detail.aid))
                    : () => unawaited(_askSignIn(context)),
              ),
              VodStatPill(
                icon: DsIcons.star,
                label: t.vod.favorites,
                value: _figure(detail.favoriteCount, actions.favouriteDelta),
                iconOnly: iconOnly,
                active: actions.favoured == true,
                onPressed: writable || !door
                    ? () => unawaited(showVodFavPicker(context, aid: detail.aid))
                    : () => unawaited(_askSignIn(context)),
              ),
              VodStatPill(
                icon: DsIcons.share2,
                label: t.vod.share,
                value: _figure(detail.shareCount, actions.shareDelta),
                iconOnly: iconOnly,
                onPressed: detail.bvid.isEmpty ? null : () => unawaited(_share(context, ref)),
              ),
              Consumer(
                builder: (context, ref, _) {
                  final held = (ref.watch(vodWatchLaterProvider).value ?? const <VodVideo>[]).any(
                    (video) => video.bvid == detail.bvid,
                  );
                  return VodStatPill(
                    icon: DsIcons.clock3,
                    label: t.vod.toViewAdd,
                    value: held ? t.vod.inWatchLater : t.vod.toViewAdd,
                    iconOnly: iconOnly,
                    active: held,
                    onPressed: writable || !door
                        ? () => unawaited(_toggleWatchLater(context, ref))
                        : () => unawaited(_askSignIn(context)),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
