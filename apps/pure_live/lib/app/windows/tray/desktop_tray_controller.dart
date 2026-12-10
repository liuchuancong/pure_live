import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_shell/live_shell.dart' show TrayEntry, TrayIconState, WindowRole;
import 'package:live_shell_desktop/live_shell_desktop.dart' show DesktopMessageBus, DesktopTrayPlayback;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/navigation/module_navigation.dart' show kModuleNavigation;
import 'package:pure_live/app/providers/providers.dart';
import 'package:pure_live/app/routing/router/app_router.dart' show PopularRoute, RecorderRoute, appRouterProvider;
import 'package:pure_live/app/windows/context/app_window_context.dart' show appWindowContextProvider;
import 'package:pure_live/app/windows/tray/tray_menu.dart'
    show TrayDownloadStatus, TrayRecordingStatus, composeTrayMenu, parsePlaybackMenuId;
import 'package:pure_live/features/settings/settings.dart' show playbackSettingsProvider;
import 'package:pure_live/l10n/translations.dart' show t;
import 'package:pure_live/modules/hongguo/downloads/hongguo_downloads.dart';
import 'package:pure_live/modules/huya/downloads/huya_downloads.dart';
import 'package:pure_live/modules/live/recorder/engine/engine/recorder_engine.dart' show recorderEngineProvider;
import 'package:pure_live/modules/live/recorder/repository/recording_repository.dart' show recordingTasksProvider;
import 'package:pure_live/modules/music/library/downloads/music_downloads.dart' show musicDownloadsProvider;
import 'package:pure_live/modules/vod/downloads/vod_downloads.dart';
import 'package:pure_live/shared/enums/app_module.dart';
import 'package:pure_live/shared/enums/navigation_item.dart';

/// Connects native tray commands to shared tasks or one exact playback window.
final class DesktopTrayController {
  /// Creates a controller over the primary window's scope.
  DesktopTrayController(this.ref);

  final WidgetRef ref;

  /// The authoritative runtime recordings, newest repository row first.
  List<TrayRecordingStatus> get recordings {
    final engine = ref.read(recorderEngineProvider);
    return [
      for (final task in ref.read(recordingTasksProvider).tasks)
        if (engine.isRecording(task.id)) (id: task.id, title: task.roomTitle),
    ];
  }

  /// The selected module's queue counts; IPTV recording is not a download queue.
  TrayDownloadStatus? downloadsOf(AppModule module) {
    final (total, active, resumable) = switch (module) {
      AppModule.vod => _counts(
        ref.read(vodDownloadsProvider),
        active: (item) => item.phase == VodDownloadPhase.queued || item.phase == VodDownloadPhase.running,
        resumable: (item) => item.phase == VodDownloadPhase.paused || item.phase == VodDownloadPhase.failed,
      ),
      AppModule.huya => _counts(
        ref.read(huyaDownloadsProvider),
        active: (item) => item.phase == HuyaDownloadPhase.queued || item.phase == HuyaDownloadPhase.running,
        resumable: (item) => item.phase == HuyaDownloadPhase.paused || item.phase == HuyaDownloadPhase.failed,
      ),
      AppModule.hongguo => _counts(
        ref.read(hongguoDownloadsProvider),
        active: (item) => item.phase == HongguoDownloadPhase.queued || item.phase == HongguoDownloadPhase.running,
        resumable: (item) => item.phase == HongguoDownloadPhase.paused || item.phase == HongguoDownloadPhase.failed,
      ),
      AppModule.music => _counts(
        ref.read(musicDownloadsProvider),
        active: (task) =>
            task.status == audio.MusicDownloadStatus.queued ||
            task.status == audio.MusicDownloadStatus.running ||
            task.status == audio.MusicDownloadStatus.processing,
        resumable: (task) =>
            task.status == audio.MusicDownloadStatus.queued ||
            task.status == audio.MusicDownloadStatus.paused ||
            task.status == audio.MusicDownloadStatus.failed,
      ),
      AppModule.live || AppModule.iptv || AppModule.biliMusic => (0, 0, 0),
    };
    if (total == 0) return null;
    return (module: module, total: total, active: active, resumable: resumable);
  }

  /// Native menu contents, read afresh when the menu opens or a discrete state changes.
  List<TrayEntry> menu() => composeTrayMenu(
    sessions: ref.read(trayPlaybackRegistryProvider),
    module: ref.read(selectedModuleProvider),
    recordings: recordings,
    downloads: downloadsOf(ref.read(selectedModuleProvider)),
    muted: ref.read(playbackSettingsProvider).globalMute,
  );

  /// Recording has priority over playback, then the selected module's name.
  TrayIconState icon() {
    if (recordings.isNotEmpty) return TrayIconState.recording;
    if (ref.read(trayPlaybackRegistryProvider).any((session) => session.snapshot.playing)) {
      return TrayIconState.playing;
    }
    return TrayIconState.idle;
  }

  /// A short native tooltip without playback position or per-second state.
  String tooltip() {
    final recordings = this.recordings;
    if (recordings.isNotEmpty) return '${t.settings.trayRecording} · ${recordings.length}';
    final sessions = ref.read(trayPlaybackRegistryProvider);
    final playing = sessions.where((session) => session.snapshot.playing).toList();
    if (playing.isNotEmpty) {
      return playing.length == 1 ? playing.single.snapshot.title : t.settings.trayPlayingCount(count: playing.length);
    }
    return ref.read(selectedModuleProvider).label(t);
  }

