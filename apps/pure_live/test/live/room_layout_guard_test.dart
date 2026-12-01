import 'package:flutter_test/flutter_test.dart';
import 'package:pure_live/modules/live/room/page/room_page.dart' show referenceRoomLandscapeBudget;
import 'package:pure_live/shared/player/playback_layout.dart';

/// The playback layout machine's guard: the window class and the
/// sideways-immersive flag are the axes every playback branch reads, so the
/// breakpoints themselves are pinned here — a drift in one constant shows up
/// as a red test before it shows up as a regressed layout.
void main() {
  group('PlaybackLayout.resolve — the window class axis', () {
    test('wide from the 840 breakpoint', () {
      expect(PlaybackLayout.resolve(width: 1280, height: 800).windowClass, PlaybackWindowClass.wide);
      expect(PlaybackLayout.resolve(width: 840, height: 800).windowClass, PlaybackWindowClass.wide);
    });

    test('regular between 600 and 839', () {
      expect(PlaybackLayout.resolve(width: 839, height: 800).windowClass, PlaybackWindowClass.regular);
      expect(PlaybackLayout.resolve(width: 600, height: 700).windowClass, PlaybackWindowClass.regular);
    });

    test('compact under 600', () {
      expect(PlaybackLayout.resolve(width: 599, height: 900).windowClass, PlaybackWindowClass.compact);
    });

    test('a portrait window is compact, never landscape by width alone', () {
      final layout = PlaybackLayout.resolve(width: 400, height: 800);
      expect(layout.windowClass, PlaybackWindowClass.compact);
      expect(layout.landscapeImmersive, isFalse);
    });
  });

  group('PlaybackLayout.resolve — the sideways-immersive flag', () {
    test('a window held sideways in a short height is landscape before width is asked', () {
      expect(PlaybackLayout.resolve(width: 900, height: 400).landscapeImmersive, isTrue);
    });

    test('the sideways flag answers to the shape, never the platform', () {
      // The judgement is the window's own: a desktop window held short takes
      // the landscape arrangement exactly as a phone does.
      expect(PlaybackLayout.resolve(width: 900, height: 400).windowClass, PlaybackWindowClass.wide);
    });

    test('the landscape gate answers to the height, not the width alone', () {
      // The same window at a taller height is not the sideways arrangement.
      expect(PlaybackLayout.resolve(width: 900, height: 500).landscapeImmersive, isFalse);
    });
  });

  group('the reference landscape budget', () {
    test('the information strip and messages leave the picture its floor', () {
      final budget = referenceRoomLandscapeBudget(
        height: 400,
        safeTop: 0,
        safeBottom: 0,
        hasComposer: true,
        composerHeight: 76,
      );

      expect(budget.topContent, 56);
      expect(budget.messagesHeight, 136);
      expect(budget.composerMax, 76);
      expect(budget.showInfo, isTrue);
      expect(budget.showComposer, isTrue);
      expect(400 - budget.topContent - budget.messagesHeight, greaterThanOrEqualTo(budget.pictureFloor));
    });

    test('a short window folds the identity before it crowds the picture', () {
      final budget = referenceRoomLandscapeBudget(
        height: 120,
        safeTop: 0,
        safeBottom: 0,
        hasComposer: true,
        composerHeight: 76,
      );

      expect(budget.showInfo, isFalse);
      expect(budget.topContent, 0);
      expect(budget.showComposer, isTrue);
      expect(budget.messagesHeight, 76);
    });

    test('a composer too tall for the window is omitted rather than squeezed', () {
      final budget = referenceRoomLandscapeBudget(
        height: 60,
        safeTop: 0,
        safeBottom: 0,
        hasComposer: true,
        composerHeight: 268,
      );

      expect(budget.showInfo, isFalse);
      expect(budget.showComposer, isFalse);
      expect(budget.composerMax, 60);
      expect(budget.messagesHeight, 60);
    });

    test('safe areas are subtracted once before the budget is resolved', () {
      final budget = referenceRoomLandscapeBudget(
        height: 400,
        safeTop: 24,
        safeBottom: 16,
        hasComposer: false,
        composerHeight: 0,
      );

      expect(budget.topContent + budget.messagesHeight + budget.pictureFloor, lessThanOrEqualTo(360));
      expect(budget.showComposer, isFalse);
      expect(budget.composerMax, 0);
    });
  });
}
