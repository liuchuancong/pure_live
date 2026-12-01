import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/foundation.dart' show debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pure_live/l10n/translations.g.dart';
import 'package:pure_live/modules/live/room/page/room_bar_plan.dart';
import 'package:pure_live/shared/player/player_bar_tier.dart';
import 'package:pure_live/shared/player/player_control_bar.dart';
import 'package:pure_live/shared/player/player_pip_chrome.dart';

/// The bars' arithmetic, pinned. The live room's bar is one line at every
/// width — it never folds a second row — so what it carries is decided in
/// room_bar_plan.dart, and a threshold that drifts shows as a red test before
/// it shows as a bar that overflows or drops a chip it had room for.

/// The box one bar control occupies: the desktop's 40, the phone's 44 — the
/// tap target the UI library puts around a control on a touch platform.
const _desktop = 40.0;
const _phone = 44.0;

/// How much a bar carries: a wider bar never carries less.
int _rank(RoomBarCatalogues catalogues) => switch (catalogues) {
  RoomBarCatalogues.none => 0,
  RoomBarCatalogues.quality || RoomBarCatalogues.fitOnly => 1,
  RoomBarCatalogues.qualityAndLine => 2,
  RoomBarCatalogues.all => 3,
};

/// Seven verbs as one figure, a bit each.
int _figure(List<bool> verbs) {
  var bits = 0;
  for (final on in verbs) {
    bits = (bits << 1) | (on ? 1 : 0);
  }
  return bits;
}

/// What the compact window's bar carries, in the order the plan names it.
int _pipBits(RoomPipBarPlan plan) =>
    _figure([plan.play, plan.mute, plan.danmaku, plan.record, plan.audioOnly, plan.screenshot, plan.volumeSlider]);

/// The figure of a bar carrying exactly the verbs named.
int _carrying({
  bool play = false,
  bool mute = false,
  bool danmaku = false,
  bool record = false,
  bool audioOnly = false,
  bool screenshot = false,
  bool volumeSlider = false,
}) => _figure([play, mute, danmaku, record, audioOnly, screenshot, volumeSlider]);

/// Every verb the compact window's bar can carry.
const _everything = 127;

Widget _button(String label) => PlayerBarButton(icon: DsIcons.play, label: label, onPressed: () {});

Widget _pipChrome(double width, RoomPipBarPlan plan) => TranslationProvider(
  child: MaterialApp(
    home: Align(
      alignment: Alignment.bottomCenter,
      child: SizedBox(
        width: width,
        height: 120,
        child: PlayerPipChrome(
          width: width,
          control: _desktop,
          windowHost: true,
          restoreLabel: 'restore',
          onRestore: () {},
          onClose: () {},
          onWake: () {},
          leading: _button('play'),
          onTogglePin: () {},
          verbs: [
            if (plan.mute) PlayerPipVerb(child: _button('mute')),
            if (plan.volumeSlider)
              PlayerPipVerb(
                extent: 88,
                child: SizedBox(width: 88, height: 40, child: Center(child: _button('volume'))),
              ),
            if (plan.danmaku) PlayerPipVerb(child: _button('danmaku')),
            if (plan.screenshot) PlayerPipVerb(child: _button('screenshot')),
            if (plan.record) PlayerPipVerb(child: _button('record')),
            if (plan.audioOnly) PlayerPipVerb(child: _button('audioOnly')),
          ],
        ),
      ),
    ),
  ),
);

