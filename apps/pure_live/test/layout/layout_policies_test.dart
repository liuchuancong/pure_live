import 'package:desen_ui/desen_ui.dart' show DsSpace;
import 'package:flutter/painting.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:live_platform/live_platform.dart' show FormFactor, PlatformCapabilities;
import 'package:pure_live/shared/layout/adaptive_facts.dart';
import 'package:pure_live/shared/layout/layout_policies.dart';
import 'package:pure_live/shared/layout/window_breakpoints.dart';
import 'package:pure_live/shared/layout/window_class.dart';

/// The page's own measure: the inset and the toolbar verdict read from the
/// width the page really has, the pager's from the window — and the shell's
/// navigation shape, read from the window and the device.
void main() {
  group('LiveWindow', () {
    test('the widths the pages switch at', () {
      expect(LiveWindow.compact, 600);
      expect(LiveWindow.expanded, 960);
      expect(LiveWindow.toolbar, 720);
      expect(LiveWindow.paging, 768);
      expect(LiveWindow.sheet, 640);
      expect(LiveWindow.form, 480);
      expect(LiveWindow.pair, 420);
      expect(LiveWindow.table, 520);
      expect(LiveWindow.content, 960);
    });

    test('the three verdicts step on their own widths', () {
      expect(LiveWindow.isCompact(LiveWindow.compact - 0.01), isTrue);
      expect(LiveWindow.isCompact(LiveWindow.compact), isFalse);
      expect(LiveWindow.isExpanded(LiveWindow.expanded - 0.01), isFalse);
      expect(LiveWindow.isExpanded(LiveWindow.expanded), isTrue);
      expect(LiveWindow.stacksToolbar(LiveWindow.toolbar - 0.01), isTrue);
      expect(LiveWindow.stacksToolbar(LiveWindow.toolbar), isFalse);
    });

    test('the page inset is tighter on a compact page and a token either way', () {
      expect(LiveWindow.pageInset(LiveWindow.compact - 0.01), DsSpace.s16);
      expect(LiveWindow.pageInset(LiveWindow.compact), DsSpace.s20);
      expect(LiveWindow.pageInset(1920), DsSpace.s20);
    });

    test('a tablet is the shortest side, whatever the orientation', () {
      expect(isTabletSized(const Size(800, 1280)), isTrue);
      expect(isTabletSized(const Size(1280, 800)), isTrue);
      expect(isTabletSized(const Size(600, 1200)), isTrue);
      expect(isTabletSized(const Size(599, 1200)), isFalse);
      expect(isTabletSized(const Size(390, 844)), isFalse);
    });

    test("the shell's own breakpoints are the ones its facts read", () {
      expect(kBottomBarBreakpoint.breakpoint, 768);
      expect(kExpandedSidebarBreakpoint.breakpoint, 1280);
    });
  });

  group('PageLayoutFacts', () {
    test('a phone portrait page: compact, stacked, appending', () {
      final facts = PageLayoutFacts.resolve(areaWidth: 390, windowWidth: 390);
      expect(facts.areaWidth, 390);
      expect(facts.inset, DsSpace.s16);
      expect(facts.contentWidth, 390 - DsSpace.s16 * 2);
      expect(facts.widthClass, WindowWidthClass.compact);
      expect(facts.compact, isTrue);
      expect(facts.toolbarStacked, isTrue);
      expect(facts.paging, isFalse);
    });

    test('the toolbar reads the content, the pager the window', () {
      // A desktop window beside an expanded sidebar: wide enough to page by
      // number, its content too narrow to hold the toolbar on one line. Two
      // verdicts from two measures — the rule the scope documents, pinned.
      final facts = PageLayoutFacts.resolve(areaWidth: 700, windowWidth: 1000);
      expect(facts.inset, DsSpace.s20);
      expect(facts.contentWidth, 700 - DsSpace.s20 * 2);
      expect(facts.toolbarStacked, isTrue);
      expect(facts.paging, isTrue);
      expect(facts.widthClass, WindowWidthClass.medium);
    });

    test('the toolbar holds its line once the content reaches its width', () {
      // Content is the area less the two insets: the line holds from 760.
      final stacked = PageLayoutFacts.resolve(areaWidth: 760 - 0.01, windowWidth: 800);
      expect(stacked.toolbarStacked, isTrue);
      final oneLine = PageLayoutFacts.resolve(areaWidth: 760, windowWidth: 800);
      expect(oneLine.toolbarStacked, isFalse);
      expect(oneLine.widthClass, WindowWidthClass.medium, reason: '720 of content is not yet expanded');
    });

    test("the expanded class is the content's, not the area's", () {
      final short = PageLayoutFacts.resolve(areaWidth: 1000 - 0.01, windowWidth: 1000);
      expect(short.widthClass, WindowWidthClass.medium);
      final expanded = PageLayoutFacts.resolve(areaWidth: 1000, windowWidth: 1000);
      expect(expanded.widthClass, WindowWidthClass.expanded);
      expect(expanded.compact, isFalse);
    });

    test("the pager turns on at the window's paging width", () {
      expect(PageLayoutFacts.resolve(areaWidth: 390, windowWidth: 767).paging, isFalse);
      expect(PageLayoutFacts.resolve(areaWidth: 390, windowWidth: 768).paging, isTrue);
    });

    test('two facts off the same measures are one fact', () {
      final first = PageLayoutFacts.resolve(areaWidth: 870, windowWidth: 886);
      final second = PageLayoutFacts.resolve(areaWidth: 870, windowWidth: 886);
      expect(first, second);
      expect(first.hashCode, second.hashCode);
      expect(first, isNot(PageLayoutFacts.resolve(areaWidth: 871, windowWidth: 886)));
      // The window reaches a page through the pager's verdict alone: two
      // windows past the paging width lay the same page out the same.
      expect(first, PageLayoutFacts.resolve(areaWidth: 870, windowWidth: 1200));
    });
  });

  group('ShellLayoutFacts', () {
    const phone = AdaptiveDeviceFacts(formFactor: FormFactor.phone, capabilities: PlatformCapabilities.none);
    const desktop = AdaptiveDeviceFacts(formFactor: FormFactor.desktop, capabilities: PlatformCapabilities.none);

    ShellLayoutFacts shell(Size window, AdaptiveDeviceFacts device, {required bool expanded, bool tv = false}) =>
        ShellLayoutFacts.resolve(
          window: window,
          device: device,
          tv: tv,
          sidebarExpanded: expanded,
          requestedSidebarWidth: 240,
        );

    test("a phone's window takes the bottom bar and a whole-width head", () {
      final facts = shell(const Size(390, 844), phone, expanded: true);
      expect(facts.navigationMode, ShellNavigationMode.bottomBar);
      expect(facts.narrow, isTrue);
      // The dragged width waits behind the bar, clamped to the window less
      // the content's 200px floor.
      expect(facts.sidebarWidth, 390 - 200);
      expect(facts.railWidth, 390 - 200);
      expect(facts.headWidth, 390);
      expect(facts.page.contentWidth, 390 - DsSpace.s16 * 2);
      expect(facts.page.toolbarStacked, isTrue);
    });

    test('the bar leaves the window at the bottom-bar breakpoint', () {
      final bar = shell(const Size(767, 1000), desktop, expanded: false);
      expect(bar.navigationMode, ShellNavigationMode.bottomBar);
      final rail = shell(const Size(768, 1000), desktop, expanded: false);
      expect(rail.navigationMode, ShellNavigationMode.sideRail);
    });

    test('a desktop beside an expanded sidebar loses the sidebar and the resizer strip', () {
      final facts = shell(const Size(1280, 800), desktop, expanded: true);
      expect(facts.navigationMode, ShellNavigationMode.sideRail);
      expect(facts.narrow, isFalse);
      expect(facts.railWidth, 240);
      expect(facts.headWidth, 1280 - 240 - kSidebarResizerStripWidth);
      expect(facts.page.areaWidth, facts.headWidth);
      expect(facts.page.contentWidth, 1280 - 240 - kSidebarResizerStripWidth - DsSpace.s20 * 2);
      expect(facts.page.widthClass, WindowWidthClass.expanded);
      expect(facts.page.toolbarStacked, isFalse);
      expect(facts.page.paging, isTrue);
    });

    test('a folded sidebar is the 64px rail and the hairline', () {
      final facts = shell(const Size(1280, 800), desktop, expanded: false);
      expect(facts.railWidth, 64);
      expect(facts.sidebarWidth, 240, reason: 'the dragged width waits behind the fold');
      expect(facts.headWidth, 1280 - 64 - kSidebarColumnBorderWidth);
    });

    test('a TV keeps the hairline whatever its rail shows', () {
      final facts = shell(const Size(1920, 1080), desktop, expanded: true, tv: true);
      expect(facts.navigationMode, ShellNavigationMode.sideRail);
      expect(facts.railWidth, 240);
      expect(facts.headWidth, 1920 - 240 - kSidebarColumnBorderWidth);
    });

    test('a tablet-sized window takes the rail under the bottom-bar breakpoint', () {
      // The desktop skeleton from the shortest side, on a handheld: a
      // window the bar's breakpoint would otherwise still claim.
      final tablet = shell(const Size(700, 1000), phone, expanded: false);
      expect(tablet.navigationMode, ShellNavigationMode.sideRail);
    });

    test("the tablet skeleton is a handheld's: a desktop window the same size keeps the bar", () {
      final narrow = shell(const Size(700, 1000), desktop, expanded: false);
      expect(narrow.navigationMode, ShellNavigationMode.bottomBar);
    });

    test('a dragged sidebar never runs the content off the window', () {
      final facts = ShellLayoutFacts.resolve(
        window: const Size(900, 700),
        device: desktop,
        tv: false,
        sidebarExpanded: true,
        requestedSidebarWidth: 2000,
      );
      expect(facts.sidebarWidth, 900 - 200);
      expect(facts.railWidth, 900 - 200);
      expect(facts.headWidth, 900 - (900 - 200) - kSidebarResizerStripWidth);
      expect(facts.page.areaWidth, 186);
      // 186 of area is a compact page: the tighter inset.
      expect(facts.page.contentWidth, 186 - DsSpace.s16 * 2);
      expect(facts.page.widthClass, WindowWidthClass.compact);
    });

    test('a sidebar dragged past a sliver of a window clamps at nothing, not below', () {
      final facts = ShellLayoutFacts.resolve(
        window: const Size(150, 700),
        device: desktop,
        tv: false,
        sidebarExpanded: true,
        requestedSidebarWidth: 240,
      );
      expect(facts.sidebarWidth, 0);
      expect(facts.railWidth, 0);
    });
  });
}
