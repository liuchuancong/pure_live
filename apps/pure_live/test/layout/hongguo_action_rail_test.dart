import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pure_live/modules/hongguo/widgets/hongguo_action_rail.dart';

/// What a rail disc's figure does when it runs wider than the rail column.
void main() {
  Future<void> mount(WidgetTester tester, String figure) async {
    await tester.pumpWidget(
      DsApp(
        home: Center(
          child: HongguoActionRail(
            actions: [HongguoRailAction(icon: DsIcons.heart, label: 'like', onPressed: () {}, count: figure)],
          ),
        ),
      ),
    );
  }

  testWidgets('a figure the rail holds is written at its own size', (tester) async {
    await mount(tester, '12万');

    expect(tester.takeException(), isNull);
    expect(find.text('12万'), findsOneWidget);
    expect(tester.widget<FittedBox>(find.byType(FittedBox)).fit, BoxFit.scaleDown);
    final rail = tester.element(find.byType(HongguoActionRail));
    final width = HongguoActionRail.widthOf(rail);
    // The figure fits the rail as it is written: nothing to scale down.
    expect(tester.getSize(find.text('12万')).width, lessThanOrEqualTo(width));
    expect(tester.getSize(find.byType(FittedBox)).width, width);
  });

  testWidgets('a figure wider than the rail shrinks to the rail, whole', (tester) async {
    await mount(tester, '1105.2万');

    expect(tester.takeException(), isNull);
    expect(find.text('1105.2万'), findsOneWidget);
    final rail = tester.element(find.byType(HongguoActionRail));
    final width = HongguoActionRail.widthOf(rail);
    // The figure's own width runs past the rail; the box that writes it is
    // the rail's width, and nothing overflows — the figure is scaled whole.
    expect(tester.getSize(find.text('1105.2万')).width, greaterThan(width));
    expect(tester.getSize(find.byType(FittedBox)).width, width);
    expect(tester.getSize(find.byType(HongguoActionRail)).width, width);
  });
}
