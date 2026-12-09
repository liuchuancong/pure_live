import 'dart:ui' show Tristate;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pure_live/shared/player/media_bar_button.dart';

void main() {
  testWidgets('a media control exposes its selected state to screen readers', (tester) async {
    await tester.pumpWidget(
      const DsScope(
        child: MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                MediaBarButton(icon: DsIcons.volumeX, label: 'Muted', selected: true, tooltip: false, onPressed: _noop),
                MediaBarButton(icon: DsIcons.volume2, label: 'Audible', tooltip: false, onPressed: _noop),
              ],
            ),
          ),
        ),
      ),
    );

    expect(tester.getSemantics(find.bySemanticsLabel('Muted')).flagsCollection.isSelected, Tristate.isTrue);
    expect(tester.getSemantics(find.bySemanticsLabel('Audible')).flagsCollection.isSelected, Tristate.isFalse);
  });
}

void _noop() {}
