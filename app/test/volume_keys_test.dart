import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketdesk/edit/volume_keys_page.dart';
import 'package:pocketdesk/key_gestures.dart';
import 'package:pocketdesk/layout.dart';
import 'package:pocketdesk/pages/deck_view.dart';

import 'fake_session.dart';

void main() {
  group('the gestures on one button', () {
    Future<List<KeyGesture>> press(WidgetTester t, Set<KeyGesture> assigned, Future<void> Function(KeyGestures) taps) async {
      final got = <KeyGesture>[];
      final g = KeyGestures(assigned: assigned.contains, fire: got.add);
      await taps(g);
      await t.pump(const Duration(seconds: 1));
      g.dispose();
      return got;
    }

    Future<void> tap(WidgetTester t, KeyGestures g, [int ms = 60]) async {
      g.down();
      await t.pump(Duration(milliseconds: ms));
      g.up();
      await t.pump(const Duration(milliseconds: 80));
    }

    testWidgets('a lone click acts on the press itself', (t) async {
      final got = <KeyGesture>[];
      final g = KeyGestures(assigned: {KeyGesture.click}.contains, fire: got.add);
      g.down();
      expect(got, [KeyGesture.click]);
      g.up();
      expect(got, [KeyGesture.click]);
    });

    testWidgets('single, double and triple clicks are told apart', (t) async {
      final all = {...KeyGesture.values};
      expect(await press(t, all, (g) => tap(t, g)), [KeyGesture.click]);
      expect(await press(t, all, (g) async { await tap(t, g); await tap(t, g); }), [KeyGesture.double]);
      expect(await press(t, all, (g) async { await tap(t, g); await tap(t, g); await tap(t, g); }), [KeyGesture.triple]);
    });

    testWidgets('a long press fires once, and no click after it', (t) async {
      final all = {...KeyGesture.values};
      expect(await press(t, all, (g) => tap(t, g, 700)), [KeyGesture.long]);
    });

    testWidgets('without a triple click assigned, two clicks answer at once', (t) async {
      final got = <KeyGesture>[];
      final g = KeyGestures(assigned: {KeyGesture.click, KeyGesture.double}.contains, fire: got.add);
      await tap(t, g);
      await tap(t, g);
      expect(got, [KeyGesture.double]); // no waiting for a third
      g.dispose();
    });
  });

  group('on the deck', () {
    Future<void> key(WidgetTester t, String button, {bool back = false, int heldMs = 40}) async {
      Future<void> send(bool down) async {
        t.binding.defaultBinaryMessenger.handlePlatformMessage(
          'deck/keys',
          const StandardMethodCodec().encodeMethodCall(MethodCall('key', {'key': button, 'down': down, 'back': back})),
          (_) {},
        );
        await t.pump(Duration(milliseconds: down ? heldMs : 60));
      }

      await send(true);
      await send(false);
    }

    final layout = () => Layout([
          DeckPage(id: 'a', kind: PageKind.pinned, title: 'Pinned'),
          DeckPage(id: 'b', kind: PageKind.windows, title: 'Taskbar'),
          DeckPage(id: 'c', kind: PageKind.stats, title: 'Game stats'),
        ]);

    testWidgets('a gesture opens a page and the same gesture comes back, until you swipe', (t) async {
      useLandscapePhone(t);
      final session = FakeSession();
      session.store.volumeKeys['up.double'] = 'page:c';
      await t.pumpWidget(host(DeckView(session: session, layout: layout())));
      expect(find.text('Pinned'), findsOneWidget);
      await key(t, 'up');
      await key(t, 'up');
      await t.pumpAndSettle();
      expect(find.text('Game stats'), findsOneWidget);
      await key(t, 'up');
      await key(t, 'up');
      await t.pumpAndSettle();
      expect(find.text('Pinned'), findsOneWidget);

      // swiped meanwhile: the gesture does not carry you back
      await key(t, 'up');
      await key(t, 'up');
      await t.pumpAndSettle();
      await t.fling(find.byType(PageView), const Offset(500, 0), 1500);
      await t.pumpAndSettle();
      expect(find.text('Taskbar'), findsOneWidget);
      await key(t, 'up');
      await key(t, 'up');
      await t.pumpAndSettle();
      expect(find.text('Game stats'), findsOneWidget); // opened again, from where you are
    });

    testWidgets('the two buttons and the long press are separate', (t) async {
      useLandscapePhone(t);
      final session = FakeSession();
      session.store.volumeKeys['down.long'] = 'page:b';
      await t.pumpWidget(host(DeckView(session: session, layout: layout())));
      await key(t, 'up', back: true); // a click still turns the page, the way it always did
      await t.pumpAndSettle();
      expect(find.text('Game stats'), findsOneWidget);
      await key(t, 'down', heldMs: 700);
      await t.pumpAndSettle();
      expect(find.text('Taskbar'), findsOneWidget);
    });

    testWidgets('the settings page shows and changes what a gesture does', (t) async {
      useLandscapePhone(t);
      final session = FakeSession();
      await t.pumpWidget(host(VolumeKeysPage(store: session.store, pages: layout().pages)));
      expect(find.text('Volume buttons'), findsOneWidget);
      await t.tap(find.text('Double click').first);
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.text('Taskbar'), 100, scrollable: find.descendant(of: find.byType(SimpleDialog), matching: find.byType(Scrollable)).first);
      await t.tap(find.text('Taskbar'));
      await t.pumpAndSettle();
      expect(session.store.volumeKeys['up.double'], 'page:b');
      expect(session.store.keyAction('up', 'click'), 'turn');
    });

    test('the choices follow the account, and the usual ones are not kept', () {
      final a = FakeSession().store..volumeKeys['down.triple'] = 'page:x';
      final b = FakeSession().store;
      b.applySyncDoc(a.syncDoc(), 9);
      expect(b.keyAction('down', 'triple'), 'page:x');
      expect(b.keyAction('up', 'double'), 'none');
    });
  });
}
