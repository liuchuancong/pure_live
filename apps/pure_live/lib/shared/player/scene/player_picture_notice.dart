import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

import 'package:pure_live/shared/player/overlay/on_video_colors.dart';
import 'package:pure_live/shared/player/overlay/player_overlay.dart';

/// One line the picture offers an action on: the end of a part counting down
/// to the next, a position the player jumped back to, the opening the viewer
/// can step over. A pill over the picture, because the bar is the watching
/// verbs' and these are one-time offers that leave when taken.
final class PlayerPictureNotice extends StatelessWidget {
  /// A notice reading [text], with one verb when [actionLabel] names it.
  const PlayerPictureNotice({required this.text, this.icon, this.actionLabel, this.onAction, super.key});

  /// What the picture says.
  final String text;

  /// The notice's own glyph; null leaves it out.
  final DsIconData? icon;

  /// The verb's word; null leaves the verb out.
  final String? actionLabel;

  /// Takes the verb.
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return PlayerGlassPill(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s6, DsSpace.s6, DsSpace.s6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s8,
          children: [
            if (icon != null) DsIcon(icon!, size: theme.sizes.iconSm, color: OnVideoColors.foreground),
            Flexible(
              child: Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.caption.copyWith(color: OnVideoColors.foreground),
              ),
            ),
            if (actionLabel != null && onAction != null)
              Flexible(
                child: DsButton(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.xs,
                  onPressed: onAction,
                  style: const DsButtonStyle(foreground: OnVideoColors.foreground, background: Color(0x00000000)),
                  child: Text(actionLabel!),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
