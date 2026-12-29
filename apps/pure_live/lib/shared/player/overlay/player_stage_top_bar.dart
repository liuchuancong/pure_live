import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/images/app_image_cache.dart';
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';
import 'package:pure_live/shared/utils/avatar_initials.dart';

/// The stage's solid top bar — the live room theater bar carried to the
/// replay pages: a dark strip riding the picture's own column, its ink cut
/// for the stage (the theme's light/dark pick never reaches it), the way
/// back, the archive's name and the page's verbs in one row. The window's
/// caption — drag band, theme switch, buttons — lives in the strip above the
/// page (`WindowChromeFrame`), exactly as the room window stands: this bar
/// spans only the picture's column and owns none of the caption.
///
/// The strip wears the small window's solid recipe — the same bar colour and
/// hairline the room's dock and the pip chrome wear — so the chrome above a
/// picture reads as one pair everywhere it stands.
///
/// The name block is the room info band's own: the maker's face beside the
/// archive's name over its where-line ([subtitle]), and a follow verb
/// ([follow]) standing between the words and the page's verbs — the seats
/// the room's portrait band keeps, so a replay page reads its maker the way
/// a live room reads its anchor. The block answers as the room identity
/// does: a press opens the page's details ([onIdentity]), a press on the
/// face the maker's page ([onAvatar]).
final class PlayerStageTopBar extends StatelessWidget implements PreferredSizeWidget {
  const PlayerStageTopBar({
    required this.title,
    required this.onBack,
    this.showBack = true,
    this.actions = const <Widget>[],
    this.figures,
    this.figuresIcon = DsIcons.flame,
    this.avatarName,
    this.avatarUrl,
    this.subtitle,
    this.follow,
    this.onIdentity,
    this.onAvatar,
    this.height = 44,
    super.key,
  });

  /// The strip's height; the room dock's own measure.
  final double height;

  @override
  Size get preferredSize => Size.fromHeight(height);

  /// The archive's name, said in the stage's ink.
  final String title;

  /// Leaves the page; a cold deep link still has to leave (the pages'
  /// fallback lives at the call site).
  final VoidCallback onBack;

  /// Whether the band draws its way back at all — false where another
  /// surface owns the exit (the window-fullscreen caption band above, say).
  final bool showBack;

  /// The one figure the name yields to — the room bar's audience seat (a
  /// live room's 人气, an archive's plays): a hairline, then the count in
  /// the muted ink. Null keeps the name the whole band.
  final String? figures;

  /// The mark before the figure — the room bar's own flame for a live
  /// audience; a replay page passes the eye for its plays.
  final DsIconData figuresIcon;

  /// The maker's name the avatar falls back to for its initials (and its
  /// semantics); null or empty leaves the face out and the name the band.
  final String? avatarName;

  /// The maker's picture; empty or null reads the initials instead.
  final String? avatarUrl;

  /// The line under the name — the room band's where-line (the maker over
  /// the day, say). Null keeps the title the block's only line.
  final String? subtitle;

  /// The verb between the words and the page's verbs — the follow pill, the
  /// room band's own seat. Null leaves the seat out.
  final Widget? follow;

  /// The verb of the name block itself — the room identity's own: the whole
  /// face-and-name answers with the page's details (a replay page opens its
  /// details panel, a station's page its maker's). Null keeps the block
  /// words only.
  final VoidCallback? onIdentity;

  /// The face's own door — the maker's page, the way the room identity's
  /// face keeps the anchor's videos. Null keeps the face a picture.
  final VoidCallback? onAvatar;

  /// The verbs between the name and the window's buttons — the panel's
  /// door, the details sheet — each already a [PlayerStageTopBarAction].
  final List<Widget> actions;

