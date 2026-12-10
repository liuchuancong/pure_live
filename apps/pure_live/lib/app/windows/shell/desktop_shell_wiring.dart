import 'dart:async' show Timer, unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;
import 'dart:io' show exit;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_platform/live_platform.dart' show PlatformKind;
import 'package:live_shell/live_shell.dart'
    show
        DesktopShell,
        PixelRect,
        ShellSettings,
        TrayIconState,
        WindowGeometry,
        WindowHost,
        WindowRole,
        WindowStateStore;
import 'package:live_shell_desktop/live_shell_desktop.dart'
    show MultiViewWindowHost, ScreenRetrieverDisplays, TrayManagerHost;
import 'package:live_storage/live_storage.dart' show StoragePrefs, StorageStores;
import 'package:multiview_desktop/multiview_desktop.dart' show MultiViewDesktop;
import 'package:pure_live/app/logging/app_log.dart' show appLog;
import 'package:pure_live/app/providers/providers.dart';
import 'package:pure_live/app/routing/navigation/root_navigator.dart' show rootNavigatorKey;
import 'package:pure_live/app/windows/chrome/window_close_dialog.dart' show showCloseWindowDialog;
import 'package:pure_live/app/windows/shell/tray_recording_quit.dart' show confirmRecordingQuit;
import 'package:pure_live/app/windows/tray/desktop_tray_controller.dart' show DesktopTrayController;
import 'package:pure_live/features/settings/settings.dart' show playbackSettingsProvider;
import 'package:pure_live/modules/hongguo/downloads/hongguo_downloads.dart' show hongguoDownloadsProvider;
import 'package:pure_live/modules/huya/downloads/huya_downloads.dart' show huyaDownloadsProvider;
import 'package:pure_live/modules/live/recorder/engine/engine/recorder_engine.dart' show recorderEngineProvider;
import 'package:pure_live/modules/live/recorder/repository/recording_repository.dart' show recordingTasksProvider;
import 'package:pure_live/modules/music/library/downloads/music_downloads.dart' show musicDownloadsProvider;
import 'package:pure_live/modules/vod/downloads/vod_downloads.dart' show vodDownloadsProvider;

