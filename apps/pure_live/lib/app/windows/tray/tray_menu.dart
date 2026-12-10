import 'package:live_shell/live_shell.dart' show TrayAction, TrayDivider, TrayEntry, TrayHeading, TraySubmenu;
import 'package:pure_live/app/providers/window/tray/tray_playback.dart';
import 'package:pure_live/l10n/translations.dart' show t;
import 'package:pure_live/shared/enums/app_module.dart';
import 'package:pure_live/shared/enums/navigation_item.dart';

/// One recording that the runtime engine currently owns.
typedef TrayRecordingStatus = ({String id, String title});

/// The menu-relevant part of one module's download queue.
typedef TrayDownloadStatus = ({AppModule module, int total, int active, int resumable});

/// Builds the native menu from narrow, immutable status records.
List<TrayEntry> composeTrayMenu({
  required List<TrayPlaybackSession> sessions,
  required AppModule module,
  required List<TrayRecordingStatus> recordings,
  required TrayDownloadStatus? downloads,
  required bool muted,
}) {
  final entries = <TrayEntry>[
    TrayAction(id: 'show', label: t.settings.trayShow),
    TrayAction(id: 'hide', label: t.settings.trayHide),
    TrayAction(id: 'newWindow', label: t.common.newWindow),
  ];
  if (recordings.isNotEmpty) {
    entries
      ..add(const TrayDivider())
      ..add(
        TrayHeading(
          id: 'recordingStatus',
          label: t.settings.trayRecordingCount(count: recordings.length),
        ),
      );
    for (final recording in recordings) {
      entries.add(
        TrayAction(id: 'recording.stop.${recording.id}', label: '${t.settings.trayStopRecording} · ${recording.title}'),
      );
    }
    if (recordings.length > 1) {
      entries.add(TrayAction(id: 'recording.stopAll', label: t.settings.trayStopAllRecordings));
    }
    entries.add(TrayAction(id: 'recording.open', label: t.settings.trayRecordingCenter));
  }
  if (sessions.isNotEmpty) {
    entries.add(const TrayDivider());
    if (sessions.length == 1) {
      final session = sessions.single;
      entries
        ..add(TrayHeading(id: 'nowPlaying', label: t.settings.trayNowPlaying))
        ..addAll(_sessionActions(session));
    } else {
      entries.add(
        TraySubmenu(
          id: 'playingSessions',
          label: t.settings.trayPlayingCount(count: sessions.length),
          children: [
            for (final session in sessions)
              TraySubmenu(
                id: 'playing.${session.id}',
                label: session.snapshot.title,
                children: _sessionActions(session),
              ),
          ],
        ),
      );
    }
    // The one-press answer to a sound the viewer cannot find: rooms in their
    // own windows, the pages under the tray and the floating mini window all
    // close at once.
    entries.add(TrayAction(id: 'playback.stopAll', label: t.settings.trayStopAllPlayback));
  }
  final download = downloads;
  if (download != null && download.total > 0) {
    entries
      ..add(const TrayDivider())
      ..add(
        TraySubmenu(
          id: 'downloads',
          label: '${t.settings.trayDownloads} · ${download.total}',
          children: [
            TrayAction(id: 'downloads.open', label: _downloadsFor(download.module).label(t)),
            TrayAction(id: 'downloads.pauseAll', label: t.settings.trayPauseAll, enabled: download.active > 0),
            TrayAction(id: 'downloads.resumeAll', label: t.settings.trayResumeAll, enabled: download.resumable > 0),
          ],
        ),
      );
  }
  entries
    ..add(const TrayDivider())
    ..add(TrayAction(id: 'moduleHome', label: t.settings.trayModuleHome));
  if ((module == AppModule.live || module == AppModule.iptv) && recordings.isEmpty) {
    entries.add(TrayAction(id: 'recording.open', label: t.settings.trayRecordingCenter));
  }
  entries
    ..add(TrayAction(id: 'toggleSound', label: muted ? t.settings.traySoundOn : t.settings.traySoundOff))
    ..add(const TrayDivider())
    ..add(TrayAction(id: 'quit', label: t.settings.closeQuit));
  return entries;
}

List<TrayEntry> _sessionActions(TrayPlaybackSession session) {
  final snapshot = session.snapshot;
  return [
    TrayAction(id: _actionId(session, TrayPlaybackAction.show), label: t.settings.trayOpenPlayer),
    for (final action in TrayPlaybackAction.values)
      if (action != TrayPlaybackAction.show && snapshot.actions.contains(action))
        TrayAction(
          id: _actionId(session, action),
          label: _actionLabel(action, snapshot),
          enabled: !snapshot.disabled.contains(action),
        ),
  ];
}

String _actionId(TrayPlaybackSession session, TrayPlaybackAction action) => 'play.${session.id}.${action.name}';

String _actionLabel(TrayPlaybackAction action, TrayPlaybackSnapshot snapshot) => switch (action) {
  TrayPlaybackAction.show => t.settings.trayOpenPlayer,
  TrayPlaybackAction.togglePlay => snapshot.playing ? t.player.pause : t.player.play,
  TrayPlaybackAction.mute => snapshot.muted ? t.player.unmute : t.player.mute,
  TrayPlaybackAction.screenshot => t.player.screenshot,
  TrayPlaybackAction.previous => t.music.previous,
  TrayPlaybackAction.next => t.music.next,
  TrayPlaybackAction.previousPart => t.settings.trayPreviousPart,
  TrayPlaybackAction.nextPart => t.settings.trayNextPart,
  TrayPlaybackAction.previousEpisode => t.settings.trayPreviousEpisode,
  TrayPlaybackAction.nextEpisode => t.settings.trayNextEpisode,
  TrayPlaybackAction.rewind => t.settings.trayRewind,
  TrayPlaybackAction.forward => t.settings.trayForward,
  TrayPlaybackAction.openQueue => t.settings.trayOpenQueue,
  TrayPlaybackAction.openGuide => t.settings.trayOpenGuide,
  TrayPlaybackAction.openChat => t.settings.trayOpenChat,
  TrayPlaybackAction.startRecording => t.settings.trayStartRecording,
  TrayPlaybackAction.stopRecording => t.settings.trayStopRecording,
  TrayPlaybackAction.close => t.settings.trayClosePlayer,
};

/// Parses a playback menu id without exposing player objects across windows.
({String sessionId, TrayPlaybackAction action})? parsePlaybackMenuId(String id) {
  if (!id.startsWith('play.')) return null;
  final separator = id.lastIndexOf('.');
  if (separator <= 'play.'.length) return null;
  final action = TrayPlaybackAction.values.where((value) => value.name == id.substring(separator + 1)).firstOrNull;
  if (action == null) return null;
  return (sessionId: id.substring('play.'.length, separator), action: action);
}

NavigationItem _downloadsFor(AppModule module) => switch (module) {
  AppModule.vod => NavigationItem.vodDownloads,
  AppModule.huya => NavigationItem.huyaDownloads,
  AppModule.music => NavigationItem.musicDownloads,
  AppModule.hongguo => NavigationItem.hongguoDownloads,
  AppModule.live || AppModule.iptv || AppModule.biliMusic => NavigationItem.record,
};
