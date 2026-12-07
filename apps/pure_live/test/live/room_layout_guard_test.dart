import 'package:flutter_test/flutter_test.dart';
import 'package:live_platform/live_platform.dart' show FormFactor;
import 'package:pure_live/modules/live/room/page/room_page.dart'
    show
        RoomLayoutMode,
        RoomSurfaceKind,
        kCompactDesktopChromeHeight,
        kCompactStageMinHeight,
        resolveCompactLandscapeBudget,
        resolveRoomLayoutMode,
        roomSurfaceKindOf;
import 'package:pure_live/shared/player/playback_layout.dart';

/// The playback layout machine's guard: the window class and the
/// sideways-immersive flag are the axes every playback branch reads, so the
/// breakpoints themselves are pinned here — a drift in one constant shows up
/// as a red test before it shows up as a regressed layout.
void main() {
  group('the room surface boundary', () {
    test('handhelds own the full-bleed room', () {
      expect(roomSurfaceKindOf(FormFactor.phone), RoomSurfaceKind.handheld);
      expect(roomSurfaceKindOf(FormFactor.tablet), RoomSurfaceKind.handheld);
    });

    test('a desktop window keeps the bar and workspace', () {
      expect(roomSurfaceKindOf(FormFactor.desktop), RoomSurfaceKind.desktop);
    });

    test('TV keeps its focus-driven room', () {
      expect(roomSurfaceKindOf(FormFactor.tv), RoomSurfaceKind.tv);
    });
  });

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

  group('the compact landscape budget', () {
    test('the information strip and messages leave the picture its floor', () {
      final budget = resolveCompactLandscapeBudget(
        width: 800,
        height: 400,
        mediaAspectRatio: 16 / 9,
        preferredInfoHeight: 48,
        hasDesktopChrome: false,
      );

      expect(budget.showInfoBar, isTrue);
      expect(budget.showChatPanel, isTrue);
      expect(budget.stageHeight, greaterThanOrEqualTo(kCompactStageMinHeight));
      expect(budget.stageHeight + budget.infoBarHeight + budget.chatHeight, lessThanOrEqualTo(400));
    });

    test('a short window folds the identity bar before it crowds the picture', () {
      // Tall enough for stage + chat but not the info strip: the strip goes
      // first and the picture keeps its floor.
      final budget = resolveCompactLandscapeBudget(
        width: 640,
        height: 280,
        mediaAspectRatio: 16 / 9,
        preferredInfoHeight: 48,
        hasDesktopChrome: false,
      );

      expect(budget.showInfoBar, isFalse);
      expect(budget.infoBarHeight, 0);
      expect(budget.showChatPanel, isTrue);
      expect(budget.stageHeight, greaterThanOrEqualTo(kCompactStageMinHeight));
    });

    test('a window too short for stage and messages folds both rather than overflowing', () {
      // Ultra-short with an open keyboard: stage alone, and the mobile
      // column's chrome line is the first thing the stage pays.
      final budget = resolveCompactLandscapeBudget(
        width: 640,
        height: 60,
        mediaAspectRatio: 16 / 9,
        preferredInfoHeight: 268,
        hasDesktopChrome: false,
        keyboard: 268,
      );

      expect(budget.showInfoBar, isFalse);
      expect(budget.showChatPanel, isFalse);
      expect(budget.stageHeight + budget.topChromeHeight, lessThanOrEqualTo(60));
    });

    test('safe areas are subtracted once before the budget is resolved', () {
      final budget = resolveCompactLandscapeBudget(
        width: 800,
        height: 400,
        mediaAspectRatio: 16 / 9,
        preferredInfoHeight: 48,
        hasDesktopChrome: false,
        safeTop: 24,
        keyboard: 16,
      );

      // The usable column is 360: the stage and its panels fit inside it,
      // and the picture never drops below its floor while anything shows.
      expect(budget.stageHeight + budget.infoBarHeight + budget.chatHeight, lessThanOrEqualTo(360));
      if (budget.showChatPanel || budget.showInfoBar) {
        expect(budget.stageHeight, greaterThanOrEqualTo(kCompactStageMinHeight));
      }
    });
  });

  group('resolveRoomLayoutMode — cross-platform layout matrix', () {
    test('desktop wide and tablet landscape enter theater workspace', () {
      expect(
        resolveRoomLayoutMode(formFactor: FormFactor.desktop, width: 1280, height: 800, mediaAspectRatio: 16 / 9),
        RoomLayoutMode.theaterWorkspace,
      );
      expect(
        resolveRoomLayoutMode(formFactor: FormFactor.desktop, width: 840, height: 700, mediaAspectRatio: 9 / 16),
        RoomLayoutMode.theaterWorkspace,
      );
      expect(
        resolveRoomLayoutMode(formFactor: FormFactor.tablet, width: 1024, height: 768, mediaAspectRatio: 16 / 9),
        RoomLayoutMode.theaterWorkspace,
      );
    });

    test('narrow desktop and phone/tablet portrait with landscape stream use compactLandscapeStack', () {
      expect(
        resolveRoomLayoutMode(formFactor: FormFactor.desktop, width: 480, height: 800, mediaAspectRatio: 16 / 9),
        RoomLayoutMode.compactLandscapeStack,
      );
      expect(
        resolveRoomLayoutMode(formFactor: FormFactor.desktop, width: 839, height: 720, mediaAspectRatio: 16 / 9),
        RoomLayoutMode.compactLandscapeStack,
      );
      expect(
        resolveRoomLayoutMode(formFactor: FormFactor.phone, width: 390, height: 844, mediaAspectRatio: 16 / 9),
        RoomLayoutMode.compactLandscapeStack,
      );
      expect(
        resolveRoomLayoutMode(formFactor: FormFactor.tablet, width: 768, height: 1024, mediaAspectRatio: 16 / 9),
        RoomLayoutMode.compactLandscapeStack,
      );
    });

    test('narrow tall viewport with true portrait stream enters portraitImmersive', () {
      expect(
        resolveRoomLayoutMode(formFactor: FormFactor.desktop, width: 480, height: 800, mediaAspectRatio: 9 / 16),
        RoomLayoutMode.portraitImmersive,
      );
      expect(
        resolveRoomLayoutMode(formFactor: FormFactor.phone, width: 390, height: 844, mediaAspectRatio: 9 / 16),
        RoomLayoutMode.portraitImmersive,
      );
      expect(
        resolveRoomLayoutMode(formFactor: FormFactor.tablet, width: 768, height: 1024, mediaAspectRatio: 9 / 16),
        RoomLayoutMode.portraitImmersive,
      );
    });

    test('phone/tablet held sideways enters cinemaLandscape before width breakpoint', () {
      expect(
        resolveRoomLayoutMode(formFactor: FormFactor.phone, width: 844, height: 390, mediaAspectRatio: 16 / 9),
        RoomLayoutMode.cinemaLandscape,
      );
      expect(
        resolveRoomLayoutMode(formFactor: FormFactor.tablet, width: 760, height: 420, mediaAspectRatio: 16 / 9),
        RoomLayoutMode.cinemaLandscape,
      );
    });

    test('TV always resolves to tvTheater and explicit portraitFullscreen overrides', () {
      expect(
        resolveRoomLayoutMode(formFactor: FormFactor.tv, width: 1920, height: 1080, mediaAspectRatio: 16 / 9),
        RoomLayoutMode.tvTheater,
      );
      expect(
        resolveRoomLayoutMode(
          formFactor: FormFactor.desktop,
          width: 1280,
          height: 800,
          mediaAspectRatio: 9 / 16,
          portraitFullscreen: true,
        ),
        RoomLayoutMode.portraitImmersive,
      );
    });
  });

  group('resolveCompactLandscapeBudget — zero dead bars and zero overflow', () {
    test('480x800 narrow desktop matches exact 16:9 stage height and leaves ample panel height', () {
      final budget = resolveCompactLandscapeBudget(
        width: 480,
        height: 800,
        mediaAspectRatio: 16 / 9,
        preferredInfoHeight: 60,
        hasDesktopChrome: true,
      );
      expect(budget.topChromeHeight, kCompactDesktopChromeHeight);
      expect(budget.stageHeight, closeTo(270, 0.5));
      expect(budget.showInfoBar, isTrue);
      expect(budget.infoBarHeight, 60);
      expect(budget.showChatPanel, isTrue);
      expect(budget.chatHeight, closeTo(800 - kCompactDesktopChromeHeight - 270 - 60, 0.5));
    });

    test('phone portrait with keyboard hides info bar when height gets tight rather than overflowing', () {
      final budget = resolveCompactLandscapeBudget(
        width: 360,
        height: 640,
        mediaAspectRatio: 16 / 9,
        preferredInfoHeight: 60,
        hasDesktopChrome: false,
        safeTop: 24,
        keyboard: 310,
      );
      expect(budget.topChromeHeight, 0);
      expect(budget.showChatPanel, isTrue);
      expect(budget.showInfoBar, isFalse);
      expect(budget.stageHeight, greaterThanOrEqualTo(kCompactStageMinHeight));
      expect(budget.stageHeight + budget.infoBarHeight + budget.chatHeight, closeTo(640 - 24 - 310, 0.01));
    });

    test('ultra-short narrow desktop window degrades to stage only with zero overflow', () {
      final budget = resolveCompactLandscapeBudget(
        width: 480,
        height: 200,
        mediaAspectRatio: 16 / 9,
        preferredInfoHeight: 60,
        hasDesktopChrome: true,
      );
      expect(budget.showChatPanel, isFalse);
      expect(budget.showInfoBar, isFalse);
      expect(budget.stageHeight, closeTo(200 - kCompactDesktopChromeHeight, 0.01));
    });
  });
}
