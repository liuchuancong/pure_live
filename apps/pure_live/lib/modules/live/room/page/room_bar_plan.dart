/// What the live room's bottom bars carry at a given width.
///
/// The room's bar is one line at every width: it never folds a second row
/// under itself, the way the video pages' bars do. So what does not fit one
/// line has to be decided — by the bar's own width, the box it is laid out in,
/// since a stage beside a dragged-out chat column is narrow inside a wide
/// window. The fixed verbs always stay; the stream's catalogues are what give,
/// fewest first, and every one that leaves the bar is already a row of the
/// more container. The arithmetic lives here, apart from the widgets, so the
/// widths are pinned by tests.
library;

import 'dart:math' as math;

import 'package:pure_live/shared/player/player_pip_chrome.dart' show playerPipGap, playerPipPillExtent;

/// The stream's catalogues a bar carries.
enum RoomBarCatalogues {
  /// Quality, the line and the picture's fit.
  all,

  /// Quality and the line — the two a viewer reaches for when the picture is
  /// wrong. The fit waits in the more container.
  qualityAndLine,

  /// Quality alone, the first thing a viewer looks for.
  quality,

  /// The picture's fit alone: the compact window's strip, where it has always
  /// been the one that stayed.
  fitOnly,

  /// None. Every catalogue is in the more container.
  none;

  /// Whether this bar carries the quality.
  bool get hasQuality => switch (this) {
    RoomBarCatalogues.all || RoomBarCatalogues.qualityAndLine || RoomBarCatalogues.quality => true,
    RoomBarCatalogues.fitOnly || RoomBarCatalogues.none => false,
  };

  /// Whether it carries the line.
  bool get hasLine => switch (this) {
    RoomBarCatalogues.all || RoomBarCatalogues.qualityAndLine => true,
    RoomBarCatalogues.quality || RoomBarCatalogues.fitOnly || RoomBarCatalogues.none => false,
  };

  /// Whether it carries the picture's fit.
  bool get hasFit => switch (this) {
    RoomBarCatalogues.all || RoomBarCatalogues.fitOnly => true,
    RoomBarCatalogues.qualityAndLine || RoomBarCatalogues.quality || RoomBarCatalogues.none => false,
  };
}

/// The gap the room's bars put between two controls.
const double _gap = 4;

/// One catalogue with its words: the padding on both sides, a label at its
/// longest common length and the chevron that says a list opens.
const double _chip = 46 + 16 + 4 + 12; // 78

/// The picture's fit alone, whose names are short — 适应, 拉伸, Contain — so
/// its budget already holds the air a longer label needs.
const double _fitChip = 32 + 16 + 4 + 12 + 8; // 72

/// A little air over each sum, for a name a little longer than its budget.
const double _air = 16;

/// The width from which the room's bar is the wide tier: the volume slider
/// beside the mute pill, the window fullscreen beside the fullscreen button.
const double _wide = 720;

/// One reading of the room's full bar — the page, the window fullscreen and the
/// system fullscreen all lay the same bar.
final class RoomBarPlan {
  const RoomBarPlan({required this.volumeSlider, required this.windowFullscreen, required this.catalogues});

  /// The level rides the bar; below the wide tier the mute pill alone names
  /// the sound, and the wheel, the drag and the arrows still move it.
  final bool volumeSlider;

  /// The desktop's window fullscreen, beside the fullscreen button.
  final bool windowFullscreen;

  /// The stream's catalogues on the bar.
  final RoomBarCatalogues catalogues;
}

/// The room's fixed verbs below the wide tier — play, the refresh and the
/// mute pill; the danmaku pair and the gap before its catalogues; the
/// fullscreen button; the two gaps between the three groups — with a control
/// [control] wide.
///
/// [windowVerb] adds the desktop's window fullscreen beside the fullscreen
/// button, with its gap.
double _roomFixed(double control, {bool windowVerb = false}) {
  final controls = windowVerb ? 7 : 6;
  return controls * control + controls * _gap;
}

/// The width from which [chips] catalogues fit beside them: the fixed verbs,
/// the chips and the gaps between them, and the air.
double _chipsFrom(double control, int chips, {bool windowVerb = false}) =>
    _roomFixed(control, windowVerb: windowVerb) + chips * _chip + (chips - 1) * _gap + _air;

