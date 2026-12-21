import 'package:flutter/scheduler.dart' show SchedulerBinding, SchedulerPhase;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;
import 'package:pure_live/app/background/settings/background_settings.dart' show backgroundSettingsProvider;
import 'package:pure_live/app/providers/browse/refresh/refresh_settings_providers.dart'
    show followsAutoRefreshProvider, historyLimitProvider, maxConcurrentRefreshProvider;
import 'package:pure_live/app/providers/browse/settings/browse_settings_providers.dart'
    show browseLayoutProvider, browseSettingsProvider;
import 'package:pure_live/app/providers/browse/thumbnails/thumbnail_refresh_provider.dart'
    show thumbnailRefreshProvider;
import 'package:pure_live/app/providers/cache/cache.dart' show liveCacheSettingsProvider;
import 'package:pure_live/app/providers/device/auto_shutdown/auto_shutdown_provider.dart' show autoShutdownProvider;
import 'package:pure_live/app/providers/device/display/display_refresh_rate_provider.dart'
    show displayRefreshRateProvider, matchVideoFrameRateProvider;
import 'package:pure_live/app/providers/device/screen_on/keep_screen_on_provider.dart' show keepScreenOnProvider;
import 'package:pure_live/app/providers/navigation/visibility/nav_visibility_providers.dart' show navMenuProvider;
import 'package:pure_live/app/providers/network/mirror/github_mirror_provider.dart' show githubMirrorProvider;
import 'package:pure_live/app/providers/network/network/network_providers.dart' show proxySettingsProvider;
import 'package:pure_live/app/providers/player/backend/player_backend_providers.dart' show playerKernelBackendProvider;
import 'package:pure_live/app/providers/settings/log/log_settings_provider.dart' show logSettingsProvider;
import 'package:pure_live/app/providers/settings/shell/shell_settings_provider.dart'
    show roomWindowsProvider, shellWindowSettingsProvider;
import 'package:pure_live/app/providers/settings/splash/splash_settings_provider.dart' show splashSettingsProvider;
import 'package:pure_live/app/providers/settings/storage/storage_folder_provider.dart'
    show storageFolderOverridesProvider;
import 'package:pure_live/app/providers/settings/sync/settings_sync.dart' show settingsRevisionProvider;
import 'package:pure_live/app/providers/settings/update/update_settings_provider.dart' show updateSettingsProvider;
import 'package:pure_live/app/providers/theme/dynamic_color/dynamic_color_provider.dart'
    show dynamicColorProvider, dynamicColorSeedProvider;
import 'package:pure_live/app/providers/theme/text_scale/text_scale_provider.dart' show textScaleFactorProvider;
import 'package:pure_live/features/account/douyu_cookie/douyu_cookie_saved_at.dart' show douyuCookieSavedAtProvider;
import 'package:pure_live/features/backup/backup.dart';
import 'package:pure_live/features/settings/playback/tuning/better_player_tuning.dart' show betterPlayerTuningProvider;
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/modules/bilimusic/eq/bilimusic_eq.dart' show biliMusicEqProvider;
import 'package:pure_live/modules/bilimusic/library/bilimusic_library.dart' show biliMusicLibraryProvider;
import 'package:pure_live/modules/bilimusic/search/bilimusic_search.dart' show biliMusicSearchHistoryProvider;
import 'package:pure_live/modules/bilimusic/settings/bilimusic_settings.dart' show biliMusicSettingsProvider;
import 'package:pure_live/modules/hongguo/cards/hongguo_card_settings.dart' show hongguoCardSettingsProvider;
import 'package:pure_live/modules/hongguo/feeds/hongguo_series_detail.dart' show hongguoSeriesRailWidthProvider;
import 'package:pure_live/modules/hongguo/hongguo.dart';
import 'package:pure_live/modules/huya/huya.dart' show huyaBatchProvider;
import 'package:pure_live/modules/huya/video/huya_video.dart'
    show huyaFollowedUploadersProvider, huyaSearchHistoryProvider, huyaVideoColumnWidthProvider;
import 'package:pure_live/modules/iptv/iptv.dart';
import 'package:pure_live/modules/live/areas/areas/areas_controller.dart' show areaLayoutProvider;
import 'package:pure_live/modules/live/favorites/favorites.dart';
import 'package:pure_live/modules/live/recorder/recorder.dart';
import 'package:pure_live/modules/live/search/search.dart';
import 'package:pure_live/modules/live/shield/shield.dart';
import 'package:pure_live/modules/music/browse/search/music_search_settings.dart' show musicSearchSettingsProvider;
import 'package:pure_live/modules/music/browse/swaps/music_source_swaps.dart' show musicSourceSwapsProvider;
import 'package:pure_live/modules/music/music.dart';
import 'package:pure_live/modules/music/playback/eq/config/music_eq_config.dart' show musicEqProvider;
import 'package:pure_live/modules/music/playback/eq/presets/music_eq_custom_presets.dart'
    show musicCustomPresetsProvider;