  /// Runs one menu command. Playback commands carry only session identity and enum name.
  Future<void> execute(String id) async {
    final playback = parsePlaybackMenuId(id);
    if (playback != null) {
      final session = ref.read(trayPlaybackRegistryProvider).where((item) => item.id == playback.sessionId).firstOrNull;
      if (session == null) return;
      if (playback.action != TrayPlaybackAction.show &&
          (!session.snapshot.actions.contains(playback.action) ||
              session.snapshot.disabled.contains(playback.action))) {
        return;
      }
      if (session.viewId == ref.read(appWindowContextProvider).viewId) {
        await ref.read(trayPlaybackRegistryProvider.notifier).execute(session.id, playback.action);
      } else {
        DesktopMessageBus.instance.send(
          session.viewId,
          DesktopTrayPlayback(sessionId: session.id, action: playback.action.name),
        );
      }
      return;
    }
    switch (id) {
      case 'newWindow':
        await ref.read(secondaryWindowsProvider)?.open(role: WindowRole.panel);
      case 'playback.stopAll':
        await stopAllPlayback();
      case 'toggleSound':
        await ref
            .read(playbackSettingsProvider.notifier)
            .setGlobalMute(value: !ref.read(playbackSettingsProvider).globalMute);
      case 'moduleHome':
        _openDestination(kModuleNavigation[ref.read(selectedModuleProvider)]!.landing);
      case 'recording.open':
        _openDestination(NavigationItem.record);
      case 'downloads.open':
        _openDestination(_downloadDestination(ref.read(selectedModuleProvider)));
      case 'downloads.pauseAll':
        await _downloads(ref.read(selectedModuleProvider)).pauseAll();
      case 'downloads.resumeAll':
        await _downloads(ref.read(selectedModuleProvider)).resumeAll();
      case 'recording.stopAll':
        await stopRecordings();
      case final String id when id.startsWith('recording.stop.'):
        await ref.read(recorderEngineProvider).stop(id.substring('recording.stop.'.length));
    }
  }

  /// Stops every recording owned by the shared engine and keeps the finished files.
  Future<bool> stopRecordings() async {
    final engine = ref.read(recorderEngineProvider);
    Object? failure;
    StackTrace? failureStack;
    for (final recording in recordings) {
      try {
        await engine.stop(recording.id);
      } on Object catch (error, stackTrace) {
        failure ??= error;
        failureStack ??= stackTrace;
      }
    }
    if (failure != null) Error.throwWithStackTrace(failure, failureStack!);
    await engine.settle();
    return true;
  }

  /// Closes every registered playback session — the tray's one-press answer
  /// to a sound the viewer could not find: rooms in their own windows, the
  /// pages that hid with the window to the tray, and the floating mini
  /// window that no page owns any more.
  Future<void> stopAllPlayback() async {
    final sessions = ref.read(trayPlaybackRegistryProvider);
    final ownView = ref.read(appWindowContextProvider).viewId;
    for (final session in [...sessions]) {
      try {
        if (session.viewId == ownView) {
          await ref.read(trayPlaybackRegistryProvider.notifier).execute(session.id, TrayPlaybackAction.close);
        } else {
          DesktopMessageBus.instance.send(
            session.viewId,
            DesktopTrayPlayback(sessionId: session.id, action: TrayPlaybackAction.close.name),
          );
        }
      } on Object {
        // One dead surface must not keep the rest from stopping.
      }
    }
  }

  void _openDestination(NavigationItem destination) {
    if (destination == NavigationItem.record && ref.read(selectedModuleProvider) != AppModule.iptv) {
      ref.read(selectedModuleProvider.notifier).select(AppModule.live);
    }
    ref.read(selectedNavItemProvider.notifier).select(destination);
    final location = ref.read(selectedModuleProvider) == AppModule.live
        ? switch (destination) {
            NavigationItem.hot => const PopularRoute().location,
            NavigationItem.record => const RecorderRoute().location,
            _ => const PopularRoute().location,
          }
        : const PopularRoute().location;
    ref.read(appRouterProvider).go(location);
  }

  _DownloadActions _downloads(AppModule module) => switch (module) {
    AppModule.vod => _DownloadActions(
      ref.read(vodDownloadsProvider.notifier).pauseAll,
      ref.read(vodDownloadsProvider.notifier).resumeAll,
    ),
    AppModule.huya => _DownloadActions(
      ref.read(huyaDownloadsProvider.notifier).pauseAll,
      ref.read(huyaDownloadsProvider.notifier).resumeAll,
    ),
    AppModule.hongguo => _DownloadActions(
      ref.read(hongguoDownloadsProvider.notifier).pauseAll,
      ref.read(hongguoDownloadsProvider.notifier).resumeAll,
    ),
    AppModule.music => _DownloadActions(
      ref.read(musicDownloadsProvider.notifier).pauseAll,
      ref.read(musicDownloadsProvider.notifier).resumeAll,
    ),
    AppModule.live || AppModule.iptv || AppModule.biliMusic => _DownloadActions(() async {}, () async {}),
  };
}

final class _DownloadActions {
  const _DownloadActions(this.pauseAll, this.resumeAll);

  final Future<void> Function() pauseAll;
  final Future<void> Function() resumeAll;
}

(int, int, int) _counts<T>(List<T> tasks, {required bool Function(T) active, required bool Function(T) resumable}) =>
    (tasks.length, tasks.where(active).length, tasks.where(resumable).length);

NavigationItem _downloadDestination(AppModule module) => switch (module) {
  AppModule.vod => NavigationItem.vodDownloads,
  AppModule.huya => NavigationItem.huyaDownloads,
  AppModule.hongguo => NavigationItem.hongguoDownloads,
  AppModule.music => NavigationItem.musicDownloads,
  AppModule.live || AppModule.iptv || AppModule.biliMusic => NavigationItem.record,
};
