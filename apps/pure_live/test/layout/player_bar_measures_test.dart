import 'package:flutter_test/flutter_test.dart';
import 'package:pure_live/shared/player/control_bar/player_bar_tier.dart';
import 'package:pure_live/shared/player/layout/playback_layout.dart';
import 'package:pure_live/shared/player/overlay/player_overlay.dart';

/// The measures every player's bar and catalogue card are drawn by: one
/// volume ladder, two card widths, the watch column's cap and the reading of
/// a control line — the numbers the player pages used to write out by hand.
void main() {
  group('the volume ladder', () {
    test('the slider is long from 720, short from 480, and gone under it', () {
      expect(playerBarVolumeWidth(kPlayerBarVolumeLongFrom - 0.01), kPlayerBarVolumeShort);
      expect(playerBarVolumeWidth(kPlayerBarVolumeLongFrom), kPlayerBarVolumeLong);
      expect(playerBarVolumeWidth(kPlayerBarVolumeShortFrom), kPlayerBarVolumeShort);
      expect(playerBarVolumeWidth(kPlayerBarVolumeShortFrom - 0.01), isNull);
      expect(playerBarVolumeWidth(0), isNull);
    });

    test("the ladder keeps the six pages' own numbers", () {
      // What the player pages each wrote by hand before the ladder was
      // shared: 96 px where the bar is roomy, 72 where it bends, and the two
      // widths the bar is read at. Moving a number here moves every bar.
      expect((kPlayerBarVolumeLongFrom, kPlayerBarVolumeShortFrom), (720.0, 480.0));
      expect((kPlayerBarVolumeLong, kPlayerBarVolumeShort), (96.0, 72.0));
    });
  });

  group('the catalogue cards', () {
    test('a choice card and a speed card keep the widths the pages drew', () {
      expect(kPlayerPanelChoiceWidth, 220);
      expect(kPlayerPanelSpeedWidth, 180);
      expect(kPlayerPanelSpeedWidth, lessThan(kPlayerPanelChoiceWidth), reason: 'a speed is one short word');
    });
  });

  group('the watch column', () {
    test('a 16:9 stage at the cap still fits a 720-high window', () {
      // The cap's own reason: a wider column pushes the picture past the
      // window's height. The next round hundred would already fill it.
      expect(kPlaybackColumnMaxWidth * 9 / 16, lessThan(720));
      expect((kPlaybackColumnMaxWidth + 180) * 9 / 16, 720);
    });

    test('the cap stands past the wide arrangement and inside an expanded window', () {
      expect(kPlaybackColumnMaxWidth, greaterThan(kPlaybackWideBreakpoint));
      expect(kPlaybackColumnMaxWidth, greaterThan(960));
    });
  });

  group('a control line', () {
    // A bar's fixed controls: play, mute and the long slider; two catalogues
    // that are a word wide, or a glyph when the line is tight.
    const fixed = <double>[40, 40, 96];
    const worded = <double>[80, 90];
    const glyphs = <double>[36, 36];
    const gap = 8.0;

    test('a roomy bar keeps the catalogues on the line, with their words', () {
      final line = playerBarLine(barWidth: 1000, gap: gap, fixed: fixed, worded: worded, glyphs: glyphs);
      expect(line.inline, isTrue);
      expect(line.words, isTrue);
    });

    test('a bar too narrow for the words keeps the line and drops to glyphs', () {
      // Fixed and glyphs together: 248 px of controls and 32 of gaps, with
      // 16 of air over the sum — 296 in all.
      final line = playerBarLine(barWidth: 500, gap: gap, fixed: fixed, worded: worded, glyphs: glyphs);
      expect(line.inline, isTrue);
      expect(line.words, isFalse);
    });

    test('a bar that cannot pay for the line gives the catalogues their own', () {
      final line = playerBarLine(barWidth: 280, gap: gap, fixed: fixed, worded: worded, glyphs: glyphs);
      expect(line.inline, isFalse);
      // Under the words mark the folded line is glyphs alone too.
      expect(line.words, isFalse);
    });

    test('a folded line on a wide-enough bar may still carry words', () {
      final line = playerBarLine(barWidth: 700, gap: gap, fixed: const [300, 300], worded: worded, glyphs: glyphs);
      expect(line.inline, isFalse);
      expect(line.words, isTrue);
    });

    test('the extent is the controls and the gaps between them', () {
      expect(playerBarExtent(const [40, 40, 96], gap: gap), 40 + 40 + 96 + 2 * gap);
      expect(playerBarExtent(const [], gap: gap), 0);
      expect(playerBarExtent(const [40], gap: gap), 40);
    });
  });
}
