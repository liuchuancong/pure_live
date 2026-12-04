import 'dart:async';

import 'package:live_log/live_log.dart';
import 'package:test/test.dart';

void main() {
  group('LoggerConsoleSink', () {
    test('does not fabricate internal FanOutSink stack traces when record.stackTrace is null', () {
      final lines = <String>[];
      final fanOut = FanOutSink([const LoggerConsoleSink(colors: false, printEmojis: false)]);

      runZoned(
        () {
          fanOut.write(
            LogRecord(
              level: LogLevel.warning,
              category: 'network',
              message: 'connectionError',
              error: StateError('socket failed'),
            ),
          );
        },
        zoneSpecification: ZoneSpecification(
          print: (_, _, _, line) => lines.add(line),
        ),
      );

      final output = lines.join('\n');
      expect(output, contains('connectionError'));
      expect(output, contains('socket failed'));
      expect(output, isNot(contains('FanOutSink.write')));
      expect(output, isNot(contains('LoggerConsoleSink.write')));
    });

    test('still prints explicit record.stackTrace when provided', () {
      final lines = <String>[];
      final fanOut = FanOutSink([const LoggerConsoleSink(colors: false, printEmojis: false)]);
      final explicitTrace = StackTrace.fromString('#0      FakeCaller.run (package:example/fake.dart:42:7)');

      runZoned(
        () {
          fanOut.write(
            LogRecord(
              level: LogLevel.error,
              category: 'errors',
              message: 'boom',
              error: StateError('real error'),
              stackTrace: explicitTrace,
            ),
          );
        },
        zoneSpecification: ZoneSpecification(
          print: (_, _, _, line) => lines.add(line),
        ),
      );

      final output = lines.join('\n');
      expect(output, contains('real error'));
      expect(output, contains('FakeCaller.run'));
    });
  });
}
