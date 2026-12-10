import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/recorder/repository/recording_task.dart';

/// What a recording task looks like to the viewer, derived once for every
/// surface: the bar's pill and word, the centre's status row, its tone and
/// its sort order. The engine's own states plus the one fact only the
/// surfaces know — whether the take's file is gone — fold into one mapping
/// here, so two pages cannot drift into calling the same task different
/// things.
enum RecordingDisplayState {
  /// The engine is writing the room's stream.
  recording,

  /// The take's segments are being joined into its file.
  joining,

  /// The last session ended in an error; nothing usable was kept.
  failed,

  /// The take was saved once, and its file is gone — deleted from the
  /// player or the library.
  fileDeleted,

  /// A channel recording finished and its file was kept.
  saved,

  /// The subscription is disarmed; the task is kept.
  paused,

  /// The subscription is armed: the live check starts a take when the room
  /// goes live, and a finished session waits for the next one.
  waiting;

  /// Derives the state from the task's own facts.
  static RecordingDisplayState of(RecordingTask task) {
    if (task.postProcessing) return RecordingDisplayState.joining;
    if (task.state == RecordingTaskState.recording) return RecordingDisplayState.recording;
    if (task.state == RecordingTaskState.failed) return RecordingDisplayState.failed;
    // "The file is gone" describes a saved session only: the delete flow
    // writes the warning on a stopped row, and a re-armed subscription
    // (waiting) must not wear the badge — the card's own getter requires
    // the same stopped state.
    if (task.state == RecordingTaskState.stopped && task.warning == kRecordingFileDeletedWarning) {
      return RecordingDisplayState.fileDeleted;
    }
    if (task.isIptv) return RecordingDisplayState.saved;
    if (!task.enabled) return RecordingDisplayState.paused;
    return RecordingDisplayState.waiting;
  }

  /// Whether the bar's strip carries a word for the state: a paused
  /// subscription and a deleted take stay silent there — the plain disc
  /// reads as "not writing", and a word for every idle task would crowd
  /// the strip.
  bool get showsOnBar => switch (this) {
    joining || waiting || failed => true,
    _ => false,
  };

  /// The strip's and the row's colour word for the state.
  DsStatus get tone => switch (this) {
    RecordingDisplayState.joining => DsStatus.info,
    RecordingDisplayState.recording || RecordingDisplayState.failed => DsStatus.danger,
    RecordingDisplayState.saved => DsStatus.success,
    RecordingDisplayState.paused || RecordingDisplayState.fileDeleted => DsStatus.neutral,
    RecordingDisplayState.waiting => DsStatus.warning,
  };

  /// Which tasks sort first in the centre's subscription list: what is
  /// writing (or finishing) leads, then what is armed, then the failures,
  /// and the disarmed rooms last.
  int get sortRank => switch (this) {
    RecordingDisplayState.recording || RecordingDisplayState.joining => 0,
    RecordingDisplayState.fileDeleted || RecordingDisplayState.waiting || RecordingDisplayState.saved => 1,
    RecordingDisplayState.failed => 2,
    RecordingDisplayState.paused => 3,
  };

  /// The state in the viewer's words; [joinPercent] (0–100) tells how far
  /// a joining take got, the way the reference's badge does.
  String word(BuildContext context, {int? joinPercent}) => switch (this) {
    RecordingDisplayState.joining =>
      joinPercent == null
          ? context.t.recorder.stateProcessing
          : '${context.t.recorder.stateProcessing} ${joinPercent.clamp(0, 100)}%',
    RecordingDisplayState.recording => context.t.recorder.stateRecording,
    RecordingDisplayState.failed => context.t.recorder.stateFailed,
    RecordingDisplayState.fileDeleted => context.t.recorder.stateFileDeleted,
    RecordingDisplayState.saved => context.t.recorder.stateSaved,
    RecordingDisplayState.paused => context.t.recorder.statePaused,
    RecordingDisplayState.waiting => context.t.recorder.stateWaiting,
  };
}

/// The recording verbs' failure reasons, said in words. The engine answers
/// with its own vocabulary (`busy`, `recording-busy`, `cannot start: …`) —
/// fine for a log, but a toast that prints it reads like a bug, not a
/// message. Every reason the engine and the two toggles answer with maps
/// here; anything unknown falls to the generic failure word.
String recorderFailureText(Translations t, String reason) => switch (reason) {
  'no room' || 'gone' || 'no channel' => t.recorder.failureGone,
  'busy' || 'already recording' || 'recording-busy' => t.recorder.failureBusy,
  'nothing' || 'no line to record' || 'the room has no line to record' => t.recorder.failureNoLine,
  'the recordings store is not open' => t.recorder.failureStoreClosed,
  final String reason when reason.startsWith('too many recordings') => t.recorder.failureTooMany,
  'custom-ca' => t.recorder.failureCustomCa,
  'not recording' => t.recorder.failureNotRecording,
  final String reason when reason.startsWith('cannot start') => t.recorder.failureStartFailed,
  final String reason when reason.startsWith('cannot stop') => t.recorder.failureStopFailed,
  _ => t.recorder.failureGeneric,
};

/// One of the stable post-processing / capture warning codes as a viewer-facing
/// sentence, shared by the recorder centre and the room's recording tab.
String recorderWarningText(Translations t, String warning) => switch (warning) {
  'join-failed' => t.recorder.warningJoinFailed,
  'transcode-failed' => t.recorder.warningTranscodeFailed,
  'stale' => t.recorder.warningStaleProcessing,
  'disk-low' => t.recorder.warningDiskLow,
  'size-cap' => t.recorder.warningSizeCap,
  'canceled' => t.recorder.warningCanceled,
  'file-deleted' => t.recorder.warningFileDeleted,
  _ => t.recorder.warningFinalizeFailed,
};