  /// The small window's solid bar and hairline (the room dock's pair).
  static const Color _bar = Color(0xFF181B1E);
  static const Color _hairline = Color(0x1FFFFFFF);

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      height: height,
      decoration: const BoxDecoration(
        color: _bar,
        border: Border(bottom: BorderSide(color: _hairline)),
      ),
      // The room topbar's own paddings: six at either end, the title two
      // past the back chip's own box (the room reads six from the chip's
      // glyph — the chip carries its inset inside its 34).
      padding: const EdgeInsetsDirectional.only(start: 6, end: 6),
      child: Row(
        spacing: 2,
        children: [
          if (showBack)
            PlayerStageTopBarAction(icon: DsIcons.arrowLeft, label: t.common.back, iconSize: 20, onPressed: onBack),
          Expanded(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 6, end: 4),
              // The window's drag band lives in the strip above (the frame's
              // own); this bar is the picture's bar only.
              child: _identity(context),
            ),
          ),
          ?follow,
          ...actions,
        ],
      ),
    );
  }

  /// The name block — the room band's face and its two lines, the figure
  /// beside them. One pressable where the page gives the block a verb
  /// ([onIdentity]), the face its own door where it gives that one
  /// ([onAvatar]): the room identity's pair. A pointer resting on the block
  /// lights the band's own hover ink behind it, rounded as the action chips
  /// are, so the block reads as a control the moment it is one.
  Widget _identity(BuildContext context) {
    final name = avatarName;
    // The room band's face: the maker's picture at the block's start,
    // initials standing in where the source gave none — the face itself a
    // door where the page keeps one.
    Widget picture() => DsAvatar(
      initials: avatarInitials(name!),
      image: avatarUrl == null || avatarUrl!.isEmpty
          ? null
          : cachedImage(avatarUrl!, policy: ImageCachePolicies.avatar),
      size: DsSize.sm,
      semanticLabel: name,
    );
    final face = name == null || name.isEmpty
        ? null
        : onAvatar == null
        ? picture()
        : DsPressable(semanticLabel: name, onPressed: onAvatar, builder: (context, states, _) => picture());
    final block = Row(
      spacing: 7,
      children: [
        ?face,
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 1,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                  color: OnVideoColors.foreground,
                  decoration: TextDecoration.none,
                ),
              ),
              // The room band's where-line under the name, read in the same
              // muted ink as the figure beside it.
              if (subtitle case final line? when line.isNotEmpty)
                Text(
                  line,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.2,
                    color: OnVideoColors.inkMuted,
                    decoration: TextDecoration.none,
                  ),
                ),
            ],
          ),
        ),
        if (figures case final text? when text.isNotEmpty) ...[
          Container(width: 1, height: 14, color: OnVideoColors.edge),
          DsIcon(figuresIcon, size: 13, color: OnVideoColors.inkMuted),
          Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              height: 1.2,
              color: OnVideoColors.inkMuted,
              decoration: TextDecoration.none,
            ),
          ),
        ],
      ],
    );
    if (onIdentity == null) return block;
    return DsPressable(
      semanticLabel: title,
      onPressed: onIdentity,
      builder: (context, states, _) => DecoratedBox(
        decoration: BoxDecoration(
          color: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
              ? OnVideoColors.inkHover
              : OnVideoColors.clear,
          borderRadius: BorderRadius.circular(9),
        ),
        child: block,
      ),
    );
  }
}

/// One stage-bar action: the room topbar's own ghost chip, cut in the
/// stage's ink — a white glyph with hover, pressed and selected washes that
/// read on the dark strip whatever the theme says.
final class PlayerStageTopBarAction extends StatelessWidget {
  const PlayerStageTopBarAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected = false,
    this.size = 34,
    this.iconSize = 18,
    super.key,
  });

  final DsIconData icon;

  /// The word a screen reader reads and the tooltip says.
  final String label;
  final VoidCallback? onPressed;

  /// A lit state that holds without the pointer — the panel's door standing
  /// open marks itself.
  final bool selected;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final button = SizedBox(
      width: size,
      height: size,
      child: DsPressable(
        semanticLabel: label,
        selected: selected,
        onPressed: onPressed,
        builder: (context, states, _) {
          final hovered = states.contains(WidgetState.hovered);
          final pressed = states.contains(WidgetState.pressed);
          final focused = states.contains(WidgetState.focused);
          final hot = enabled && (hovered || focused);
          final fill = selected
              ? OnVideoColors.inkPressed
              : hot
              ? (pressed ? OnVideoColors.inkPressed : OnVideoColors.inkHover)
              : null;
          final glyph = !enabled ? OnVideoColors.inkFaint : OnVideoColors.foreground;
          return Container(
            decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(9)),
            child: Center(
              child: DsIcon(icon, size: iconSize, color: glyph),
            ),
          );
        },
      ),
    );
    return DsTooltip(message: label, excludeFromSemantics: true, child: button);
  }
}
