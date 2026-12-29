/// The module's names for the shared shortcut table, kept for the callers
/// that still reach them through the station.
library;

import 'package:flutter/widgets.dart' show BuildContext, SingleActivator;
import 'package:pure_live/shared/player/shortcuts/player_shortcuts_table.dart';

/// Opens the watch page's cheat sheet — the `?` verb, the shared players'
/// sheet over the video pages' own table.
Future<void> showVodShortcuts(BuildContext context, {required bool tv, required bool windowFullscreen}) =>
    showPlayerShortcutsHelp(context, tv: tv, windowFullscreen: windowFullscreen);

/// The activators that fire the sheet — the same pair the table names, so
/// the key that opens the sheet is a key the sheet shows.
List<SingleActivator> vodShortcutsHelpActivators() => playerShortcutsHelpActivators();