/// The bar of a [stage] wide, laid the way the room's own bar lays it: the
/// same groups, gaps and padding, the catalogues at the width the plan
/// budgets for one, the control measured off the platform the test names.
/// [narrow] is the compact layout's window. The real groups are the surface's
/// private parts; this is their measure, built from the same controls.
Widget _roomBar(double stage, {required bool narrow}) {
  return MaterialApp(
    home: Center(
      child: SizedBox(
        width: stage,
        child: Builder(
          builder: (context) {
            final plan = roomBarPlan(
              barWidth: stage - 24,
              narrowWindow: narrow,
              // The measure the room's own bar takes.
              control: PlayerBarTier.controlFootprint(context),
              desktop: true,
            );
            final chips = switch (plan.catalogues) {
              RoomBarCatalogues.none => 0,
              RoomBarCatalogues.quality || RoomBarCatalogues.fitOnly => 1,
              RoomBarCatalogues.qualityAndLine => 2,
              RoomBarCatalogues.all => 3,
            };
            final chipWidth = plan.catalogues == RoomBarCatalogues.fitOnly ? 72.0 : 78.0;
            return PlayerControlBar(
              padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s8),
              child: PlayerBarRows(
                foldWidth: 0,
                start: Row(
                  spacing: DsSpace.s4,
                  children: [
                    _button('play'),
                    _button('refresh'),
                    _button('mute'),
                    if (plan.volumeSlider) const SizedBox(width: 96, height: 24),
                  ],
                ),
                middle: Row(
                  spacing: DsSpace.s4,
                  children: [
                    _button('danmaku'),
                    _button('danmaku settings'),
                    if (chips > 0)
                      Flexible(
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              spacing: DsSpace.s4,
                              children: [for (var i = 0; i < chips; i += 1) SizedBox(width: chipWidth, height: 32)],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                end: Row(
                  spacing: DsSpace.s4,
                  children: [if (plan.windowFullscreen) _button('window fullscreen'), _button('fullscreen')],
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

void main() {
  group('roomCapsulePlan — the identity capsule steps down at 420', () {
    test('the full capsule from 420, the dense one below it', () {
      expect(roomCapsulePlan(stageWidth: 419).dense, isTrue);
      expect(roomCapsulePlan(stageWidth: 420).dense, isFalse);
      expect(roomCapsulePlan(stageWidth: 1920).dense, isFalse);
    });

    test('the dense form keeps the follow and loses its word and the chevron', () {
      final dense = roomCapsulePlan(stageWidth: 360);
      final full = roomCapsulePlan(stageWidth: 452);
      expect((dense.followLabel, dense.chevron), (false, false));
      expect((full.followLabel, full.chevron), (true, true));
    });
  });

  group("roomCompactNameMax — the streamer's name in a small window", () {
    test('a wide window caps the name at 160, so the pill stays a pill', () {
      expect(roomCompactNameMax(width: 720, control: 40), 160);
      expect(roomCompactNameMax(width: 480, control: 40), 160);
    });

    test('what is left between the exit pill and the close pill', () {
      // The window less both pills' chrome and its insets.
      expect(roomCompactNameMax(width: 300, control: 40), 300 - 2 * 40 - 76);
      expect(roomCompactNameMax(width: 300, control: 44), 300 - 2 * 44 - 76);
    });

    test('too narrow for two characters: the avatar alone', () {
      expect(roomCompactNameMax(width: 200, control: 40), 200 - 156);
      expect(roomCompactNameMax(width: 183, control: 40), 0);
      expect(roomCompactNameMax(width: 140, control: 40), 0);
    });

    test('a wider window never shows less of the name', () {
      var last = 0.0;
      for (var width = 140.0; width <= 720; width += 1) {
        final name = roomCompactNameMax(width: width, control: 40);
        expect(name, greaterThanOrEqualTo(last), reason: 'at $width');
        last = name;
      }
    });
  });

  group('roomBarPlan — window capability is supplied by the layout facts', () {
    test('window fullscreen follows the desktop capability flag', () {
      const control = 40.0;
      final capable = roomBarPlan(barWidth: 840, narrowWindow: false, control: control, desktop: true);
      final incapable = roomBarPlan(barWidth: 840, narrowWindow: false, control: control, desktop: false);

      expect(capable.windowFullscreen, isTrue);
      expect(incapable.windowFullscreen, isFalse);
    });
  });

  group('roomBarPlan — one line, the catalogues step down', () {
    test('the wide tier is the one it was: the level from 720', () {
      for (final control in [_desktop, _phone]) {
        final below = roomBarPlan(barWidth: 719, narrowWindow: false, control: control, desktop: control == _desktop);
        final at = roomBarPlan(barWidth: 720, narrowWindow: false, control: control, desktop: control == _desktop);
        expect(below.volumeSlider, isFalse, reason: 'control $control');
        expect(at.volumeSlider, isTrue, reason: 'control $control');
      }
    });

    test('the window fullscreen is on every desktop bar that can hold it, whatever the tier', () {
      // The fixed verbs, a gap, and the verb's own box.
      const from = 7 * _desktop + 7 * 4;
      final below = roomBarPlan(barWidth: from - 1, narrowWindow: false, control: _desktop, desktop: true);
      final at = roomBarPlan(barWidth: from, narrowWindow: false, control: _desktop, desktop: true);
      expect(below.windowFullscreen, isFalse);
      expect(at.windowFullscreen, isTrue);
      // A 600 px window's bar (576) and a 1000 px window's beside a 340 px chat
      // column (636): both used to lose the verb below the wide tier.
      for (final width in [576.0, 636.0, 719.0, 2000.0]) {
        expect(
          roomBarPlan(barWidth: width, narrowWindow: false, control: _desktop, desktop: true).windowFullscreen,
          isTrue,
          reason: 'at $width',
        );
      }
    });

    test('nowhere else: a compact window has nothing to fill, another host no driver', () {
      expect(
        roomBarPlan(barWidth: 800, narrowWindow: true, control: _desktop, desktop: true).windowFullscreen,
        isFalse,
      );
      expect(
        roomBarPlan(barWidth: 2000, narrowWindow: false, control: _phone, desktop: false).windowFullscreen,
        isFalse,
      );
      expect(
        roomBarPlan(barWidth: 2000, narrowWindow: true, control: _phone, desktop: false).windowFullscreen,
        isFalse,
      );
    });

    test('three catalogues once their words fit beside the fixed verbs', () {
      // 264 on the desktop, 288 on a phone, plus the three chips and the air.
      for (final (control, from) in [(_desktop, 566.0), (_phone, 546.0)]) {
        expect(
          roomBarPlan(
            barWidth: from - 1,
            narrowWindow: false,
            control: control,
            desktop: control == _desktop,
          ).catalogues,
          RoomBarCatalogues.qualityAndLine,
          reason: 'control $control',
        );
        expect(
          roomBarPlan(barWidth: from, narrowWindow: false, control: control, desktop: control == _desktop).catalogues,
          RoomBarCatalogues.all,
          reason: 'control $control',
        );
        expect(
          roomBarPlan(barWidth: 2000, narrowWindow: false, control: control, desktop: control == _desktop).catalogues,
          RoomBarCatalogues.all,
          reason: 'control $control',
        );
      }
    });

    test('two below that: quality and line stay, the fit waits in the more container', () {
      for (final (control, from) in [(_desktop, 484.0), (_phone, 464.0)]) {
        expect(
          roomBarPlan(
            barWidth: from - 1,
            narrowWindow: false,
            control: control,
            desktop: control == _desktop,
          ).catalogues,
          RoomBarCatalogues.quality,
          reason: 'control $control',
        );
        expect(
          roomBarPlan(barWidth: from, narrowWindow: false, control: control, desktop: control == _desktop).catalogues,
          RoomBarCatalogues.qualityAndLine,
          reason: 'control $control',
        );
      }
    });

    test('one below that, none below that — every catalogue then in the more container', () {
      for (final (control, from) in [(_desktop, 402.0), (_phone, 382.0)]) {
        expect(
          roomBarPlan(
            barWidth: from - 1,
            narrowWindow: false,
            control: control,
            desktop: control == _desktop,
          ).catalogues,
          RoomBarCatalogues.none,
          reason: 'control $control',
        );
        expect(
          roomBarPlan(barWidth: from, narrowWindow: false, control: control, desktop: control == _desktop).catalogues,
          RoomBarCatalogues.quality,
          reason: 'control $control',
        );
      }
    });

    test("the compact window's strip keeps the picture's fit alone, as it always has", () {
      for (final control in [_desktop, _phone]) {
        expect(
          roomBarPlan(barWidth: 820, narrowWindow: true, control: control, desktop: control == _desktop).catalogues,
          RoomBarCatalogues.fitOnly,
          reason: 'control $control',
        );
      }
      // A 390 px phone's bar (366) still carries it; a 360 px phone's (336) and
      // a 320 px phone's (296) are too narrow for even that.
      expect(
        roomBarPlan(barWidth: 366, narrowWindow: true, control: _phone, desktop: true).catalogues,
        RoomBarCatalogues.fitOnly,
      );
      expect(
        roomBarPlan(barWidth: 336, narrowWindow: true, control: _phone, desktop: true).catalogues,
        RoomBarCatalogues.none,
      );
      expect(
        roomBarPlan(barWidth: 296, narrowWindow: true, control: _phone, desktop: true).catalogues,
        RoomBarCatalogues.none,
      );
    });

    test('each set is the one its name says', () {
      for (final catalogues in RoomBarCatalogues.values) {
        final carried = [catalogues.hasQuality, catalogues.hasLine, catalogues.hasFit];
        expect(carried, switch (catalogues) {
          RoomBarCatalogues.all => [true, true, true],
          RoomBarCatalogues.qualityAndLine => [true, true, false],
          RoomBarCatalogues.quality => [true, false, false],
          RoomBarCatalogues.fitOnly => [false, false, true],
          RoomBarCatalogues.none => [false, false, false],
        }, reason: catalogues.name);
      }
    });

    test('a wider bar never carries less, on either window or platform', () {
      for (final control in [_desktop, _phone]) {
        for (final narrow in [false, true]) {
          var last = 0;
          for (var width = 280.0; width <= 1000; width += 1) {
            final rank = _rank(
              roomBarPlan(
                barWidth: width,
                narrowWindow: narrow,
                control: control,
                desktop: control == _desktop,
              ).catalogues,
            );
            expect(rank, greaterThanOrEqualTo(last), reason: 'at $width, narrow $narrow, control $control');
            last = rank;
          }
        }
      }
    });
  });

  group('roomPipBarPlan — the compact window keeps what fits', () {
    test('the sizes the settings offer, and what each one carries', () {
      // The bar is the window less its 12 px padding on either side.
      RoomPipBarPlan at(double window) =>
          roomPipBarPlan(barWidth: window - 24, canScreenshot: true, recording: false, hasPin: true);

      expect(_pipBits(at(720)), _everything);
      expect(
        _pipBits(at(480)),
        _carrying(play: true, mute: true, volumeSlider: true, danmaku: true, record: true, screenshot: true),
      );
      expect(_pipBits(at(360)), _carrying(play: true, mute: true, volumeSlider: true, danmaku: true));
      expect(_pipBits(at(280)), _carrying(play: true, mute: true, volumeSlider: true));
      expect(_pipBits(at(200)), _carrying(play: true, mute: true));
      expect(_pipBits(at(140)), _carrying(play: true));
    });

    test('each verb arrives at the width its glass pill fits, and not one pixel before', () {
      // Every control has 8 px of glass. Except the first, each also has a
      // 4 px gap before it. The pin is the first offered pill on a desktop.
      const arrives = <String, double>{
        'play': 48 + 4 + 48,
        'mute': 100 + 4 + 48,
        'volumeSlider': 152 + 4 + 96,
        'danmaku': 252 + 4 + 48,
        'screenshot': 304 + 4 + 48,
        'record': 356 + 4 + 48,
        'audioOnly': 408 + 4 + 48,
      };
      final verbs = <String, bool Function(RoomPipBarPlan)>{
        'play': (plan) => plan.play,
        'mute': (plan) => plan.mute,
        'volumeSlider': (plan) => plan.volumeSlider,
        'danmaku': (plan) => plan.danmaku,
        'record': (plan) => plan.record,
        'audioOnly': (plan) => plan.audioOnly,
        'screenshot': (plan) => plan.screenshot,
      };
      for (final name in arrives.keys) {
        final bar = arrives[name]!;
        expect(
          verbs[name]!(roomPipBarPlan(barWidth: bar - 1, canScreenshot: true, recording: false, hasPin: true)),
          isFalse,
          reason: name,
        );
        expect(
          verbs[name]!(roomPipBarPlan(barWidth: bar, canScreenshot: true, recording: false, hasPin: true)),
          isTrue,
          reason: name,
        );
      }
    });

    test("without a pin — the app's floating window — its first pill has no leading gap", () {
      RoomPipBarPlan pinned(double window) =>
          roomPipBarPlan(barWidth: window - 24, canScreenshot: true, recording: false, hasPin: true);
      RoomPipBarPlan loose(double window) =>
          roomPipBarPlan(barWidth: window - 24, canScreenshot: true, recording: false, hasPin: false);
      expect(_pipBits(loose(280)), _carrying(play: true, mute: true, volumeSlider: true, danmaku: true));
      expect(_pipBits(pinned(280)), _carrying(play: true, mute: true, volumeSlider: true));
      // A wider window never carries less on either host.
      for (final window in [200.0, 280.0, 360.0, 480.0, 720.0]) {
        expect(_pipBits(loose(window)) & _pipBits(pinned(window)), _pipBits(pinned(window)), reason: 'at $window');
      }
    });

    test('a running take yields its dot to wider verbs and keeps it as a fallback', () {
      // 256 px: the idle capture button does not fit either. The running bar
      // keeps the three controls before it; none of the later verbs fits.
      final idle = roomPipBarPlan(barWidth: 256, canScreenshot: true, recording: false, hasPin: true);
      final running = roomPipBarPlan(barWidth: 256, canScreenshot: true, recording: true, hasPin: true);
      expect(idle.record, isFalse);
      expect(running.record, isFalse);
      expect(running.play && running.mute && running.volumeSlider, isTrue);
      expect(running.danmaku || running.screenshot || running.audioOnly, isFalse);
      expect(running.recordingTimer, isFalse);

      // 180 px: even the dot cannot join the first two controls.
      final tighter = roomPipBarPlan(barWidth: 180, canScreenshot: true, recording: true, hasPin: true);
      expect(tighter.record, isFalse);
      expect(tighter.play && tighter.mute, isTrue);

      // 194 px: the dot fits after them; 90 px: it is all that remains.
      final dot = roomPipBarPlan(barWidth: 194, canScreenshot: true, recording: true, hasPin: true);
      expect(dot.record, isTrue);
      expect(dot.play && dot.mute, isTrue);
      final least = roomPipBarPlan(barWidth: 90, canScreenshot: true, recording: true, hasPin: true);
      expect(least.record, isTrue);
      expect(least.play, isFalse);
    });

    test('the clock rides the dot from the width the whole offered bar fits with it', () {
      expect(roomPipBarPlan(barWidth: 503, canScreenshot: true, recording: true, hasPin: true).recordingTimer, isFalse);
      final whole = roomPipBarPlan(barWidth: 504, canScreenshot: true, recording: true, hasPin: true);
      expect(whole.recordingTimer, isTrue);
      expect(_pipBits(whole), _everything);
      expect(
        roomPipBarPlan(barWidth: 451, canScreenshot: false, recording: true, hasPin: true).recordingTimer,
        isFalse,
      );
      expect(roomPipBarPlan(barWidth: 452, canScreenshot: false, recording: true, hasPin: true).recordingTimer, isTrue);
      expect(
        roomPipBarPlan(barWidth: 399, canScreenshot: false, recording: true, hasPin: false).recordingTimer,
        isFalse,
      );
      expect(
        roomPipBarPlan(barWidth: 400, canScreenshot: false, recording: true, hasPin: false).recordingTimer,
        isTrue,
      );
    });

    test('no frame copy without a backend that can capture one', () {
      final plan = roomPipBarPlan(barWidth: 700, canScreenshot: false, recording: false, hasPin: true);
      expect(plan.screenshot, isFalse);
      expect(plan.volumeSlider, isTrue);
    });

    testWidgets('the plan and the real chrome keep the same verbs, in the same order', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      const verbNames = {'play', 'mute', 'volume', 'danmaku', 'screenshot', 'record', 'audioOnly'};
      try {
        for (final width in [140.0, 200.0, 280.0, 360.0, 480.0, 720.0]) {
          final plan = roomPipBarPlan(barWidth: width - 24, canScreenshot: true, recording: false, hasPin: true);
          final expected = <String>[
            'play',
            if (plan.mute) 'mute',
            if (plan.volumeSlider) 'volume',
            if (plan.danmaku) 'danmaku',
            if (plan.screenshot) 'screenshot',
            if (plan.record) 'record',
            if (plan.audioOnly) 'audioOnly',
          ];
          await tester.pumpWidget(_pipChrome(width, plan));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: 'at $width');
          final actual = tester
              .widgetList<PlayerBarButton>(find.byType(PlayerBarButton))
              .map((button) => button.label)
              .where(verbNames.contains)
              .toList();
          expect(actual, expected, reason: 'at $width');
        }
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  });

  group("the room's bar laid out — one line at every width a stage takes", () {
    // A stage and the window it sits in: a phone's width, the 600 px window
    // beside the chat column's least width, an 840 px window beside a
    // dragged-out column, the wide desktop stages.
    const stages = [
      (320.0, true),
      (360.0, true),
      (390.0, true),
      (320.0, false),
      (344.0, false),
      (384.0, false),
      (420.0, false),
      (476.0, false),
      (536.0, false),
      (544.0, false),
      (696.0, false),
      (744.0, false),
      (1096.0, false),
      (1580.0, false),
    ];

    testWidgets('never overflows, never scrolls a catalogue away and never needs a second line', (tester) async {
      for (final (platform, control) in [(TargetPlatform.windows, _desktop), (TargetPlatform.android, _phone)]) {
        debugDefaultTargetPlatformOverride = platform;
        try {
          for (final (stage, narrow) in stages) {
            await tester.binding.setSurfaceSize(Size(stage + 80, 600));
            addTearDown(() => tester.binding.setSurfaceSize(null));
            await tester.pumpWidget(_roomBar(stage, narrow: narrow));
            await tester.pumpAndSettle();
            final reason = '${platform.name}, at a ${stage.round()} px stage';

            // The measure the plan counts on: the platform's control, the tap
            // target included.
            final context = tester.element(find.byType(PlayerBarRows));
            expect(PlayerBarTier.controlFootprint(context), control, reason: reason);

            expect(tester.takeException(), isNull, reason: reason);

            // One line: every control's centre sits on the same row.
            final buttons = find.byType(PlayerBarButton);
            final rows = {for (var i = 0; i < buttons.evaluate().length; i += 1) tester.getCenter(buttons.at(i)).dy};
            expect(rows.length, 1, reason: reason);

            // The catalogues fit the line: none had to scroll out of it.
            final scrollable = find.descendant(
              of: find.byType(SingleChildScrollView),
              matching: find.byType(Scrollable),
            );
            if (scrollable.evaluate().isNotEmpty) {
              expect(tester.state<ScrollableState>(scrollable).position.maxScrollExtent, 0, reason: reason);
            }
          }
        } finally {
          // The binding checks that this is unset when the test ends; a
          // teardown runs too late for that.
          debugDefaultTargetPlatformOverride = null;
        }
      }
    });
  });
}
