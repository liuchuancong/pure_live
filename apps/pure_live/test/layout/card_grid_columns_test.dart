import 'package:desen_ui/desen_ui.dart' show DsSpace;
import 'package:flutter_test/flutter_test.dart';
import 'package:pure_live/shared/grids/card_grid.dart'
    show
        browseCardColumnsForWidth,
        browseCardExtentForWidth,
        browseSettingsExtentForWidth,
        columnExtentForWidth,
        kBrowseCardMaxColumns,
        kBrowseCardMaxWidth,
        kBrowseCardMinWidth,
        kListCardMinWidth,
        listCardColumnsForWidth,
        listCardExtentForWidth,
        pinnedColumnsForWidth;

/// The column arithmetic under every shared card wall: how many cards a
/// width holds, how wide one card then is, what a pinned count and the
/// phone's own count do to it, and the list rows' measure.
void main() {
  const settings = (crossSpacing: DsSpace.s16, mainSpacing: DsSpace.s16, gridColumns: 0, phoneColumns: 2);

  group('the card wall', () {
    test('the measures every wall holds itself to', () {
      expect(kBrowseCardMaxWidth, 340);
      expect(kBrowseCardMinWidth, 220);
      expect(kBrowseCardMaxColumns, 12);
      expect(kListCardMinWidth, 360);
    });

    test('a phone shows one wide card, never two slivers', () {
      // Two columns of a 358 content width would be 171 each, under the
      // minimum: the width keeps one card instead.
      expect(browseCardColumnsForWidth(358), 1);
      expect(browseCardColumnsForWidth(455), 1);
    });

    test('two cards from the width that holds them at the minimum', () {
      expect(browseCardColumnsForWidth(220 * 2 + DsSpace.s16), 2);
      expect(browseCardColumnsForWidth(500), 2);
      expect(browseCardColumnsForWidth(1000), 3);
      expect(browseCardColumnsForWidth(2000), 6);
    });

    test('a wall stops at twelve columns however wide the window', () {
      expect(browseCardColumnsForWidth(10000), kBrowseCardMaxColumns);
    });

    test('nothing to lay out is one column, not none', () {
      expect(browseCardColumnsForWidth(0), 1);
      expect(browseCardColumnsForWidth(-40), 1);
    });

    test('a wider gap costs a card once it squeezes one under the minimum', () {
      expect(browseCardColumnsForWidth(500, crossSpacing: DsSpace.s24), 2);
      expect(browseCardColumnsForWidth(500, crossSpacing: 80), 1);
    });
  });

  group("one card's width", () {
    test('is the exact share of its column, and a hair over', () {
      // SliverGridDelegateWithMaxCrossAxisExtent tips into one more column
      // on an exact share; the hair keeps it on the count the wall chose.
      expect(browseCardExtentForWidth(500), 242.01);
      expect(columnExtentForWidth(500, 2, DsSpace.s16), 242.01);
      expect(columnExtentForWidth(500, 1, DsSpace.s16), 500.01);
      expect(browseCardExtentForWidth(1000), closeTo((1000 - 32) / 3 + 0.01, 1e-9));
    });

    test('is the widest card when there is nothing to share', () {
      expect(browseCardExtentForWidth(0), kBrowseCardMaxWidth);
      expect(browseCardExtentForWidth(-40), kBrowseCardMaxWidth);
    });
  });

  group('a pinned column count', () {
    test("densifies only: a pin under the width's own count changes nothing", () {
      expect(pinnedColumnsForWidth(1000, spacing: DsSpace.s16, pinned: 0, base: 3, minWidth: kBrowseCardMinWidth), 3);
      expect(pinnedColumnsForWidth(1000, spacing: DsSpace.s16, pinned: 2, base: 3, minWidth: kBrowseCardMinWidth), 3);
    });

    test('raises the count while the width still holds that many', () {
      expect(pinnedColumnsForWidth(1000, spacing: DsSpace.s16, pinned: 4, base: 3, minWidth: kBrowseCardMinWidth), 4);
      // Six at 220 would need 1320: the width holds four.
      expect(pinnedColumnsForWidth(1000, spacing: DsSpace.s16, pinned: 6, base: 3, minWidth: kBrowseCardMinWidth), 4);
      expect(pinnedColumnsForWidth(1400, spacing: DsSpace.s16, pinned: 6, base: 4, minWidth: kBrowseCardMinWidth), 6);
    });

    test("is the width's count when there is nothing to lay out", () {
      expect(pinnedColumnsForWidth(0, spacing: DsSpace.s16, pinned: 6, base: 2, minWidth: kBrowseCardMinWidth), 2);
    });
  });

  group("the viewer's browsing settings", () {
    test('a phone keeps its own column count, cards a little narrower for it', () {
      // Under the width that holds two cards at the minimum, the wall would
      // always fall to one wide card: the setting speaks instead.
      expect(browseSettingsExtentForWidth(358, settings), 171.01);
      const three = (crossSpacing: 16.0, mainSpacing: 16.0, gridColumns: 0, phoneColumns: 3);
      expect(browseSettingsExtentForWidth(358, three), closeTo((358 - 32) / 3 + 0.01, 1e-9));
    });

    test('wider than that, the width and the pin decide', () {
      expect(browseSettingsExtentForWidth(1000, settings), closeTo((1000 - 32) / 3 + 0.01, 1e-9));
      const pinned = (crossSpacing: 16.0, mainSpacing: 16.0, gridColumns: 6, phoneColumns: 2);
      expect(browseSettingsExtentForWidth(1000, pinned), closeTo((1000 - 48) / 4 + 0.01, 1e-9));
    });

    test('nothing to lay out is the widest card', () {
      expect(browseSettingsExtentForWidth(0, settings), kBrowseCardMaxWidth);
    });
  });

  group('the list rows', () {
    test('a column is the narrowest a row design keeps', () {
      expect(listCardColumnsForWidth(0), 1);
      expect(listCardColumnsForWidth(334), 1);
      expect(listCardColumnsForWidth(400), 1);
      expect(listCardColumnsForWidth(760), 2);
      expect(listCardColumnsForWidth(1200), 3);
    });

    test('a row is as wide as the whole columns its width holds', () {
      expect(listCardExtentForWidth(400), 400.01);
      expect(listCardExtentForWidth(760), closeTo((760 - 12) / 2 + 0.01, 1e-9));
      expect(listCardExtentForWidth(0), kListCardMinWidth);
    });
  });
}
