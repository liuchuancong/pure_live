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
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_vod/live_vod.dart' show VodDetail;

import 'package:pure_live/app/app.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodUploaderCardProvider;
import 'package:pure_live/modules/vod/social/vod_social.dart' show vodFollowUpProvider, vodWriteReadyProvider;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart' show vodDateText;
import 'package:pure_live/shared/images/app_image_cache.dart' show cachedImage;
import 'package:pure_live/shared/share/app_share.dart' show copyText, shareVideoLink;
import 'package:pure_live/shared/utils/audience_format.dart' show AudienceFormat;
import 'package:pure_live/shared/utils/avatar_initials.dart' show avatarInitials;
import 'package:pure_live/shared/widgets/app_dialog.dart' show showAppConfirm;
import 'package:pure_live/shared/widgets/app_panel.dart' show AppPanel, showAppPanel;

/// Opens the archive's details panel.
Future<void> showVodDetails(BuildContext context, VodDetail detail) {
  return showAppPanel<void>(
    context: context,
    routeSettings: const RouteSettings(name: '/vod/details'),
    builder: (sheetContext) => AppPanel(
      title: Text(sheetContext.t.vod.detailsTitle),
      child: VodDetailsPanel(detail: detail),
    ),
  );
}

/// Flips the viewer's follow of an archive's uploader — the one verb every
/// follow control on the page and its panel answers, the live room's own
/// guard carried over: un-following asks first, and a refusal says so.
Future<void> toggleUploaderFollow(BuildContext context, WidgetRef ref, {required VodDetail detail}) async {
  final mid = detail.uploaderMid ?? 0;
  if (mid <= 0) return;
  if (ref.read(vodFollowUpProvider(mid)).followed == true) {
    final t = context.t;
    final name = (detail.uploader ?? '').trim();
    final confirmed = await showAppConfirm(
      context: context,
      title: t.vod.followUpConfirmTitle,
      description: t.vod.followUpConfirmDesc(name: name.isEmpty ? detail.title : name),
      confirmLabel: t.vod.followUpConfirmTitle,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
  }
  try {
    await ref.read(vodFollowUpProvider(mid).notifier).toggle();
  } on Object {
    if (context.mounted) showDsToast(context: context, title: context.t.vod.followFailed, status: DsStatus.danger);
  }
}

/// The archive's details sheet.
final class VodDetailsPanel extends ConsumerWidget {
  /// Draws the panel for [detail].
  const VodDetailsPanel({required this.detail, super.key});

  final VodDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final detail = this.detail;
    final mid = detail.uploaderMid ?? 0;
    final uploader = (detail.uploader ?? '').trim();
    final writable = ref.watch(vodWriteReadyProvider);
    final followState = writable && mid > 0 ? ref.watch(vodFollowUpProvider(mid)) : null;
    final followed = followState?.followed;
    // The maker's figures — the followers and the archive count — the same
    // reading the rail's card carries; the identity line stands in until
    // the card answers.
    final card = mid > 0 ? ref.watch(vodUploaderCardProvider(mid)).value : null;
    final figures = [
      if (card?.fans case final fans?) '${AudienceFormat.format(fans)} ${t.vod.fans}',
      if (card?.videoCount case final count?) t.vod.uploaderVideos(count: count),
    ].join(' · ');
    final link = detail.bvid.isEmpty ? '' : 'https://www.bilibili.com/video/${detail.bvid}';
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
          // The maker as the hero, the room sheet's own band: their avatar
          // in the ring, their name, and the follow verb trailing.
          Container(
            padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s16, DsSpace.s8, DsSpace.s16, DsSpace.s8),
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
                if (writable && mid > 0)
                  DsButton(
                    variant: followed == true ? DsButtonVariant.secondary : DsButtonVariant.primary,
                    size: DsSize.sm,
                    leading: DsIcon(followed == true ? DsIcons.heart : DsIcons.heartPlus, size: theme.sizes.iconSm),
                    onPressed: followState?.loading ?? false
                        ? null
                        : () => unawaited(toggleUploaderFollow(context, ref, detail: detail)),
                    child: Text(followed == true ? t.vod.followedUp : t.vod.followUp),
                  ),
              ],
            ),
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
                    if (detail.publishedAt case final uploaded?)
                      Text(vodDateText(uploaded), style: theme.typography.caption.copyWith(color: colors.textMuted)),
                  ],
                ),
                if (mid > 0 || link.isNotEmpty)
                  DsListRowTheme(
                    data: DsListRowThemeData(style: DsListRow.defaultStyle(theme)),
                    child: DsListSectionTheme(
                      data: DsListSectionThemeData(style: DsListSection.defaultStyle(theme)),
                      child: DsListSection(
                        children: [
                          if (mid > 0)
                            DsListRow(
                              title: Text(t.vod.anchorVideosRow),
                              leading: const DsIcon(DsIcons.film),
                              onPressed: () => unawaited(context.push('/vod/u/$mid')),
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
                        onPressed: link.isEmpty ? null : () => unawaited(shareVideoLink(context, detail.title, link)),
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
/// the word that names it.
final class _Figure extends StatelessWidget {
  const _Figure({required this.icon, required this.value, required this.label});

  final DsIconData icon;
  final String value;
  final String label;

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
        Text(label, style: theme.typography.caption.copyWith(color: colors.textMuted)),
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
                  onPressed: () => unawaited(context.push('${RouteNames.vodSearch}?q=${Uri.encodeComponent(tag)}')),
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
