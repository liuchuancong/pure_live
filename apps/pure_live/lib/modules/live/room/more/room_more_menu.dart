import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_platform/live_platform.dart' show FormFactor;
import 'package:live_sites/live_sites.dart';
import 'package:media_core/media_core.dart';
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show platformRuntimeProvider;
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/room/chat/tabs/room_record_tab.dart' show showRoomRecordManager;
import 'package:pure_live/modules/live/room/controller/room_controller.dart';
import 'package:pure_live/modules/live/room/page/details/room_details.dart' show openRoomExternally;
import 'package:pure_live/modules/live/room/page/layout/room_layout_mode.dart' show RoomLayoutScope;
import 'package:pure_live/modules/live/room/page/screenshot/room_screenshot.dart' show takeRoomScreenshot;
import 'package:pure_live/modules/live/room/page/shortcuts/room_shortcuts.dart'
    show RoomShortcutBinding, showRoomShortcuts;
import 'package:pure_live/modules/live/room/panels/room_panel.dart' show showRoomDetails, showRoomSleepTimer;
import 'package:pure_live/modules/live/room/player/sleep_timer/sleep_timer.dart' show sleepTimerProvider;
import 'package:pure_live/modules/live/room/player/switcher/room_switcher.dart'
    show roomSwitcherDockedProvider, showRoomSwitcher;
import 'package:pure_live/shared/shared.dart';

/// Opens the room's more container: the shared players' container — the
/// component library's own panel — carrying the room's own rows and tiles.
/// The container owns the chrome (header, scroll, escape); everything here
/// is a room verb: capture and controls lock lead the list, followed by share,
/// cast, stats, room switching, audio mode, and settings. Transport, PiP and
/// recording stay on the bars; this menu holds the actions that would crowd
/// the immersive top strip.
///
/// [shortcuts] is the page's own live bindings, so the help row opens the
/// same sheet the `?` key does — not an empty one. [cleanScreen] shows the
/// immersive room's clean-screen switch when not null, flipping through
/// [onCleanScreen]; null leaves the row out (the layouts with no overlay to
/// clean have nothing for it to say). [onOpenChat] shows the chat's door —
/// the row that opens the talk's drawer (the immersive room's only door,
/// its send bar having gone away); null leaves the row out.
Future<void> showRoomMore(
  BuildContext context, {
  required List<RoomShortcutBinding> shortcuts,
  bool? cleanScreen,
  ValueChanged<bool>? onCleanScreen,
  VoidCallback? onOpenChat,
  bool? controlsLocked,
  VoidCallback? onToggleControlsLock,
  bool captureAndLockOnSurface = false,
}) {
  final canDockSwitcher = RoomLayoutScope.maybeOf(context)?.canDockSwitcher ?? false;
  return showPlayerMoreContainer(
    context,
    content: (context, {required labeled}) => _RoomMoreContent(
      shortcuts: shortcuts,
      cleanScreen: cleanScreen,
      onCleanScreen: onCleanScreen,
      onOpenChat: onOpenChat,
      controlsLocked: controlsLocked,
      onToggleControlsLock: onToggleControlsLock,
      captureAndLockOnSurface: captureAndLockOnSurface,
      canDockSwitcher: canDockSwitcher,
    ),
  );
}

/// The container's content, the shape every player's more panel answers to:
/// the shared action tiles ([PlayerMoreTiles]) over the settings as the
/// component library's own list — [DsListSection] holding [DsListRow]s, each
/// row with its icon, value and trailing control, a choice opening the shared
/// choice panel — so no row chrome is hand-drawn here.
final class _RoomMoreContent extends ConsumerWidget {
  const _RoomMoreContent({
    required this.shortcuts,
    this.cleanScreen,
    this.onCleanScreen,
    this.onOpenChat,
    this.controlsLocked,
    this.onToggleControlsLock,
    this.captureAndLockOnSurface = false,
    this.canDockSwitcher = false,
  });

  /// The page's live key bindings, for the help row's sheet.
  final List<RoomShortcutBinding> shortcuts;

  /// The immersive room's clean-screen state; null hides the row.
  final bool? cleanScreen;

