/// The archive's details panel — the live room's details sheet read on the
/// video page: the maker's card as the hero (their avatar, their figures,
/// the follow verb), the archive's own facts under it, and the prose the
/// source serves. Hosted by the app panel like the room's sheet is — a side
/// panel where the window is wide, a bottom sheet where it is not.
library;

import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_vod/live_vod.dart' show BilibiliVodInteractions, VodDetail;

import 'package:pure_live/app/app.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider, vodUploaderCardProvider;
import 'package:pure_live/modules/vod/social/vod_social.dart' show vodWriteReadyProvider;
import 'package:pure_live/modules/vod/social/vod_view_extras.dart' show vodOnlineCountProvider;
import 'package:pure_live/modules/vod/widgets/vod_action_row.dart' show vodArchiveLink;
import 'package:pure_live/modules/vod/widgets/vod_follow_button.dart' show VodFollowButton;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart' show vodDateText, vodDurationText;
import 'package:pure_live/shared/images/app_image_cache.dart' show cachedImage;
import 'package:pure_live/shared/share/app_share.dart' show copyText, shareVideoLink;
import 'package:pure_live/shared/utils/audience_format.dart' show AudienceFormat;
import 'package:pure_live/shared/utils/avatar_initials.dart' show avatarInitials;
import 'package:pure_live/shared/widgets/app_panel.dart' show AppPanel, showAppPanel;

// The follow verbs live with the button that wears them; the panel keeps
// handing them out to the pages that already import them from here.
export 'package:pure_live/modules/vod/widgets/vod_follow_button.dart' show toggleUploaderFollow, toggleUploaderFollowOf;

/// Opens the archive's details panel.
Future<void> showVodDetails(BuildContext context, VodDetail detail, {int? cid, int? part}) {
  return showAppPanel<void>(
    context: context,
    routeSettings: const RouteSettings(name: '/vod/details'),
    builder: (sheetContext) => AppPanel(
      title: Text(sheetContext.t.vod.detailsTitle),
      child: VodDetailsPanel(detail: detail, cid: cid, part: part),
    ),
  );
}

/// The archive's details sheet.
final class VodDetailsPanel extends ConsumerWidget {
  /// Draws the panel for [detail], optionally scoped to the playing [cid] and
  /// 1-based [part] for online count and share link.
  const VodDetailsPanel({required this.detail, this.cid, this.part, super.key});

  final VodDetail detail;

  /// The currently playing part's cid, when known.
  final int? cid;

  /// The currently playing 1-based part number, carried on the share link.
  final int? part;

