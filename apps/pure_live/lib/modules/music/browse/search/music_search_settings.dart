import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:pure_live/modules/music/browse/search/music_search.dart' show kMusicSearchHistoryLimit;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'music_search_settings.g.dart';

/// The preference the history limit is kept under.
const String kMusicSearchHistoryLimitKey = 'music.search.historyLimit';

/// The preference the result page size is kept under.
const String kMusicSearchPageSizeKey = 'music.search.pageSize';

/// The result page's row count, the module's own default.
const int kMusicSearchPageSize = 30;

/// The search page's own preferences: how many queries the history keeps
/// and how many rows one result page draws. Both follow lx-music's 视图
/// options — a viewer with a slow source wants shorter pages, one who
/// searches a lot wants a longer memory.
final class MusicSearchSettings {
  const MusicSearchSettings({required this.historyLimit, required this.pageSize});

  /// How many recent searches the page remembers; `0` keeps none.
  final int historyLimit;

  /// How many rows one result page draws.
  final int pageSize;

  MusicSearchSettings copyWith({int? historyLimit, int? pageSize}) =>
      MusicSearchSettings(historyLimit: historyLimit ?? this.historyLimit, pageSize: pageSize ?? this.pageSize);
}

/// The search preferences' store.
@Riverpod(keepAlive: true, name: 'musicSearchSettingsProvider')
final class MusicSearchSettingsController extends _$MusicSearchSettingsController {
  @override
  MusicSearchSettings build() => MusicSearchSettings(
    historyLimit: StoragePrefs.getInt(kMusicSearchHistoryLimitKey) ?? kMusicSearchHistoryLimit,
    pageSize: StoragePrefs.getInt(kMusicSearchPageSizeKey) ?? kMusicSearchPageSize,
  );

  /// Sets how many searches the history remembers; `0` clears it at once.
  Future<void> setHistoryLimit(int value) async {
    state = state.copyWith(historyLimit: value);
    await StoragePrefs.setInt(kMusicSearchHistoryLimitKey, value);
  }

  /// Sets the result page's row count.
  Future<void> setPageSize(int value) async {
    state = state.copyWith(pageSize: value);
    await StoragePrefs.setInt(kMusicSearchPageSizeKey, value);
  }
}