import 'package:pure_live/modules/music/playback/open_api/music_open_api.dart'
    show musicOpenApiGateProvider, musicOpenApiLanProvider, musicOpenApiPortProvider;
import 'package:pure_live/modules/music/settings/music_ui_settings.dart'
    show musicPlayerModeProvider, musicUiSettingsProvider;
import 'package:pure_live/modules/music/sources/registry/music_source_prefs.dart' show musicSourcePrefsProvider;
import 'package:pure_live/modules/music/sync/server/music_sync_server.dart'
    show
        musicSyncServerAuthCodeProvider,
        musicSyncServerGateProvider,
        musicSyncServerLanProvider,
        musicSyncServerPortProvider,
        musicSyncServerStatusProvider;
import 'package:pure_live/modules/vod/login/vod_app_login.dart' show vodAppSessionProvider;
import 'package:pure_live/modules/vod/vod.dart';
import 'package:pure_live/shared/shared.dart';

/// Settings providers a window rebuilds after the values changed underneath
/// its controllers. Navigation state (selected module/site/branch) is
/// deliberately absent: windows are independent there.
///
/// Also absent is `windowSizeProvider` — its controller is the window's own
/// size tracker, started once at boot, so a restored `window.width`/
/// `window.height` lands on the next start rather than resizing mid-session.
final List<ProviderOrFamily> kSettingsProviders = [
  playbackSettingsProvider,
  // The per-module players' auto-hide delay and volume: reads its prefs once
  // in build(), so a restore or another window's write needs this rebuild.
  modulePlaybackSettingsProvider,
  danmakuStyleProvider,
  danmakuFrameRateProvider,
  danmakuFixedTopProvider,
  danmakuFixedBottomProvider,
  danmakuFixedDurationProvider,
  danmakuTapInteractionProvider,
  danmakuLongPressInteractionProvider,
  danmakuHoldProvider,
  danmakuRepeatProvider,
  chatShowGiftsProvider,
  chatGiftsAboveTierProvider,
  superChatIncludesMembershipProvider,
  danmakuShowGiftsProvider,
  detectClipboardRoomsProvider,
  chatCollapsedProvider,
  pipDanmakuScaleProvider,
  floatingWindowSettingsProvider,
  shieldRulesProvider,
  danmakuFilterProvider,
  browseLayoutProvider,
  browseSettingsProvider,
  roomCardSettingsProvider,
  roomSwitcherLayoutProvider,
  autoRoomSwitchProvider,
  portraitSwipeSwitchProvider,
  showUnplayableProvider,
  audienceMetricProvider,
  audiencePolicyProvider,
  toolOrderProvider,
  backgroundSettingsProvider,
  proxySettingsProvider,
  githubMirrorProvider,
  followsAutoRefreshProvider,
  liveAlertSettingsProvider,
  maxConcurrentRefreshProvider,
  thumbnailRefreshProvider,
  liveCacheSettingsProvider,
  storageFolderOverridesProvider,
  logSettingsProvider,
  historyLimitProvider,
  playerKernelBackendProvider,
  playerTuningProvider,
  recordingSettingsProvider,
  followTagsProvider,
  iptvUpdateIntervalProvider,
  iptvBrowseSettingsProvider,
  iptvRecentProvider,
  iptvRemindersProvider,
  iptvAutoSyncProvider,
  iptvUserAgentProvider,
  iptvEpgProvider,
  vodQualityProvider,
  vodPlaybackSettingsProvider,
  vodFavouritesProvider,
  vodHistoryProvider,
  hongguoAccountProvider,
  hongguoLibraryProvider,
  hongguoSearchProvider,
  hongguoSettingsProvider,
  hongguoDanmakuSettingsProvider,
  hongguoDecoderLessonsProvider,
  musicPlaybackSettingsProvider,
  musicLyricsSettingsProvider,
  musicDesktopLyricsSettingsProvider,
  musicDownloadSettingsProvider,
  musicSourcesProvider,
  musicFavouritesProvider,
  musicRecentProvider,
  musicPlaylistsProvider,
  musicDislikesProvider,
  musicLyricOverridesProvider,
  musicSearchHistoryProvider,
  musicLocalProvider,
  searchHistoryProvider,
  searchExcludedProvider,
  webdavAccountsProvider,
  webdavAutoBackupSettingsProvider,
  webdavAutoBackupMetaProvider,
  autoShutdownProvider,
  navMenuProvider,
  sitesDisplayProvider,
  sitesOrderProvider,
  twitchLanguagesProvider,
  tvMenuExpandedProvider,
  youtubeAllChatProvider,
  preferH264Provider,
  douyuForceRenewProvider,
  douyuCookieSavedAtProvider,
  shellWindowSettingsProvider,
  roomWindowsProvider,
  keepScreenOnProvider,
  displayRefreshRateProvider,
  matchVideoFrameRateProvider,
  dynamicColorProvider,
  dynamicColorSeedProvider,
  splashSettingsProvider,
  textScaleFactorProvider,
  updateSettingsProvider,
  // The controllers this pass had left out: the music module's own (its
  // sources' swaps, the equaliser and its presets, the player's mode and
  // surface choices, the open API and the sync server), the danmaku save
  // formats, the areas page's layout and the two stations' card designs and
  // download settings. Each reads a pref once and has to rebuild when a
  // restore or another window writes it.
  //
  // The download queues themselves stay out — vod, huya, hongguo, wallpaper,
  // like the music queue: they own live transfers, so an invalidate here cuts
  // running downloads mid-transfer, and the only writer of a queue's own key
  // is the queue (those keys stay out of the backup document for the same
  // reason). Each queue hears the settings it follows through its own
  // ref.listen — vod and hongguo subscribe to their retry and retry-delay
  // settings; huya and the wallpaper queue read no settings at all.
  musicSourceSwapsProvider,
  musicEqProvider,
  musicCustomPresetsProvider,
  musicUiSettingsProvider,
  musicPlayerModeProvider,
  musicOpenApiGateProvider,
  musicOpenApiLanProvider,
  musicOpenApiPortProvider,
  musicSyncProvider,
  musicSyncServerAuthCodeProvider,
  musicSyncServerGateProvider,
  musicSyncServerLanProvider,
  musicSyncServerPortProvider,
  musicSyncServerStatusProvider,
  danmakuSaveFormatsProvider,
  areaLayoutProvider,
  hongguoCardSettingsProvider,
  vodCardSettingsProvider,
  vodDownloadSettingsProvider,
  hongguoDownloadQualityProvider,
  hongguoDownloadRetryProvider,
  hongguoDownloadRetryDelayProvider,
  hongguoDownloadSettingsProvider,
  vodDownloadQualityProvider,
  vodDownloadRetryProvider,
  vodDownloadRetryDelayProvider,
  vodDownloadDanmakuProvider,
  // The stations' own prefs readers this pass had left out: the huya video's
  // column choice, the live search's picked surface, the vod app session,
  // the vod search words and the seasons' checkpoints.
  huyaBatchProvider,
  huyaFollowedUploadersProvider,
  huyaSearchHistoryProvider,
  huyaVideoColumnWidthProvider,
  // The BiliMusic station's plain pref readers: its settings, sound-effect
  // chain and library each read their key once in build(), so a restore or
  // another window's write needs this rebuild (each also watches its own key,
  // the iptv browse switches' rule). The station's playback controller and
  // its download queue stay out — the reasons live on the gate's exemption
  // list.
  biliMusicSettingsProvider,
  biliMusicEqProvider,
  biliMusicLibraryProvider,
  musicLibraryMutationSinkProvider,
  searchProvider,
  vodAppSessionProvider,
  vodSearchHistoryProvider,
  vodSeasonProgressProvider,
  // The readers the gate could not see while it read only hand-written
  // provider declarations: since the move to riverpod_generator a provider is
  // written into the library's part, so a controller added after it was never
  // probed. Each reads its pref once and has to rebuild when a restore or
  // another window writes it — the Better Player tuning and each module's
  // recipe, the BiliMusic search words, the hongguo episode rail's width, and
  // the music module's search settings, source registry and smart playlists.
  // The VOD local library reads its roots the same way; its rebuild rescans,
  // which is what a restored folder list needs (the music library's rule).
  betterPlayerTuningProvider,
  modulePlayerPresetsProvider,
  biliMusicSearchHistoryProvider,
  hongguoSeriesRailWidthProvider,
  musicSearchSettingsProvider,
  musicSourcePrefsProvider,
  musicSmartPlaylistsProvider,
  vodLocalProvider,
];

