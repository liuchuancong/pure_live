/// The dynamics' post surfaces: the body a post draws — its words, its
/// pictures, the post it forwards, the season, article or live room it
/// leads to, and its counts — as a row on the feed and in full as a panel.
/// Neither pushes a route of its own: a post's doors are the page's, handed
/// in as [VodDynamicDoors], and a post with no door of its own opens the
/// panel that reads it whole. The list's own data is all the panel shows —
/// the station's detail endpoint is a risk-controlled one, and the feed
/// already carries everything a post says.
library;

import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_vod/live_vod.dart' show VodDynamic;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/vod/widgets/vod_image_viewer.dart' show showVodImageViewer;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart' show vodDateText;
import 'package:pure_live/shared/images/app_image_cache.dart' show cachedImage;
import 'package:pure_live/shared/utils/audience_format.dart' show AudienceFormat;
import 'package:pure_live/shared/utils/avatar_initials.dart' show avatarInitials;
import 'package:pure_live/shared/widgets/app_panel.dart' show AppPanel, showAppPanel;

/// Where a post's doors lead: the page's own navigation.
typedef VodDynamicDoors = ({
  void Function(String bvid) video,
  void Function(int seasonId, int? episodeId) season,
  void Function(String url) article,
  void Function(int roomId) live,
});

/// Whether the post says anything a viewer can read: an archive, words, a
/// picture, a forwarded post, a season card, or a door off-site.
bool vodDynamicHasContent(VodDynamic post) =>
    (post.bvid?.isNotEmpty ?? false) ||
    post.title.trim().isNotEmpty ||
    post.text.trim().isNotEmpty ||
    post.images.isNotEmpty ||
    post.forward != null ||
    post.seasonId != null ||
    post.liveRoomId != null ||
    (post.url?.isNotEmpty ?? false);

/// Walks through [post]: an archive, a season, an article or a live room
/// goes where it leads; anything else opens the panel that reads it whole.
void openVodDynamic(BuildContext context, VodDynamic post, VodDynamicDoors doors) {
  final bvid = post.bvid;
  if (bvid != null && bvid.isNotEmpty) return doors.video(bvid);
  final season = post.seasonId;
  if (season != null && season > 0) return doors.season(season, post.episodeId);
  final room = post.liveRoomId;
  if (room != null && room > 0) return doors.live(room);
  final url = post.url;
  if (url != null && url.isNotEmpty) return doors.article(url);
  unawaited(showVodDynamicPanel(context, post, doors));
}

/// Opens the panel reading [post] whole.
Future<void> showVodDynamicPanel(BuildContext context, VodDynamic post, VodDynamicDoors doors) {
  return showAppPanel<void>(
    context: context,
    routeSettings: const RouteSettings(name: '/vod/dynamic'),
    builder: (sheetContext) => AppPanel(
      title: Text(sheetContext.t.vod.dynamicDetailTitle),
      child: VodDynamicBody(post: post, doors: doors, full: true),
    ),
  );
}

/// What a post says: the author and when, the words, the pictures, the post
/// it forwards, its counts, and — as a row — its doors. Folded ([full]
/// false) the words stop at six lines and the pictures draw small; whole,
/// nothing is cut and the pictures draw to be read.
final class VodDynamicBody extends StatelessWidget {
  /// Draws [post]; [onOpen] runs a press on the post itself where it is not
  /// a door of its own.
  const VodDynamicBody({required this.post, required this.doors, required this.full, this.onOpen, super.key});

