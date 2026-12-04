import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:live_log/live_log.dart';
import 'package:media_core_logging/media_core_logging.dart' as media;
import 'package:pure_live/app/logging/app_log.dart' show appLog;

/// Bridges the media core's log hub into the app's [appLog] tree.
///
/// Uses `info` in debug builds and `warning` in profile/release builds so
/// shipping playback does not pay debug formatting or extra native property
/// read-backs on every option apply.
void installMediaCoreLogBridge() {
  media.MediaCoreLog.configure(
    level: kDebugMode ? media.LogLevel.info : media.LogLevel.warning,
    sink: _forward,
  );
}

final Map<media.LogCategory, LiveLog> _views = {};

void _forward(media.PlayerLogRecord record) {
  (_views[record.category] ??= appLog.forCategory('media_core.${record.category.name}')).log(
    _levelOf(record.level),
    record.message,
    fields: record.fields,
    error: record.error,
    stackTrace: record.stackTrace,
  );
}

LogLevel _levelOf(media.LogLevel level) => switch (level) {
  media.LogLevel.trace => LogLevel.trace,
  media.LogLevel.debug => LogLevel.debug,
  media.LogLevel.info => LogLevel.info,
  media.LogLevel.warning => LogLevel.warning,
  media.LogLevel.error => LogLevel.error,
  media.LogLevel.critical => LogLevel.fatal,
  // Not a record level; the arm only completes the switch.
  media.LogLevel.nothing => LogLevel.off,
};
