import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:pure_live/app/app.dart' show sitesProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/room/controller/room_controller.dart';
import 'package:pure_live/modules/live/room/panels/room_panel.dart' show showRoomDetails;
import 'package:pure_live/modules/live/room/room_links.dart' show openAnchorVideos, openRoomArea;
import 'package:pure_live/shared/shared.dart' show avatarInitials, cachedImage, localizedSiteName;

/// Unified room identity block: avatar with live accent ring + two structured
/// lines. Room title takes the primary line (falling back to streamer name when
/// absent); the secondary line shows streamer name (without repeating the title),
/// platform & clickable partition.
///
/// Keeping both room title and streamer identity in one place eliminates the
/// duplicate floating title box over the video stage.
final class RoomIdentityBar extends ConsumerWidget {
  const RoomIdentityBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final detail = ref.watch(roomProvider.select((room) => room.room));
    if (detail == null) {
      return const Padding(
        padding: EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s4),
        child: Row(
          spacing: DsSpace.s8,
          children: [
            DsSkeleton.circle(size: 34),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s4,
                children: [DsSkeleton(width: 140, height: 14), DsSkeleton(width: 180, height: 11)],
              ),
            ),
          ],
        ),
      );
    }
    final anchor = (detail.anchor?.name ?? '').trim();
    final roomTitle = detail.content.title.trim();
    final primaryTitle = roomTitle.isEmpty ? anchor : roomTitle;
    final secondaryAnchor = anchor.isNotEmpty && anchor != primaryTitle ? anchor : '';
    final avatar = (detail.anchor?.avatarUrl ?? detail.content.coverUrl).trim();
    final live = detail.broadcast.isLiveNow;
    final matches = ref.watch(sitesProvider).all.where((site) => site.manifest.id == detail.ref.platform);
    final platform = matches.isEmpty ? detail.ref.platform : localizedSiteName(matches.first);
    final area = (detail.area?.areaName ?? '').trim();
    final where = [if (secondaryAnchor.isNotEmpty) secondaryAnchor, platform, if (area.isNotEmpty) area].join(' · ');

    final locationWidget = area.isEmpty
        ? Text(
            where,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.caption.copyWith(color: colors.textMuted),
          )
        : DsTooltip(
            message: t.room.areaHint,
            // The tip is for the pointer only: the label below already speaks
            // the line's own words (same rule as the title tip further down).
            excludeFromSemantics: true,
            child: DsPressable(
              // The label must carry the line's own words: a plain verb
              // label would exclude the subtree it stands for (see below)
              // and the 「主播 · 平台 · 分区」 line is the information this
              // entry opens onto.
              semanticLabel: '${t.room.areaEntry} $where',
              onPressed: () => unawaited(openRoomArea(context, ref, detail)),
              builder: (context, states, _) {
                // Focus paints like hover so a keyboard/remote user sees the
                // entry light up before Enter opens it (hovered||focused
                // precedent across the module).
                final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: DsSpace.s3,
                  children: [
                    Flexible(
                      child: Text(
                        where,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption.copyWith(color: lit ? colors.text : colors.textMuted),
                      ),
                    ),
                    DsIcon(DsIcons.chevronRight, size: 12, color: lit ? colors.text : colors.textMuted),
                  ],
                );
              },
            ),
          );

    // No card-level semanticLabel here: a label makes DsPressable exclude the
    // whole subtree, which would erase the two pressables inside (anchor
    // videos, area entry) from the semantics tree. The container merges the
    // title and the where-line as-is instead.
    return DsPressable(
      onPressed: () => unawaited(showRoomDetails(context)),
      builder: (context, states, _) => Padding(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s4),
        child: Row(
          spacing: DsSpace.s8,
          children: [
            DsTooltip(
              message: t.room.anchorVideosHint,
              // Pointer-only tip: the avatar pressable's semanticLabel already
              // names the action (same rule as the title tip below).
              excludeFromSemantics: true,
              child: DsPressable(
                semanticLabel: t.room.anchorVideos,
                onPressed: () => unawaited(openAnchorVideos(context, ref, detail)),
                builder: (context, states, _) => Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                        ? colors.hover
                        : live
                        ? colors.accent
                        : colors.border,
                  ),
                  child: DsAvatar(
                    initials: avatarInitials(anchor.isEmpty ? primaryTitle : anchor),
                    image: avatar.isEmpty ? null : cachedImage(avatar, policy: ImageCachePolicies.avatar),
                    size: DsSize.sm,
                    semanticLabel: anchor.isEmpty ? primaryTitle : anchor,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 1,
                children: [
                  DsTooltip(
                    // The text already speaks its own label; the tip is for
                    // the pointer, not a second thing to hear.
                    excludeFromSemantics: true,
                    message: primaryTitle,
                    child: Text(
                      primaryTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.bodyStrong.copyWith(color: colors.text),
                    ),
                  ),
                  locationWidget,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
