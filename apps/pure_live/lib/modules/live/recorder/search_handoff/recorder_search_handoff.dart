import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'recorder_search_handoff.g.dart';

/// The word the toolbar's search hands the recorder page: the page opens
/// the room search picker on it and adds the picked room as a task. Taken
/// once on arrival; null is nothing waiting.
@Riverpod(keepAlive: true, name: 'recorderSearchHandoffProvider')
final class RecorderSearchHandoffController extends _$RecorderSearchHandoffController {
  @override
  String? build() => null;

  /// Hands [word] to the recorder page (taken once on arrival).
  // ignore: use_setters_to_change_properties
  void hand(String word) => state = word;

  /// Takes the word (null when none was handed).
  String? take() {
    final word = state;
    state = null;
    return word;
  }
}

/// The centre's page on screen: the tasks being managed, or the files they
/// produced.
enum RecorderCenterTab { tasks, files }

/// The centre's own page, published for the shell's toolbar.
@Riverpod(keepAlive: true, name: 'recorderCenterTabProvider')
final class RecorderCenterTabController extends _$RecorderCenterTabController {
  // The family arg keys the provider's state per recorder scope; the tab
  // itself starts at `tasks` for every scope, so the arg is accepted but
  // not read — the provider's own key does the isolation.
  @override
  RecorderCenterTab build(String scope) => RecorderCenterTab.tasks;

  /// Switches the centre's page.
  // ignore: use_setters_to_change_properties
  void set(RecorderCenterTab value) => state = value;
}
