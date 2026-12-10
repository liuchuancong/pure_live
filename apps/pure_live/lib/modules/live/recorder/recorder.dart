/// The recording centre: the engine that writes a session, the tasks and
/// settings it stores, the library of what it filed on disk, and the page the
/// viewer drives it from. Another module that records through this engine — the
/// IPTV one does — imports this barrel rather than reaching into the files, and
/// cuts the shared tree down to its own takes with the library pane's platform
/// scope.
library;

export 'covers/recording_covers.dart';
export 'engine/chat/recording_chat_writer.dart';
export 'engine/engine/recorder_engine.dart';
export 'engine/monitor/recording_monitor.dart';
export 'engine/resolver/stream_resolver.dart';
export 'library/recording_library.dart';
export 'library/recording_preview.dart';
export 'library_filter/recorder_library_filter.dart';
export 'pages/cards/recorder_card_parts.dart';
export 'pages/library_pane/recorder_library_pane.dart';
export 'pages/page/recorder_page.dart';
export 'platform_filter/recorder_platform_filter.dart';
export 'repository/recording_repository.dart';
export 'repository/recording_task.dart';
export 'search_handoff/recorder_search_handoff.dart';
export 'settings/recording_settings.dart';