/// The width from which the picture's fit fits alone beside them.
double _fitFrom(double control) => _roomFixed(control) + _fitChip + _gap;

/// The room's bar [barWidth] wide — its own width, inside its padding — with a
/// control [control] wide: `PlayerBarTier.controlFootprint`, the control's own
/// size or the platform's tap target where that is larger (a phone gives a
/// 40 px control 44).
///
/// [narrowWindow] is the compact layout's window: a phone's, or a desktop
/// window under the compact breakpoint. Its strip keeps the picture's fit
/// alone, as it always has; only a strip too narrow for even that sends it to
/// the more container.
///
/// [desktop] is a window the desktop's own fullscreen driver can fill — the
/// window fullscreen verb is a dead button anywhere else, whatever the width.
RoomBarPlan roomBarPlan({
  required double barWidth,
  required bool narrowWindow,
  required double control,
  required bool desktop,
}) {
  final wide = barWidth >= _wide;
  final windowFullscreen = desktop && !narrowWindow && barWidth >= _roomFixed(control, windowVerb: true);
  // The compact window's strip keeps the fit alone; a window wide enough for
  // the layout's columns keeps the catalogues by the order a viewer reaches
  // for them, the fit last. They sit past the fixed verbs, the window verb
  // included where it is on the bar.
  final RoomBarCatalogues catalogues;
  if (narrowWindow) {
    catalogues = barWidth >= _fitFrom(control) ? RoomBarCatalogues.fitOnly : RoomBarCatalogues.none;
  } else if (barWidth >= _chipsFrom(control, 3, windowVerb: windowFullscreen)) {
    catalogues = RoomBarCatalogues.all;
  } else if (barWidth >= _chipsFrom(control, 2, windowVerb: windowFullscreen)) {
    catalogues = RoomBarCatalogues.qualityAndLine;
  } else if (barWidth >= _chipsFrom(control, 1, windowVerb: windowFullscreen)) {
    catalogues = RoomBarCatalogues.quality;
  } else {
    catalogues = RoomBarCatalogues.none;
  }
  // The window fullscreen stays on every desktop bar that can hold it. It
  // used to leave with the level below the wide tier, and a window of 600 to
  // 1080 — most of a half-screen room — had no way into the mode at all: the
  // more container does not carry it, and the verb belongs beside the
  // fullscreen button it shares a corner with. A compact window keeps it off:
  // a window that small has nothing to fill.
  return RoomBarPlan(volumeSlider: wide, windowFullscreen: windowFullscreen, catalogues: catalogues);
}

/// The stage width under which the identity capsule drops to its dense form.
///
/// Below it the full capsule — the back arrow, the avatar, two lines of name,
/// the worded follow pill and the facts' chevron — leaves its name four
/// characters or fewer once the tool cluster has its corner (a 390 px phone
/// would show two). The follow verb then keeps its glyph alone and the facts
/// wait in the more container, which buys the name its width back.
const double _capsuleDense = 420;

/// One reading of the identity capsule at a stage width.
final class RoomCapsulePlan {
  const RoomCapsulePlan({required this.dense});

  /// The follow verb is a glyph alone and the facts' chevron is off.
  final bool dense;

  /// Whether the worded follow pill rides the capsule.
  bool get followLabel => !dense;

  /// Whether the facts' chevron rides the capsule.
  bool get chevron => !dense;
}

/// The identity capsule on a stage [stageWidth] wide.
RoomCapsulePlan roomCapsulePlan({required double stageWidth}) => RoomCapsulePlan(dense: stageWidth < _capsuleDense);

/// The compact chrome's streamer name: how many pixels of it the window has
/// room for, in a window [width] wide with a top control [control] wide.
///
/// Zero hides the name and leaves the avatar. The name sits between the exit
/// arrow and the avatar on one side and the close pill on the other; past
/// cap a longer name is cut there, so a wide window keeps a
/// one-line identity instead of a banner.
double roomCompactNameMax({required double width, required double control}) {
  const cap = 160.0;
  // Both pills' padding, the avatar, the three gaps inside the left pill and
  // the one between the pills, and the window's two insets.
  const chrome = 76.0;
  final room = width - 2 * control - chrome;
  // Under two characters a name is a smudge: the avatar says it better.
  if (room < 28) return 0;
  return math.min(room, cap);
}