  /// Flips the clean-screen state.
  final ValueChanged<bool>? onCleanScreen;

  /// Opens the chat's drawer (the immersive room's only door); null hides
  /// the row.
  final VoidCallback? onOpenChat;

  final bool? controlsLocked;

  final VoidCallback? onToggleControlsLock;

  /// Whether the capture and the controls lock already float on the picture's
  /// own edge (the portrait room's right-middle verbs); the list then leaves
  /// both rows out rather than offer the same verb twice.
  final bool captureAndLockOnSurface;

  /// Captured from the caller's [RoomLayoutScope] before the modal route opens:
  /// the modal itself sits above the page's subtree.
  final bool canDockSwitcher;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final room = ref.watch(roomProvider);
    final detail = room.room;
    final settings = ref.watch(playbackSettingsProvider);
    final sleepMinutes = ref.watch(sleepTimerProvider).minutes;
    final shortcutsHelp = ref.watch(platformRuntimeProvider).environment.runtime.formFactor != FormFactor.phone;
    // The choice panels' pick closures run after the more panel is gone, so
    // they hold the notifiers, not this widget's ref.
    final roomNotifier = ref.read(roomProvider.notifier);
    final playbackSettingsController = ref.read(playbackSettingsProvider.notifier);
    // The chat door's local: a field's null-promotion does not reach into
    // the row's closure.
    final openChat = onOpenChat;
    final toggleLock = onToggleControlsLock;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s12,
      children: [
        // What the panel does, over what it sets: the share circles, then the
        // picture's destinations, each in its own hue.
        PlayerMoreTiles(
          tiles: [
            PlayerMoreTile(
              color: PlayerMoreHues.share,
              icon: DsIcons.share2,
              label: t.room.share,
              onTap: detail == null ? null : () => unawaited(shareRoom(context, detail)),
            ),
            PlayerMoreTile(
              color: PlayerMoreHues.copyLink,
              icon: DsIcons.link,
              label: t.room.copyLink,
              onTap: detail == null ? null : () => unawaited(copyRoomLink(context, detail)),
            ),
            PlayerMoreTile(
              color: PlayerMoreHues.openExternal,
              icon: DsIcons.appWindow,
              label: t.room.openExternal,
              onTap: detail == null ? null : () => unawaited(openRoomExternally(context, detail)),
            ),
            PlayerMoreTile(
              color: PlayerMoreHues.cast,
              icon: DsIcons.cast,
              label: t.player.cast,
              onTap: room.lines.isEmpty
                  ? null
                  : () => unawaited(
                      showCastDialog(
                        context,
                        line: room.lines[room.lineIndex.clamp(0, room.lines.length - 1)],
                        title: detail?.content.title,
                      ),
                    ),
            ),
            PlayerMoreTile(
              color: PlayerMoreHues.switchOver,
              icon: DsIcons.arrowLeftRight,
              label: t.room.switchRoom,
              onTap: detail == null
                  ? null
                  : () {
                      if (canDockSwitcher) {
                        Navigator.of(context).pop();
                        ref.read(roomSwitcherDockedProvider.notifier).show();
                        return;
                      }
                      unawaited(showRoomSwitcher(context, current: detail));
                    },
            ),
            PlayerMoreTile(
              color: PlayerMoreHues.audio,
              icon: DsIcons.headphones,
              label: room.audioOnly ? t.player.restoreVideo : t.player.audioOnlyMode,
              lit: room.audioOnly,
              onTap: () => unawaited(ref.read(roomProvider.notifier).setAudioOnly(value: !room.audioOnly)),
            ),
          ],
        ),
        // 设计稿的三组行: the room itself, what the playback does, what
        // remains — the tile grid above carries the destinations, the groups
        // carry the settings in the order a viewer looks for them.
        DsListSection(
          header: Text(t.room.moreGroupRoom),
          children: [
            if (!captureAndLockOnSurface && (room.handle?.canCaptureScreenshot ?? false))
              DsListRow(
                title: Text(t.player.screenshot),
                leading: const DsIcon(DsIcons.camera),
                onPressed: () {
                  final capture = room.handle;
                  if (capture != null) unawaited(takeRoomScreenshot(context, ref, capture));
                },
              ),
            if (!captureAndLockOnSurface && toggleLock != null)
              DsListRow(
                title: Text(controlsLocked == true ? t.room.unlockControls : t.room.lockControls),
                leading: DsIcon(controlsLocked == true ? DsIcons.unlock : DsIcons.lock),
                onPressed: () {
                  Navigator.of(context).pop();
                  toggleLock();
                },
              ),
            // The chat's door: the row closes the menu first — the drawer it
            // opens is a page surface, not another sheet on the stack.
            if (openChat != null)
              DsListRow(
                title: Text(t.room.chatTitle),
                leading: const DsIcon(DsIcons.messageCircle),
                onPressed: () {
                  Navigator.of(context).pop();
                  openChat();
                },
              ),
            // The room card's facts, from the one container every shape
            // reaches: a TV's bar has no info verb of its own, so the menu
            // is where its 详情 lives.
            DsListRow(
              title: Text(t.room.details),
              leading: const DsIcon(DsIcons.info),
              showChevron: true,
              onPressed: () {
                Navigator.of(context).pop();
                unawaited(showRoomDetails(context));
              },
            ),
            // This room's recording and its finished takes, on a panel of
            // their own: the same surface the chat side's 录制 tab carries,
            // reached here so the capture and its files never need the chat
            // drawer opened first. Settings inside goes to the recorder's
            // settings page, the centre to the queue and every room's files.
            DsListRow(
              title: Text(t.room.tabRecording),
              leading: const DsIcon(DsIcons.disc),
              showChevron: true,
              onPressed: () {
                Navigator.of(context).pop();
                unawaited(showRoomRecordManager(context));
              },
            ),
            DsListRow(
              title: Text(t.player.sleep),
              leading: const DsIcon(DsIcons.timer),
              detail: Text(sleepMinutes == null ? t.player.sleepOff : asmrSleepDurationLabel(t, sleepMinutes)),
              showChevron: true,
              // The timer's panel takes the menu's place: the menu puts
              // itself away first, per the sheet's own traffic.
              onPressed: () {
                Navigator.of(context).pop();
                unawaited(showRoomSleepTimer(context));
              },
            ),
          ],
        ),
        DsListSection(
          header: Text(t.room.moreGroupPlayback),
          children: [
            // The bars' auto-hide pace: the row opens its own choice panel —
            // 常显, then the three delays — where the pick lands like every
            // other choice in the menu.
            DsListRow(
              title: Text(t.settings.controlsAutoHide),
              leading: const DsIcon(DsIcons.clock),
              detail: Text(
                settings.controlsAutoHideSeconds == 0
                    ? t.settings.controlsAutoHideAlways
                    : t.settings.controlsAutoHideValue(count: settings.controlsAutoHideSeconds),
              ),
              showChevron: true,
              onPressed: () => unawaited(
                showPlayerChoicePanel(
                  context,
                  title: t.settings.controlsAutoHide,
                  options: [
                    for (final seconds in const [0, 2, 4, 6])
                      PlayerChoiceOption(
                        // The detail row's own phrasing, so the menu's picks
                        // read "4 秒" like the row above them, not "4 s".
                        label: seconds == 0
                            ? t.settings.controlsAutoHideAlways
                            : t.settings.controlsAutoHideValue(count: seconds),
                        selected: settings.controlsAutoHideSeconds == seconds,
                        onPick: () => unawaited(playbackSettingsController.setControlsAutoHideSeconds(seconds)),
                      ),
                  ],
                ),
              ),
            ),
            // The flying layer's switch, where a strip too narrow to carry
            // the pair still reaches it: the same one read the bar's glyph.
            DsListRow(
              title: Text(t.common.danmakuOn),
              leading: const DsIcon(DsIcons.messageSquare),
              trailing: DsSwitch(
                value: settings.danmakuVisible,
                onChanged: (value) => unawaited(playbackSettingsController.setDanmakuVisible(value: value)),
              ),
            ),
            // The immersive room's clean screen: the overlay chat and the
            // composer bar give way to the picture alone, and a small pill
            // floating at the picture's side takes them back. A layout with
            // no overlay carries no row for it.
            if (cleanScreen case final clean? when onCleanScreen != null)
              DsListRow(
                title: Text(t.room.cleanScreen),
                leading: const DsIcon(DsIcons.eyeOff),
                detail: Text(t.room.cleanScreenDesc, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: DsSwitch(value: clean, onChanged: onCleanScreen),
              ),
            DsListRow(
              title: Text(t.room.quality),
              leading: const DsIcon(DsIcons.hd),
              detail: room.quality == null ? null : Text(room.quality!.displayLabel),
              showChevron: true,
              onPressed: room.qualities.isEmpty
                  ? null
                  : () => unawaited(
                      showPlayerChoicePanel(
                        context,
                        title: t.room.quality,
                        options: [
                          for (final option in room.qualities)
                            PlayerChoiceOption(
                              label: option.displayLabel,
                              selected: option == (room.quality ?? room.qualities.first),
                              onPick: () => unawaited(roomNotifier.selectQuality(option)),
                            ),
                        ],
                      ),
                    ),
            ),
            DsListRow(
              title: Text(t.player.line),
              leading: const DsIcon(DsIcons.route),
              detail: room.lines.isEmpty
                  ? null
                  : Text(t.player.lineNumber(n: room.lineIndex.clamp(0, room.lines.length - 1) + 1)),
              showChevron: true,
              onPressed: room.lines.isEmpty
                  ? null
                  : () => unawaited(
                      showPlayerChoicePanel(
                        context,
                        title: t.player.line,
                        options: [
                          for (final (index, line) in room.lines.indexed)
                            PlayerChoiceOption(
                              label: roomLineShortLabel(t, line, index),
                              detail: roomLineDetail(line),
                              selected: index == room.lineIndex,
                              onPick: () => unawaited(roomNotifier.selectLine(index)),
                            ),
                        ],
                      ),
                    ),
            ),
            DsListRow(
              title: Text(t.settings.fit),
              leading: const DsIcon(DsIcons.scaling),
              detail: Text(fitLabels(t)[settings.fit.index]),
              showChevron: true,
              onPressed: () => unawaited(
                showPlayerChoicePanel(
                  context,
                  title: t.settings.fit,
                  options: [
                    for (final option in PlaybackFit.values)
                      PlayerChoiceOption(
                        label: fitLabels(t)[option.index],
                        selected: option == settings.fit,
                        onPick: () => unawaited(playbackSettingsController.setFit(option)),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        DsListSection(
          header: Text(t.room.moreGroupOther),
          children: [
            if (shortcutsHelp)
              DsListRow(
                title: Text(t.room.shortcutsHelp),
                leading: const DsIcon(DsIcons.keyboard),
                showChevron: true,
                onPressed: () => unawaited(showRoomShortcuts(context, shortcuts)),
              ),
          ],
        ),
        const SizedBox(height: DsSpace.s12),
      ],
    );
  }
}

/// The line's words in the choice panel: the platform's own label when it
/// reads as one, the position otherwise (Bilibili labels a line
/// `host|protocol|format|codec`, which never belongs on a row).
String roomLineShortLabel(Translations t, LivePlayLine line, int index) {
  final own = (line.lineLabel ?? '').trim();
  if (own.isEmpty || own.contains('|') || own.length > 14) return t.player.lineNumber(n: index + 1);
  return own;
}

/// What a line is, under its name in the panel: the container and the codec,
/// the two facts a viewer compares lines by.
String roomLineDetail(LivePlayLine line) {
  final format = switch (line.format) {
    LiveStreamFormat.mpegts => 'MPEG-TS',
    LiveStreamFormat.webrtc => 'WebRTC',
    _ => line.format.name.toUpperCase(),
  };
  final codec = switch (line.codec) {
    LiveStreamCodec.avc => 'H.264',
    LiveStreamCodec.hevc => 'H.265',
    LiveStreamCodec.av1 => 'AV1',
    LiveStreamCodec.vp9 => 'VP9',
    LiveStreamCodec.unknown || null => '',
  };
  return codec.isEmpty ? format : '$format · $codec';
}
