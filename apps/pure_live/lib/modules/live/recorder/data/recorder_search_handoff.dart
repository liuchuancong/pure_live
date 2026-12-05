import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show NotifierProviderFamily;

/// The word the toolbar's search hands the recorder page: the page opens
/// the room search picker on it and adds the picked room as a task. Taken
/// once on arrival; null is nothing waiting.
final class RecorderSearchHandoffController extends Notifier<String?> {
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

/// The recorder page's handed search word.
final recorderSearchHandoffProvider = NotifierProvider<RecorderSearchHandoffController, String?>(
  RecorderSearchHandoffController.new,
);

/// The centre's page on screen: the tasks being managed, or the files they
/// produced.
enum RecorderCenterTab { tasks, files }

/// The centre's own page, published for the shell's toolbar.
final NotifierProviderFamily<RecorderCenterTabController, RecorderCenterTab, String> recorderCenterTabProvider =
    NotifierProvider.family<RecorderCenterTabController, RecorderCenterTab, String>(RecorderCenterTabController.new);

final class RecorderCenterTabController extends Notifier<RecorderCenterTab> {
  // The family arg keys the provider's state per recorder scope; the tab
  // itself starts at `tasks` for every scope, so the arg is accepted but
  // not read — the provider's own key does the isolation.
  RecorderCenterTabController(String _);

  @override
  RecorderCenterTab build() => RecorderCenterTab.tasks;

  /// Switches the centre's page.
  // ignore: use_setters_to_change_properties
  void set(RecorderCenterTab value) => state = value;
}
