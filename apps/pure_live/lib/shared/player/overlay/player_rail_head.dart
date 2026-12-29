import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:pure_live/shared/images/app_image_cache.dart';
import 'package:pure_live/shared/utils/avatar_initials.dart';

/// The tab strip under a rail head: the room chat panel's own bar, drawn a
/// little tighter — twelve between the doors and twelve at either end, where
/// the room's column has room for twenty — so a rail's five floors (the
/// track, the parts, the shelf, the comments, the downloads) stand in one
/// 360-wide column and in the narrow window's drawer without the last door
/// clipping.
const DsTabsStyle kPlayerRailTabsStyle = DsTabsStyle(
  gap: DsSpace.s12,
  padding: EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s12),
);

/// A replay page's rail head — the live room's chat column header carried to
/// the video pages: the maker's face beside the archive's name over its
/// where-line, the follow verb at the row's end, and a hairline under it all
/// with the tab strip standing right below. The B 站 page and the huya page
/// draw the same head, so a viewer who moves between the stations reads one
/// column.
///
/// The block answers as the room identity does: a press anywhere opens the
/// page's own details ([onOpen]), a press on the face the maker's page
/// ([onAvatar]). The measures are the room header's own — its paddings, its
/// compact face in a two-pixel ring, the name in the body's strong voice
/// over the muted where-line.
final class PlayerRailHead extends StatelessWidget {
  /// The head for one archive.
  const PlayerRailHead({
    required this.title,
    this.avatarName,
    this.avatarUrl,
    this.subtitle,
    this.onOpen,
    this.onAvatar,
    this.follow,
    super.key,
  });

  /// The archive's name.
  final String title;

  /// The maker's name — the face's initials where the source gave no
  /// picture, and the ring's tone. Null or empty leaves the face out.
  final String? avatarName;

  /// The maker's picture; empty or null reads the initials instead.
  final String? avatarUrl;

  /// The line under the name — the room header's where-line (the maker over
  /// the day, say). Null keeps the name the block's only line.
  final String? subtitle;

  /// Opens the page's details from the whole block; null keeps the block
  /// words only.
  final VoidCallback? onOpen;

  /// Opens the maker's page from the face; null keeps the face a picture.
  final VoidCallback? onAvatar;

  /// The follow verb at the row's end — the room header's own seat (a page
  /// passes its button). Null leaves the seat out, the fullscreen drawer's
  /// own rule where the band above carries the verb.
  final Widget? follow;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final name = avatarName ?? '';
    // The face reads the maker's name and falls back to the archive's.
    final label = name.isEmpty ? title : name;
    final face = name.isEmpty
        ? null
        : _pressable(
            semanticLabel: label,
            onPressed: onAvatar,
            builder: (states) => Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                    ? colors.hover
                    : colors.border,
              ),
              child: DsAvatar(
                initials: avatarInitials(label),
                image: avatarUrl == null || avatarUrl!.isEmpty
                    ? null
                    : cachedImage(avatarUrl!, policy: ImageCachePolicies.avatar),
                size: DsSize.sm,
                toneIndex: DsAvatar.toneFor(label),
              ),
            ),
          );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      // The room chat header's own paddings: twelve at the start, ten above
      // and below, eight at the end for the verb beside it.
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, 10, DsSpace.s8, 10),
        child: Row(
          spacing: 6,
          children: [
            Expanded(
              child: _pressable(
                semanticLabel: title,
                onPressed: onOpen,
                builder: (_) => Row(
                  spacing: DsSpace.s8,
                  children: [
                    ?face,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        spacing: 1,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.bodyStrong.copyWith(color: colors.text),
                          ),
                          if (subtitle case final line? when line.isNotEmpty)
                            Text(
                              line,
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
            ?follow,
          ],
        ),
      ),
    );
  }

  /// The block as a pressable where it has a verb, the bare widget where it
  /// has none — a pressable with nothing to run would still answer the
  /// pointer and the reader as a control.
  Widget _pressable({
    required String semanticLabel,
    required VoidCallback? onPressed,
    required Widget Function(Set<WidgetState> states) builder,
  }) {
    if (onPressed == null) return builder(const <WidgetState>{});
    return DsPressable(
      semanticLabel: semanticLabel,
      onPressed: onPressed,
      builder: (context, states, _) => builder(states),
    );
  }
}
