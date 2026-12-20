import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketdesk/pages/tile.dart';

void main() {
  Future<void> grid(WidgetTester t, Size dp) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = dp;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: Scaffold(body: DeckGrid(children: [for (var i = 0; i < 20; i++) Text('t$i')]))));
  }

  testWidgets('a phone shows ten tiles, a tablet fifteen (turned on its side when upright)', (t) async {
    await grid(t, const Size(800, 360));
    expect(find.textContaining('t'), findsNWidgets(10));
    await grid(t, const Size(1280, 800));
    expect(find.textContaining('t'), findsNWidgets(15));
    expect(t.getTopLeft(find.text('t5')).dx, lessThan(100)); // the sixth tile starts the second row
    await grid(t, const Size(800, 1280));
    expect(find.textContaining('t'), findsNWidgets(15));
    expect(t.getTopLeft(find.text('t3')).dx, lessThan(100)); // three across when upright
  });
}
