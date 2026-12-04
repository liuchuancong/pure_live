import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:live_sites/live_sites.dart' show LiveRoom;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/room/player/room_switcher.dart'
    show RoomSwitcherBody, RoomSwitcherHeader, switchToRoom;

/// Right-docked room switcher hosted in the theater workspace's chat column.
/// Replaces the chat column in place without covering the video stage, shows
/// the currently playing room above the shared switcher body, and stays open
/// across picks so the viewer can hop between rooms without re-opening it.
final class RoomSwitcherPanel extends StatelessWidget {
  const RoomSwitcherPanel({required this.current, required this.onClose, super.key});

  final LiveRoom current;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final anchor = (current.anchor?.name ?? '').trim();
    final title = current.content.title.trim().isEmpty ? current.ref.roomId : current.content.title.trim();
    final watchingLabel = t.room.switchWatching(name: anchor.isEmpty ? current.ref.platform : anchor, title: title);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s12, DsSpace.s8, DsSpace.s8),
          child: RoomSwitcherHeader(current: current, compact: true, onClose: onClose),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(DsSpace.s12, 0, DsSpace.s12, DsSpace.s8),
          child: Row(
            spacing: DsSpace.s6,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: current.broadcast.isLiveNow ? colors.danger.fill : colors.textSubtle,
                  shape: BoxShape.circle,
                ),
              ),
              Expanded(
                child: Text(
                  watchingLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
              ),
            ],
          ),
        ),
        const DsDivider(),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s8),
            child: RoomSwitcherBody(
              current: current,
              compact: true,
              onOpen: switchToRoom,
            ),
          ),
        ),
      ],
    );
  }
}