/// Starts the primary window's shell exactly once.
///
/// The window already exists when this runs (the app root calls it after the
/// first frame), so there is no registration gap to wait through and no
/// identity oracle: the view id is the identity.
Future<({DesktopShell shell, Future<void> Function() dispose})> startDesktopShell(WidgetRef ref) async {
  final log = appLog.forCategory('shell');
  final host = ref.read(windowHostProvider);
  if (host == null) {
    throw StateError('the desktop shell needs the primary window host');
  }
  final windows = ref.read(secondaryWindowsProvider);
  final platform = ref.read(platformRuntimeProvider).environment.runtime.kind;
  final tray = TrayManagerHost(
    iconAssets: const {
      TrayIconState.idle: 'assets/tray/pure_live_22.png',
      TrayIconState.playing: 'assets/tray/pure_live_playing_22.png',
      TrayIconState.recording: 'assets/tray/pure_live_recording_22.png',
      TrayIconState.attention: 'assets/tray/pure_live_attention_22.png',
    },
  );
  final trayController = DesktopTrayController(ref);
  DesktopShell? activeShell;
  var shellStarted = false;
  var disposed = false;
  Timer? refreshDebounce;
  void scheduleTrayRefresh() {
    if (disposed || refreshDebounce?.isActive == true) return;
    refreshDebounce = Timer(const Duration(milliseconds: 80), () async {
      if (disposed || !shellStarted) return;
      final shell = activeShell;
      if (shell == null) return;
      try {
        await shell.refreshTray();
      } on Object catch (error, stackTrace) {
        log.warning('the tray could not be refreshed', fields: {'error': '$error', 'stack': '$stackTrace'});
      }
    });
  }

  final recordingSubscription = ref.read(recorderEngineProvider).sessionChanges.listen((_) => scheduleTrayRefresh());
  ref
    ..listenManual(trayPlaybackRegistryProvider, (_, _) => scheduleTrayRefresh())
    ..listenManual(selectedModuleProvider, (_, _) => scheduleTrayRefresh())
    ..listenManual(
      recordingTasksProvider.select(
        (state) => state.tasks.map((task) => (id: task.id, title: task.roomTitle)).toList(),
      ),
      (_, _) => scheduleTrayRefresh(),
    )
    ..listenManual(playbackSettingsProvider.select((settings) => settings.globalMute), (_, _) {
      scheduleTrayRefresh();
    })
    ..listenManual(vodDownloadsProvider.select((items) => items.map((item) => item.phase).toList()), (_, _) {
      scheduleTrayRefresh();
    })
    ..listenManual(huyaDownloadsProvider.select((items) => items.map((item) => item.phase).toList()), (_, _) {
      scheduleTrayRefresh();
    })
    ..listenManual(hongguoDownloadsProvider.select((items) => items.map((item) => item.phase).toList()), (_, _) {
      scheduleTrayRefresh();
    })
    ..listenManual(musicDownloadsProvider.select((items) => items.map((item) => item.status).toList()), (_, _) {
      scheduleTrayRefresh();
    });
  // The plugin's window list includes this view; a peer is any other id.
  final selfViewId = host is MultiViewWindowHost ? host.viewId : null;
  bool hasPeer(List<int> ids) => selfViewId == null ? ids.isNotEmpty : ids.any((id) => id != selfViewId);

  // If closing the primary was turned into a hide because another window
  // existed, bring it back once the last peer goes away.
  var hiddenForPeers = false;
  final windowSet = MultiViewDesktop.allWindowIdsNotifier;
  void onWindowSetChanged() {
    if (!hiddenForPeers || hasPeer(windowSet.value)) return;
    hiddenForPeers = false;
    unawaited(_reveal(host));
  }

  windowSet.addListener(onWindowSetChanged);
  var listenersReleased = false;
  Future<void> releaseListeners() async {
    if (listenersReleased) return;
    listenersReleased = true;
    refreshDebounce?.cancel();
    windowSet.removeListener(onWindowSetChanged);
    await recordingSubscription.cancel();
  }

  final shell = DesktopShell(
    platform: platform,
    window: host,
    // Where the window's place is remembered: the shell records its frame
    // here as the viewer moves and resizes it (debounced), and the next
    // start reads it back, so the window opens where it was left.
    stateStore: _windowStateStore(),
    settings: () => ShellSettings(closeAction: storedCloseAction(), dontAskExit: storedDontAskExit()),
    confirmClose: platform == PlatformKind.macos
        ? null
        : ({required tray}) async {
            final context = rootNavigatorKey.currentContext;
            if (context == null) return (action: storedCloseAction(), remember: storedDontAskExit());
            return await showCloseWindowDialog(context, tray: tray);
          },
    exit: () async {
      try {
        // The tray is already gone by now, so a window that refuses to finish
        // its close would leave a process with no icon and no window: quit
        // must end the process even when the last close hangs.
        await host.destroy().timeout(const Duration(seconds: 2));
      } on Object {
        // Fall through to the exit below.
      }
      exit(0);
    },
    tray: tray,
    windows: windows,
    hasOtherWindows: () async {
      final others = hasPeer(MultiViewDesktop.allWindowViewIds);
      if (others) hiddenForPeers = true;
      return others;
    },
    // The displays a remembered frame is judged against. Without this the
    // shell's off-screen clamp runs against an empty list and a frame the
    // window manager parked off-screen — the minimise spot on Windows —
    // restores as-is: a start with the app "open" and nothing to see.
    readDisplays: () => const ScreenRetrieverDisplays().read(),
    confirmQuit: () async {
      final count = trayController.recordings.length;
      if (count == 0) return true;
      final context = rootNavigatorKey.currentContext;
      if (context == null) return false;
      if (!await confirmRecordingQuit(context, count: count)) return false;
      await trayController.stopRecordings();
      return true;
    },
    onMenuAction: (id) async {
      if (id == 'newWindow') {
        try {
          await windows?.open(role: WindowRole.panel);
        } on Object catch (error, stackTrace) {
          log.warning(
            'a new window could not be opened from the tray',
            fields: {'error': '$error', 'stack': '$stackTrace'},
          );
        }
        return;
      }
      try {
        await trayController.execute(id);
      } on Object catch (error, stackTrace) {
        log.warning('a tray command failed', fields: {'id': id, 'error': '$error', 'stack': '$stackTrace'});
      }
    },
    beforeQuit: () async {
      // Every watched window's players go quiet first: the dismiss pass
      // below destroys views whose widget trees may never unmount, and the
      // engines outlive the views until the process itself ends.
      ref.read(windowPlaybackGuardProvider).stopAll();
      // The room windows go first: their kernels and subscriptions must stop
      // before the one store behind them is closed. The shell's own dismiss
      // pass afterwards finds an already-empty set.
      await windows?.dismissAll();
      await ref.read(recorderEngineProvider).settle();
      try {
        await StorageStores.closeInstance();
      } on Object catch (error, stackTrace) {
        log.warning('storage could not close on quit', fields: {'error': '$error', 'stack': '$stackTrace'});
      }
    },
    menuEntries: trayController.menu,
    iconState: trayController.icon,
    tooltip: trayController.tooltip,
  );
  activeShell = shell;
  try {
    await shell.start();
  } on Object {
    disposed = true;
    await releaseListeners();
    await shell.dispose();
    await tray.dispose();
    rethrow;
  }
  shellStarted = true;
  if (!shell.hasTray) {
    log.warning('tray icon unavailable', fields: {'error': '${tray.createError}'});
  }
  return (
    shell: shell,
    dispose: () async {
      disposed = true;
      await releaseListeners();
      await shell.dispose();
    },
  );
}