/// The compact window's bar: what the picture-in-picture window keeps at its
/// width, in the order the chrome draws it — transport, sound, level, danmaku,
/// frame copy, capture and audio mode. A control that does not fit is skipped;
/// a later, narrower control may still fit.
///
/// A running take carries its clock only where the whole offered bar fits with
/// it; below that width it keeps the dot alone. The pin is reserved first where
/// it fits, then sits at the bar's end.
///
/// The way back to the room is not on this bar: it leads the top-left pill
/// with the streamer's name, and the close is the top-right's.
final class RoomPipBarPlan {
  const RoomPipBarPlan({
    required this.play,
    required this.mute,
    required this.danmaku,
    required this.record,
    required this.audioOnly,
    required this.screenshot,
    required this.volumeSlider,
    required this.recordingTimer,
  });

  /// Play and pause.
  final bool play;

  /// The mute pill.
  final bool mute;

  /// The flying layer's switch.
  final bool danmaku;

  /// The capture: its button, or the indicator while a take runs.
  final bool record;

  /// The audio mode.
  final bool audioOnly;

  /// A frame copy — only where the backend can capture one.
  final bool screenshot;

  /// The level, beside the mute pill.
  final bool volumeSlider;

  /// The take's clock beside the red dot. A window that cannot carry the
  /// clock keeps the dot alone: that something is recording is the whole news
  /// there.
  final bool recordingTimer;
}

/// One control of the compact window's bar — the desktop's, the only platform
/// that lays this window out itself.
const double _control = 40;

/// The level: its slider is wider than a control. The gap before it is the
/// take's, like every other verb's.
const double _pipSlider = 88;

/// What the take's clock adds to the indicator's plain control box.
const double _pipClock = 44;

/// The indicator's dot alone, in its pill.
const double _pipDot = 30;

/// The width of a complete row, glass and gaps included.
double _pipRowExtent(List<double> controls) {
  var width = 0.0;
  for (final control in controls) {
    final pill = playerPipPillExtent(_control, extent: control);
    width += width == 0 ? pill : playerPipGap + pill;
  }
  return width;
}

/// The compact window's bar [barWidth] wide — its own width, inside its
/// padding. [canScreenshot] is the backend's answer: without it the frame copy
/// is never offered, whatever the width. [recording] is a take in flight.
/// [hasPin] is the desktop's compact window, the one host with a z-order of
/// its own; the app's floating window sits above the page whatever.
RoomPipBarPlan roomPipBarPlan({
  required double barWidth,
  required bool canScreenshot,
  required bool recording,
  required bool hasPin,
}) {
  // The verbs in the order the chrome draws them. The pin is reserved first
  // where it fits; every later control is still tried after one that does not.
  var taken = 0.0;
  bool take(double content) {
    final pill = playerPipPillExtent(_control, extent: content);
    final room = taken == 0 ? pill : playerPipGap + pill;
    if (taken + room > barWidth) return false;
    taken += room;
    return true;
  }

  if (hasPin) take(_control);
  final recordingTimer =
      recording &&
      barWidth >=
          _pipRowExtent([
            if (hasPin) _control,
            _control,
            _control,
            _pipSlider,
            _control,
            if (canScreenshot) _control,
            _control + _pipClock,
            _control,
          ]);
  final play = take(_control);
  final mute = take(_control);
  final volumeSlider = take(_pipSlider);
  final danmaku = take(_control);
  final screenshot = canScreenshot && take(_control);
  final running = recording && take(recordingTimer ? _control + _pipClock : _pipDot);
  final armed = !recording && take(_control);
  final audioOnly = take(_control);
  return RoomPipBarPlan(
    play: play,
    mute: mute,
    danmaku: danmaku,
    record: running || armed,
    audioOnly: audioOnly,
    screenshot: screenshot,
    volumeSlider: volumeSlider,
    recordingTimer: recordingTimer,
  );
}