/// Marks the settings revision and rebuilds every cached settings provider.
///
/// Call after a change made by another window, or by a writer that bypasses
/// the controllers (a backup restore): the controllers must read the new
/// values. A controller that just wrote its own change does not need this.
void refreshSettings(Ref ref) {
  void apply() {
    try {
      ref.read(settingsRevisionProvider.notifier).bump();
      for (final provider in kSettingsProviders) {
        try {
          ref.invalidate(provider);
        } on Object {
          // A provider that is not alive has nothing to rebuild.
        }
      }
    } on Object {
      // The caller's provider was disposed before the deferred pass ran.
    }
  }

  _afterBuild(apply);
}

/// [refreshSettings] from a widget, for actions whose writes bypass the
/// settings controllers — a restored backup, above all.
void refreshSettingsFromWidget(WidgetRef ref) {
  void apply() {
    try {
      ref.read(settingsRevisionProvider.notifier).bump();
      for (final provider in kSettingsProviders) {
        try {
          ref.invalidate(provider);
        } on Object {
          // A provider that is not alive has nothing to rebuild.
        }
      }
    } on Object {
      // The widget was disposed before the deferred pass ran.
    }
  }

  _afterBuild(apply);
}

/// Runs [apply] outside the frame's build/finalize phases: invalidating a
/// provider there is what Riverpod refuses as "tried to modify a provider
/// while the widget tree was building".
void _afterBuild(void Function() apply) {
  if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
    SchedulerBinding.instance.addPostFrameCallback((_) => apply());
  } else {
    apply();
  }
}