  final VodDynamic post;
  final VodDynamicDoors doors;
  final bool full;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final t = context.t;
    final avatar = post.avatar;
    final posted = post.publishedAt;
    final words = [post.title.trim(), post.text.trim()].where((part) => part.isNotEmpty).join('\n');
    final lead = post.seasonId != null || post.liveRoomId != null || (post.url?.isNotEmpty ?? false);
    final cover = post.coverUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DsSpace.s8,
      children: [
        Row(
          spacing: DsSpace.s8,
          children: [
            DsAvatar(
              initials: avatarInitials(post.author),
              image: avatar == null || avatar.isEmpty ? null : cachedImage(avatar, policy: ImageCachePolicies.avatar),
              size: DsSize.sm,
              toneIndex: DsAvatar.toneFor(post.author),
              semanticLabel: post.author,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    post.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.body.copyWith(fontWeight: FontWeight.w600, color: colors.text),
                  ),
                  if (posted != null)
                    Text(
                      vodDateText(posted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textSubtle)),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (words.isNotEmpty)
          Text(
            words,
            maxLines: full ? null : 6,
            overflow: full ? TextOverflow.visible : TextOverflow.ellipsis,
            style: theme.typography.body.copyWith(color: colors.text, height: 1.5),
          ),
        if (post.images.isNotEmpty) _Pictures(urls: post.images, large: full),
        // A season card, an article or a live room: the post's door, drawn
        // as the thing it leads to.
        if (lead && cover != null && cover.isNotEmpty)
          DsPressable(
            semanticLabel: post.title.trim().isEmpty ? t.vod.dynamicOpenTarget : post.title.trim(),
            onPressed: () => openVodDynamic(context, post, doors),
            builder: (context, states, _) => DsFocusRing(
              focused: states.contains(WidgetState.focused),
              borderRadius: BorderRadius.circular(theme.radii.control(8)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(theme.radii.control(8)),
                child: DsImage(
                  image: cachedImage(cover, policy: ImageCachePolicies.videoCover),
                  aspectRatio: 16 / 9,
                  semanticLabel: post.title,
                  fallback: ColoredBox(color: colors.control),
                ),
              ),
            ),
          ),
        // The forwarded post, quoted: its author, its words, its cover —
        // a door into the original.
        if (post.forward case final quoted?)
          DsPressable(
            semanticLabel: '${t.vod.dynamicForward}: ${quoted.author}',
            onPressed: () => openVodDynamic(context, quoted, doors),
            builder: (context, states, _) {
              final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
              return DsFocusRing(
                focused: states.contains(WidgetState.focused),
                borderRadius: BorderRadius.circular(theme.radii.control(8)),
                child: Container(
                  padding: const EdgeInsets.all(DsSpace.s8),
                  decoration: BoxDecoration(
                    color: lit ? colors.hover : colors.control,
                    borderRadius: BorderRadius.circular(theme.radii.control(8)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: DsSpace.s8,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: DsSpace.s3,
                          children: [
                            Text(
                              '${t.vod.dynamicForward} @${quoted.author}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.caption.copyWith(color: colors.accentText),
                            ),
                            if ([quoted.title.trim(), quoted.text.trim()].any((part) => part.isNotEmpty))
                              Text(
                                [quoted.title.trim(), quoted.text.trim()].where((part) => part.isNotEmpty).join('\n'),
                                maxLines: full ? null : 3,
                                overflow: full ? TextOverflow.visible : TextOverflow.ellipsis,
                                style: theme.typography.body.copyWith(color: colors.textMuted),
                              ),
                            if (quoted.images.isNotEmpty)
                              Text(
                                t.vod.dynamicPictureCount(count: quoted.images.length),
                                style: theme.typography.caption.copyWith(color: colors.textSubtle),
                              ),
                          ],
                        ),
                      ),
                      if (quoted.coverUrl case final source? when source.isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(theme.radii.control(6)),
                          child: SizedBox(
                            width: 88,
                            child: AspectRatio(
                              aspectRatio: 16 / 9,
                              child: Image(
                                image: cachedImage(source, policy: ImageCachePolicies.videoCover, width: 320),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        if (post.likeCount != null || post.commentCount != null)
          Row(
            spacing: DsSpace.s16,
            children: [
              if (post.likeCount case final likes?) _Count(icon: DsIcons.thumbsUp, value: AudienceFormat.format(likes)),
              if (post.commentCount case final comments?)
                _Count(icon: DsIcons.messageCircle, value: AudienceFormat.format(comments)),
            ],
          ),
        if (!full && onOpen != null)
          DsButton(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            trailing: DsIcon(DsIcons.chevronRight, size: theme.sizes.iconSm),
            onPressed: onOpen,
            child: Text(t.vod.dynamicDetailTitle),
          ),
      ],
    );
  }
}

/// One post as a row of the dynamics feed — everything it says, folded;
/// a press opens the panel that reads it whole, and its own doors stay
/// its own.
final class VodDynamicRow extends StatelessWidget {
  /// The row for [post], its doors handed in from the page.
  const VodDynamicRow({required this.post, required this.doors, super.key});

  final VodDynamic post;
  final VodDynamicDoors doors;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    return DsCard(
      onPressed: () => openVodDynamic(context, post, doors),
      semanticLabel: [post.author, post.title, post.text].where((part) => part.trim().isNotEmpty).join(', '),
      style: DsCardStyle(
        padding: const EdgeInsets.all(DsSpace.s12),
        hovered: DsCardStyle(background: colors.hover),
      ),
      child: VodDynamicBody(post: post, doors: doors, full: false, onOpen: () => openVodDynamic(context, post, doors)),
    );
  }
}

/// The post's pictures: up to nine in a grid, one or two in a row — the
/// station's own layout — each opening the viewer at itself.
final class _Pictures extends StatelessWidget {
  const _Pictures({required this.urls, required this.large});

  final List<String> urls;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final count = urls.length;
    final columns = switch (count) {
      1 => 1,
      2 || 4 => 2,
      _ => 3,
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // One picture keeps the station's own measure; a grid fills the row.
        final one = count == 1 ? math.min(width, large ? 640.0 : 320.0) : 0.0;
        final cell = count == 1 ? one : (width - DsSpace.s4 * (columns - 1)) / columns;
        final side = count == 1 ? one : math.min(cell, large ? 240.0 : 160.0);
        return Wrap(
          spacing: DsSpace.s4,
          runSpacing: DsSpace.s4,
          children: [
            for (final (index, url) in urls.indexed)
              DsPressable(
                semanticLabel: context.t.vod.pictureNumber(index: index + 1, total: count),
                onPressed: () => unawaited(showVodImageViewer(context, urls: urls, initial: index)),
                builder: (context, states, _) => DsFocusRing(
                  focused: states.contains(WidgetState.focused),
                  borderRadius: BorderRadius.circular(theme.radii.control(8)),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(theme.radii.control(8)),
                    child: SizedBox(
                      width: side,
                      height: count == 1 ? side * 3 / 4 : side,
                      child: Image(
                        image: cachedImage(url, width: large ? 1280 : 480),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stack) => ColoredBox(
                          color: colors.control,
                          child: Center(child: DsIcon(DsIcons.images, color: colors.textSubtle)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// One figure of a post's line: its glyph and its count.
final class _Count extends StatelessWidget {
  const _Count({required this.icon, required this.value});

  final DsIconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: DsSpace.s4,
      children: [
        DsIcon(icon, size: theme.sizes.iconXs, color: colors.textSubtle),
        Text(value, style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textSubtle))),
      ],
    );
  }
}
