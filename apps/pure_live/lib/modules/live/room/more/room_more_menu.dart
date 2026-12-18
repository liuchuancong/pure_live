import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_platform/live_platform.dart' show FormFactor;
import 'package:live_sites/live_sites.dart';
import 'package:media_core/media_core.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/room/chat/tabs/room_record_tab.dart' show showRoomRecordManager;
import 'package:pure_live/modules/live/room/controller/room_controller.dart';
import 'package:pure_live/modules/live/room/page/details/room_details.dart' show openRoomExternally;
import 'package:pure_live/modules/live/room/page/layout/room_layout_mode.dart' show RoomLayoutScope;
import 'package:pure_live/modules/live/room/page/player_surface/player_surface.dart' show toggleRoomPip;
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
///
/// [tileSheet] is the phone shape: the design's 4-column tile sheet led by
/// 画质 and 线路 (opened as bottom-sheet pickers), with the full list one
/// press away behind 播放器设置. [onMiniWindow] hands the room to the
/// app-level floating player.
Future<void> showRoomMore(
  BuildContext context, {
  required List<RoomShortcutBinding> shortcuts,
  bool? cleanScreen,
  ValueChanged<bool>? onCleanScreen,
  VoidCallback? onOpenChat,
  bool? controlsLocked,
  VoidCallback? onToggleControlsLock,
  bool captureAndLockOnSurface = false,
  bool tileSheet = false,
  VoidCallback? onMiniWindow,
  VoidCallback? onSwitchRoom,
}) {
  final canDockSwitcher = RoomLayoutScope.maybeOf(context)?.canDockSwitcher ?? false;
  if (tileSheet) {
    return showAppPanel<void>(
      context: context,
      presentation: DsPanelPresentation.bottom,
      builder: (sheetContext) => AppPanel(
        title: Text(sheetContext.t.common.more),
        minChildHeight: 0,
        child: _RoomPhoneMoreSheet(
          controlsLocked: controlsLocked,
          captureAndLockOnSurface: captureAndLockOnSurface,
          onToggleControlsLock: onToggleControlsLock,
          onMiniWindow: onMiniWindow,
          onSwitchRoom: onSwitchRoom,
          onOpenSettings: () {
            Navigator.of(sheetContext).pop();
            unawaited(
              showRoomPlayerSettings(
                context,
                shortcuts: shortcuts,
                controlsLocked: controlsLocked,
                onToggleControlsLock: onToggleControlsLock,
                captureAndLockOnSurface: captureAndLockOnSurface,
              ),
            );
          },
        ),
      ),
    );
  }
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

/// Opens the room's own player settings list — the preferences and room
/// management rows, without the More tiles: the phone More sheet's
/// 播放器设置 tile, so More and settings never mirror one container.
Future<void> showRoomPlayerSettings(
  BuildContext context, {
  required List<RoomShortcutBinding> shortcuts,
  bool? controlsLocked,
  VoidCallback? onToggleControlsLock,
  bool captureAndLockOnSurface = false,
}) {
  final canDockSwitcher = RoomLayoutScope.maybeOf(context)?.canDockSwitcher ?? false;
  return showPlayerMoreContainer(
    context,
    title: context.t.player.playerSettings,
    content: (context, {required labeled}) => _RoomMoreContent(
      shortcuts: shortcuts,
      controlsLocked: controlsLocked,
      onToggleControlsLock: onToggleControlsLock,
      captureAndLockOnSurface: captureAndLockOnSurface,
      canDockSwitcher: canDockSwitcher,
      settingsOnly: true,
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
    this.settingsOnly = false,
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

  /// The settings-only shape: room management and preferences rows, without
  /// the More action tiles or the picker rows already on the sheet/dock.
  final bool settingsOnly;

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
        if (!settingsOnly)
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
        DsListSection(
          children: [
            if (settingsOnly && detail != null) ...[
              DsListRow(
                title: Text(t.room.share),
                leading: const DsIcon(DsIcons.share2),
                onPressed: () => unawaited(shareRoom(context, detail)),
              ),
              DsListRow(
                title: Text(t.room.copyLink),
                leading: const DsIcon(DsIcons.link),
                onPressed: () => unawaited(copyRoomLink(context, detail)),
              ),
              DsListRow(
                title: Text(t.room.openExternal),
                leading: const DsIcon(DsIcons.appWindow),
                onPressed: () => unawaited(openRoomExternally(context, detail)),
              ),
            ],
            if (!settingsOnly && !captureAndLockOnSurface && (room.handle?.canCaptureScreenshot ?? false))
              DsListRow(
                title: Text(t.player.screenshot),
                leading: const DsIcon(DsIcons.camera),
                onPressed: () {
                  final capture = room.handle;
                  if (capture != null) unawaited(takeRoomScreenshot(context, ref, capture));
                },
              ),
            if (!settingsOnly && !captureAndLockOnSurface && toggleLock != null)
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
            if (!settingsOnly) ...[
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

/// The phone More sheet: the design's ten tiles in a four-column grid, with
/// 画质 and 线路 carrying their current choice. Picking those opens the
/// library's choice panel (a bottom sheet on the phone's width).
final class _RoomPhoneMoreSheet extends ConsumerWidget {
  const _RoomPhoneMoreSheet({
    required this.controlsLocked,
    required this.captureAndLockOnSurface,
    required this.onToggleControlsLock,
    required this.onMiniWindow,
    required this.onSwitchRoom,
    required this.onOpenSettings,
  });

  final bool? controlsLocked;
  final bool captureAndLockOnSurface;
  final VoidCallback? onToggleControlsLock;
  final VoidCallback? onMiniWindow;
  final VoidCallback? onSwitchRoom;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final room = ref.watch(roomProvider);
    final detail = room.room;
    final roomNotifier = ref.read(roomProvider.notifier);
    final quality = room.quality ?? (room.qualities.isEmpty ? null : room.qualities.first);
    final lineIndex = room.lineIndex.clamp(0, room.lines.isEmpty ? 0 : room.lines.length - 1);
    final line = room.lines.isEmpty ? null : room.lines[lineIndex];
    final pipAvailable = room.handle != null && ref.read(roomPresentationProvider.notifier).pipAvailable();
    final capture = room.handle;
    final lock = controlsLocked == true;
    final toggleLock = onToggleControlsLock;

    void pickQuality() {
      unawaited(
        showPlayerChoicePanel(
          context,
          title: t.room.quality,
          presentation: DsPanelPresentation.bottom,
          options: [
            for (final option in room.qualities)
              PlayerChoiceOption(
                label: option.displayLabel,
                selected: option == quality,
                onPick: () => unawaited(roomNotifier.selectQuality(option)),
              ),
          ],
        ),
      );
    }

    void pickLine() {
      unawaited(
        showPlayerChoicePanel(
          context,
          title: t.player.line,
          presentation: DsPanelPresentation.bottom,
          options: [
            for (final (index, option) in room.lines.indexed)
              PlayerChoiceOption(
                label: roomLineShortLabel(t, option, index),
                detail: roomLineDetail(option),
                selected: index == lineIndex,
                onPick: () => unawaited(roomNotifier.selectLine(index)),
              ),
          ],
        ),
      );
    }

    void switchRoom() {
      if (onSwitchRoom == null) return;
      Navigator.of(context).pop();
      onSwitchRoom!();
    }

    void cast() {
      if (room.lines.isEmpty) return;
      unawaited(showCastDialog(context, line: room.lines[lineIndex], title: detail?.content.title));
    }

    final tiles = <Widget>[
      _RoomPhoneMoreTile(
        icon: DsIcons.hd,
        label: t.room.quality,
        value: quality?.displayLabel,
        onTap: room.qualities.isEmpty ? null : pickQuality,
      ),
      _RoomPhoneMoreTile(
        icon: DsIcons.route,
        label: t.player.line,
        value: line == null ? null : roomLineShortLabel(t, line, lineIndex),
        onTap: room.lines.isEmpty ? null : pickLine,
      ),
      _RoomPhoneMoreTile(
        icon: DsIcons.arrowLeftRight,
        label: t.room.switchRoom,
        onTap: detail == null ? null : switchRoom,
      ),
      _RoomPhoneMoreTile(
        icon: room.audioOnly ? DsIcons.video : DsIcons.headphones,
        label: room.audioOnly ? t.player.restoreVideo : t.player.audioOnlyMode,
        lit: room.audioOnly,
        onTap: () => unawaited(roomNotifier.setAudioOnly(value: !room.audioOnly)),
      ),
      _RoomPhoneMoreTile(
        icon: DsIcons.pictureInPicture,
        label: t.player.pipOn,
        onTap: pipAvailable ? () => unawaited(toggleRoomPip(context, ref)) : null,
      ),
      _RoomPhoneMoreTile(
        icon: DsIcons.pictureInPicture2,
        label: t.common.miniWindow,
        onTap: onMiniWindow == null
            ? null
            : () {
                Navigator.of(context).pop();
                onMiniWindow!();
              },
      ),
      _RoomPhoneMoreTile(icon: DsIcons.cast, label: t.player.cast, onTap: room.lines.isEmpty ? null : cast),
      if (!captureAndLockOnSurface) ...[
        _RoomPhoneMoreTile(
          icon: DsIcons.camera,
          label: t.player.screenshot,
          onTap: capture == null || !capture.canCaptureScreenshot
              ? null
              : () => unawaited(takeRoomScreenshot(context, ref, capture)),
        ),
        _RoomPhoneMoreTile(
          icon: lock ? DsIcons.unlock : DsIcons.lock,
          label: lock ? t.room.unlockControls : t.room.lockControls,
          onTap: toggleLock == null
              ? null
              : () {
                  Navigator.of(context).pop();
                  toggleLock();
                },
        ),
      ],
      _RoomPhoneMoreTile(icon: DsIcons.settings, label: t.player.playerSettings, onTap: onOpenSettings),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const columns = 4;
        const spacing = 4.0;
        final width = (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: 6,
          children: [for (final tile in tiles) SizedBox(width: width, child: tile)],
        );
      },
    );
  }
}

final class _RoomPhoneMoreTile extends StatelessWidget {
  const _RoomPhoneMoreTile({required this.icon, required this.label, this.value, this.onTap, this.lit = false});

  final DsIconData icon;
  final String label;
  final String? value;
  final VoidCallback? onTap;
  final bool lit;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final enabled = onTap != null;
    return DsPressable(
      semanticLabel: value == null ? label : '$label $value',
      selected: enabled && lit,
      onPressed: onTap,
      builder: (context, states, _) {
        final focused = states.contains(WidgetState.focused);
        final hovered = states.contains(WidgetState.hovered) || focused;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
          decoration: BoxDecoration(
            color: hovered && enabled ? colors.hover : null,
            borderRadius: BorderRadius.circular(12),
          ),
          foregroundDecoration: focused
              ? BoxDecoration(
                  border: Border.all(color: colors.focus, width: 1.5),
                  borderRadius: BorderRadius.circular(12),
                )
              : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 7,
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: lit ? colors.selection : colors.accentTint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: DsIcon(
                  icon,
                  size: 20,
                  color: !enabled
                      ? colors.onDisabled
                      : lit
                      ? colors.onSelection
                      : colors.accentText,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.typography.caption.copyWith(
                  color: enabled ? colors.text : colors.textMuted,
                  fontWeight: FontWeight.w500,
                  height: 1.25,
                ),
              ),
              if (value != null)
                Text(
                  value!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.typography.caption.copyWith(fontSize: 11, color: colors.textSubtle, height: 1.2),
                ),
            ],
          ),
        );
      },
    );
  }
}