Future<void> _reveal(WindowHost host) async {
  try {
    await host.show();
  } on Object {
    // The tray remains the way back.
  }
}

/// The prefs key the primary's geometry record lives under.
const String _windowGeometryKey = 'window.geometry';

/// The primary window's geometry store over the shared prefs.
WindowStateStore _windowStateStore() => WindowStateStore(
  save: (record) => StoragePrefs.setString(_windowGeometryKey, _encodeGeometry(record)),
  load: () async {
    final raw = StoragePrefs.getString(_windowGeometryKey);
    if (raw == null) return null;
    return _decodeGeometry(raw);
  },
);

String _encodeGeometry(WindowGeometry record) => jsonEncode(<String, Object?>{
  'left': record.frame.left,
  'top': record.frame.top,
  'width': record.frame.width,
  'height': record.frame.height,
  'maximized': record.maximized,
  if (record.displayId != null) 'displayId': record.displayId,
  'scaleFactor': record.scaleFactor,
});

/// The record [raw] holds, or null when it is not one this app can open (a
/// half-written document; the window then opens at its default place).
WindowGeometry? _decodeGeometry(String raw) {
  try {
    final json = jsonDecode(raw);
    if (json is! Map) return null;
    final left = json['left'];
    final top = json['top'];
    final width = json['width'];
    final height = json['height'];
    if (left is! int || top is! int || width is! int || height is! int) return null;
    final displayId = json['displayId'];
    final scaleFactor = json['scaleFactor'];
    return WindowGeometry(
      frame: PixelRect(left, top, width, height),
      maximized: json['maximized'] == true,
      displayId: displayId is String ? displayId : null,
      scaleFactor: scaleFactor is num ? scaleFactor.toDouble() : 1,
    );
  } on Object {
    return null;
  }
}