  Future<void> _share(BuildContext context, WidgetRef ref) async {
    final link = vodArchiveLink(detail.bvid, part: part);
    if (ref.read(vodWriteReadyProvider)) {
      try {
        await ref.read(vodClientProvider).reportShare(aid: detail.aid);
      } on Object {
        // A station refusal never blocks the viewer's own share.
      }
    }
    if (!context.mounted) return;
    await shareVideoLink(context, detail.title, link);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final detail = this.detail;
    final mid = detail.uploaderMid ?? 0;
    final uploader = (detail.uploader ?? '').trim();
    // The maker's figures — the followers and the archive count — the same
    // reading the rail's card carries; the identity line stands in until
    // the card answers.
    final card = mid > 0 ? ref.watch(vodUploaderCardProvider(mid)).value : null;
    final figures = [
      if (card?.fans case final fans?) '${AudienceFormat.format(fans)} ${t.vod.fans}',
      if (card?.videoCount case final count?) t.vod.uploaderVideos(count: count),
    ].join(' · ');
    final link = vodArchiveLink(detail.bvid, part: part);
    // The quiet glyph that says "this row copies" before the press does —
    // the room facts list's own hint.
    final copyHint = DsIcon(DsIcons.copy, size: 14, color: colors.textSubtle);
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(theme.radii.card),
        border: Border.all(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The maker as the hero: avatar, name and figures open the UP page;
          // the follow verb keeps its own hit target beside them.
          Row(
            children: [
              Expanded(
                child: DsPressable(
                  semanticLabel: uploader.isEmpty ? t.vod.up : uploader,
                  onPressed: mid > 0 ? () => pushFromOverlay(context, '/vod/u/$mid') : null,
                  builder: (context, _, _) => Container(
                    padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s16, DsSpace.s8, DsSpace.s8, DsSpace.s8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: AlignmentDirectional.topStart,
                        end: AlignmentDirectional.bottomEnd,
                        colors: [colors.accent.withValues(alpha: 0.14), colors.accent.withValues(alpha: 0.02)],
                      ),
                    ),
                    child: Row(
                      spacing: DsSpace.s12,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(shape: BoxShape.circle, color: colors.border),
                          child: DsAvatar(
                            initials: avatarInitials(uploader.isEmpty ? detail.title : uploader),
                            image: detail.uploaderAvatar == null || detail.uploaderAvatar!.isEmpty
                                ? null
                                : cachedImage(detail.uploaderAvatar!, policy: ImageCachePolicies.avatar),
                            size: DsSize.lg,
                            semanticLabel: uploader,
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: DsSpace.s3,
                            children: [
                              Text(
                                uploader.isEmpty ? t.vod.up : uploader,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.typography.bodyStrong.copyWith(color: colors.text),
                              ),
                              Text(
                                figures.isEmpty ? t.vod.up : figures,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.typography.caption.copyWith(color: colors.textMuted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (mid > 0)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: DsSpace.s16),
                  child: VodFollowButton(mid: mid, name: uploader),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s16, DsSpace.s8, DsSpace.s16, DsSpace.s12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s12,
              children: [
                if (detail.title.isNotEmpty)
                  Text(detail.title, style: theme.typography.heading.copyWith(color: colors.text)),
                // What the archive has carried so far, one band — the room
                // sheet's status band's shape with the archive's own figures.
                Wrap(
                  spacing: DsSpace.s12,
                  runSpacing: DsSpace.s6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (detail.playCount case final plays?)
                      _Figure(icon: DsIcons.eye, value: AudienceFormat.format(plays), label: t.vod.views),
                    if (detail.danmakuCount case final count?)
                      _Figure(icon: DsIcons.messageSquare, value: AudienceFormat.format(count), label: t.vod.danmaku),
                    if (detail.duration case final length? when length > Duration.zero)
                      _Figure(
                        icon: DsIcons.clock3,
                        value: vodDurationText(length),
                        label: t.vod.duration,
                      ),
                    // How many the station says are watching right now, in
                    // its own words (`10万+`); a station that would not say
                    // costs the figure alone.
                    if (ref
                            .watch(
                              vodOnlineCountProvider(
                                detail.aid,
                                cid ?? detail.parts.firstOrNull?.cid ?? 0,
                                detail.bvid,
                              ),
                            )
                            .value
                        case final watching?)
                      _Figure(
                        icon: DsIcons.users,
                        value: t.vod.watchingNow(count: watching),
                      ),
                    if (detail.likeCount case final likes?)
                      _Figure(icon: DsIcons.thumbsUp, value: AudienceFormat.format(likes), label: t.vod.likes),
                    if (detail.coinCount case final coins?)
                      _Figure(icon: DsIcons.coins, value: AudienceFormat.format(coins), label: t.vod.coins),
                    if (detail.favoriteCount case final saved?)
                      _Figure(icon: DsIcons.star, value: AudienceFormat.format(saved), label: t.vod.favorites),
                    if (detail.shareCount case final shares?)
                      _Figure(icon: DsIcons.share2, value: AudienceFormat.format(shares), label: t.vod.share),
                    if (detail.replyCount case final replies?)
                      _Figure(
                        icon: DsIcons.messageCircle,
                        value: AudienceFormat.format(replies),
                        label: t.vod.comments,
                      ),
                    // The joint upload's credited members and the honours the
                    // station pins on the archive — the facts the hero line
                    // has no room for.
                    for (final honour in detail.honors) _Figure(icon: DsIcons.award, value: honour),
                    if (detail.publishedAt case final uploaded?)
                      Text(vodDateText(uploaded), style: theme.typography.caption.copyWith(color: colors.textMuted)),
                  ],
                ),
                if (mid > 0 ||
                    link.isNotEmpty ||
                    detail.category.trim().isNotEmpty ||
                    detail.collection != null ||
                    detail.staff.isNotEmpty)
                  DsListRowTheme(
                    data: DsListRowThemeData(style: DsListRow.defaultStyle(theme)),
                    child: DsListSectionTheme(
                      data: DsListSectionThemeData(style: DsListSection.defaultStyle(theme)),
                      child: DsListSection(
                        children: [
                          if (detail.category.trim().isNotEmpty)
                            DsListRow(
                              title: Text(t.vod.regions),
                              description: Text(detail.category.trim(), maxLines: 1, overflow: TextOverflow.ellipsis),
                              leading: const DsIcon(DsIcons.film),
                              trailing: DsIcon(DsIcons.chevronRight, size: 16, color: colors.textSubtle),
                              onPressed: () => pushFromOverlay(
                                context,
                                '${RouteNames.vodSearch}?q=${Uri.encodeComponent(detail.category.trim())}',
                              ),
                            ),
                          if (detail.collection case final collection?)
                            DsListRow(
                              title: Text(collection.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                              description: Text(t.vod.collections),
                              leading: const DsIcon(DsIcons.star),
                              trailing: DsIcon(DsIcons.chevronRight, size: 16, color: colors.textSubtle),
                              onPressed: () => pushFromOverlay(
                                context,
                                '/vod/u/${collection.mid > 0 ? collection.mid : mid}',
                              ),
                            ),
                          if (detail.staff.isNotEmpty)
                            DsListRow(
                              title: Text(
                                detail.staff
                                    .map((s) => s.role.isEmpty ? s.name : '${s.role} ${s.name}')
                                    .join(' · '),
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                              description: Text(t.vod.seasonStaff),
                              leading: const DsIcon(DsIcons.users),
                            ),
                          if (mid > 0)
                            DsListRow(
                              title: Text(t.vod.anchorVideosRow),
                              leading: const DsIcon(DsIcons.film),
                              onPressed: () => pushFromOverlay(context, '/vod/u/$mid'),
                            ),
                          if (link.isNotEmpty)
                            DsListRow(
                              title: Text(t.room.link),
                              leading: const DsIcon(DsIcons.link2),
                              detail: Text(link.replaceFirst('https://', '')),
                              trailing: copyHint,
                              onPressed: () => unawaited(copyText(context, link)),
                            ),
                        ],
                      ),
                    ),
                  ),
                if (detail.description.trim().isNotEmpty)
                  _ProseCard(icon: DsIcons.fileText, label: t.room.introduction, text: detail.description.trim()),
                if (detail.tags.isNotEmpty) _TagsCard(tags: detail.tags),
                const DsDivider(),
                Row(
                  children: [
                    Expanded(
                      child: DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        leading: const DsIcon(DsIcons.share2, size: 16),
                        onPressed: link.isEmpty ? null : () => unawaited(_share(context, ref)),
                        child: Text(t.vod.share),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One figure of the band: its glyph, its count in the numeric voice and
/// the word that names it — or the word alone, for an honour the station
/// pins on the archive.
final class _Figure extends StatelessWidget {
  const _Figure({required this.icon, required this.value, this.label});

  final DsIconData icon;
  final String value;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: DsSpace.s4,
      children: [
        DsIcon(icon, size: 14, color: colors.textMuted),
        Text(value, style: theme.typography.numeric(theme.typography.labelStrong).copyWith(color: colors.text)),
        if (label case final label?) Text(label, style: theme.typography.caption.copyWith(color: colors.textMuted)),
      ],
    );
  }
}

/// The prose card the room sheet keeps for its notice and introduction: the
/// label in its quiet voice, the text under it in the reading measure.
final class _ProseCard extends StatelessWidget {
  const _ProseCard({required this.icon, required this.label, required this.text});

  final DsIconData icon;
  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DsSpace.s6,
        children: [
          Row(
            spacing: DsSpace.s6,
            children: [
              DsIcon(icon, size: 14, color: colors.textMuted),
              Text(
                label,
                style: theme.typography.caption.copyWith(color: colors.textMuted, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          Text(text, style: theme.typography.body.copyWith(color: colors.text, height: 1.6)),
        ],
      ),
    );
  }
}

/// The archive's tags as the search doors they are — the info card's own
/// chips, each opening the tag's search word.
final class _TagsCard extends StatelessWidget {
  const _TagsCard({required this.tags});

  final List<String> tags;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DsSpace.s6,
        children: [
          Row(
            spacing: DsSpace.s6,
            children: [
              DsIcon(DsIcons.tag, size: 14, color: colors.textMuted),
              Text(
                context.t.vod.tags,
                style: theme.typography.caption.copyWith(color: colors.textMuted, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          Wrap(
            spacing: DsSpace.s6,
            runSpacing: DsSpace.s6,
            children: [
              for (final tag in tags)
                DsPressable(
                  semanticLabel: tag,
                  onPressed: () => pushFromOverlay(context, '${RouteNames.vodSearch}?q=${Uri.encodeComponent(tag)}'),
                  builder: (context, states, _) {
                    final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s3),
                      decoration: BoxDecoration(
                        color: lit ? colors.hover : colors.control,
                        borderRadius: BorderRadius.circular(theme.sizes.sm / 2),
                        border: Border.all(color: colors.borderChip),
                      ),
                      child: Text(
                        tag,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption.copyWith(color: lit ? colors.accentText : colors.textMuted),
                      ),
                    );
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}
