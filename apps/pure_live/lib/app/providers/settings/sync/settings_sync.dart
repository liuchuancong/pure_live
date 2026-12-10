import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'settings_sync.g.dart';

/// The revision a window is on.
@Riverpod(keepAlive: true, name: 'settingsRevisionProvider')
final class SettingsRevisionController extends _$SettingsRevisionController {
  @override
  int build() => 0;

  /// Marks another window's setting change as applied.
  void bump() => state++;
}
