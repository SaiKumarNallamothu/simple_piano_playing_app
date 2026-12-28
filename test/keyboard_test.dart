import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simple_piano_playing_app/widgets/keyboard_navigator.dart';
import 'package:simple_piano_playing_app/widgets/piano_key.dart';
import 'package:simple_piano_playing_app/widgets/piano_keyboard.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeAudio audio;
  setUp(() => audio = setUpApp());

  /// Touches every key that is fully on screen and checks what it plays.
  /// White keys are touched at the labelled end, away from the black keys.
  Future<void> expectEveryKeyCorrect(WidgetTester tester, int row, {bool flipped = false}) async {
    final area = tester.getRect(keyboard(row));
    final keys = find.descendant(of: keyboard(row), matching: find.byType(PianoKey));
    final targets = <String, Offset>{};
    for (final e in keys.evaluate()) {
      final key = e.widget as PianoKey;
      final rect = tester.getRect(find.byWidget(key));
      if (rect.left < area.left || rect.right > area.right) continue;
      targets[key.note.id] = Offset(rect.center.dx, flipped ? rect.top + 12 : rect.bottom - 12);
    }
    expect(targets.length, greaterThan(15));
    for (final MapEntry(key: id, value: position) in targets.entries) {
      audio.played.clear();
      await tester.tapAt(position);
      expect(audio.played, [id]);
    }
    await tester.pumpAndSettle();
  }

  testWidgets('every key plays its own note in Single mode', (tester) async {
    await openPiano(tester);
    await expectEveryKeyCorrect(tester, 0);
  });

  testWidgets('every key plays its own note in Double mode', (tester) async {
    await openPiano(tester, mode: 'Double');
    await expectEveryKeyCorrect(tester, 0);
    await expectEveryKeyCorrect(tester, 1);
  });

  testWidgets('every key plays its own note for both players', (tester) async {
    await openPiano(tester, mode: 'Dual Player');
    await expectEveryKeyCorrect(tester, 0, flipped: true);
    await expectEveryKeyCorrect(tester, 1);
  });

  testWidgets('both players start at middle C', (tester) async {
    await openPiano(tester, mode: 'Dual Player');
    expect(visibleKeys(tester, row: 0).first, 'c4');
    expect(visibleKeys(tester, row: 1).first, 'c4');
  });

  testWidgets('a note sounds until its key is let go', (tester) async {
    await openPiano(tester);
    final finger = await tester.startGesture(tester.getCenter(pianoKey('e4')));
    await tester.pump(const Duration(seconds: 1));
    expect(audio.played, ['e4']);
    expect(audio.released, isEmpty);
    expect(tester.widget<PianoKey>(pianoKey('e4')).isPressed, isTrue);

    await finger.up();
    await tester.pump();
    expect(audio.released, ['e4']);
    expect(tester.widget<PianoKey>(pianoKey('e4')).isPressed, isFalse);
    await tester.pumpAndSettle();
  });

  testWidgets('several fingers play several notes', (tester) async {
    await openPiano(tester);
    final fingers = [
      for (final (i, id) in ['c4', 'e4', 'g4'].indexed)
        await tester.startGesture(
          tester.getRect(pianoKey(id)).bottomCenter - const Offset(0, 12),
          pointer: 10 + i,
        ),
    ];
    expect(audio.played, ['c4', 'e4', 'g4']);
    for (final finger in fingers) {
      await finger.up();
    }
    expect(audio.released, ['c4', 'e4', 'g4']);
    await tester.pumpAndSettle();
  });

  testWidgets('sliding plays the keys in turn without scrolling', (tester) async {
    await openPiano(tester);
    final before = visibleKeys(tester);
    final start = tester.getRect(pianoKey('c4')).bottomCenter - const Offset(0, 12);
    final finger = await tester.startGesture(start);
    for (int i = 0; i < 4; i++) {
      await finger.moveBy(const Offset(55, 0));
      await tester.pump();
    }
    expect(audio.played, ['c4', 'd4', 'e4', 'f4', 'g4']);
    expect(audio.released, ['c4', 'd4', 'e4', 'f4']);
    expect(visibleKeys(tester), before);
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a finger that slides off the keys goes silent', (tester) async {
    await openPiano(tester);
    final finger = await tester.startGesture(tester.getCenter(pianoKey('e4')));
    await finger.moveTo(const Offset(400, 10));
    await finger.moveTo(const Offset(500, 10));
    expect(audio.played, ['e4']);
    expect(audio.released, ['e4']);
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('switching mode while holding a key releases it cleanly', (tester) async {
    await openPiano(tester);
    final finger = await tester.startGesture(tester.getCenter(pianoKey('e4')), pointer: 10);
    await tester.tap(find.text('Chords'), pointer: 11);
    await tester.pump();
    expect(audio.released, ['e4']);

    await finger.moveBy(const Offset(5, 0));
    await finger.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(audio.played, ['e4']);
  });

  testWidgets('dragging the strip scrolls without playing', (tester) async {
    await openPiano(tester);
    final strip = tester.getRect(find.byType(KeyboardNavigator));
    await tester.dragFrom(strip.center, Offset(strip.width / 2 - 2, 0));
    await tester.pumpAndSettle();
    expect(visibleKeys(tester).last, 'c8');

    await tester.tapAt(strip.centerLeft + const Offset(2, 0));
    await tester.pumpAndSettle();
    expect(visibleKeys(tester).first, 'a0');
    expect(audio.played, isEmpty);
  });

  group('octave buttons', () {
    void zoom(WidgetTester tester, double width) =>
        tester.widget<Slider>(find.byType(Slider)).onChanged!(width);
    Finder locked() => find.byIcon(Icons.lock_rounded);

    testWidgets('jump, then lock, then unlock', (tester) async {
      await openPiano(tester);
      await tester.tap(find.text('Oct 2'));
      await tester.pumpAndSettle();
      expect(visibleKeys(tester).first, 'c2');
      expect(locked(), findsNothing);

      await tester.tap(find.text('Oct 2'));
      await tester.pumpAndSettle();
      expect(locked(), findsWidgets);
      await tester.tap(find.byType(KeyboardNavigator), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(visibleKeys(tester).first, 'c2');

      await tester.tap(find.text('Oct 2'));
      await tester.pumpAndSettle();
      expect(locked(), findsNothing);
    });

    testWidgets('a locked octave stays put when zooming', (tester) async {
      await openPiano(tester);
      for (int i = 0; i < 2; i++) {
        await tester.tap(find.text('Oct 4'));
        await tester.pumpAndSettle();
      }
      for (final width in [80.0, 40.0, 60.0]) {
        zoom(tester, width);
        await tester.pumpAndSettle();
        expect(visibleKeys(tester).first, 'c4');
      }
    });

    testWidgets('the position and lock survive a mode switch', (tester) async {
      await openPiano(tester);
      for (int i = 0; i < 2; i++) {
        await tester.tap(find.text('Oct 5'));
        await tester.pumpAndSettle();
      }
      for (final mode in ['Chords', 'Single']) {
        await tester.tap(find.text(mode));
        await tester.pumpAndSettle();
      }
      expect(locked(), findsWidgets);
      expect(visibleKeys(tester).first, 'c5');
    });

    testWidgets('zooming resizes white and black keys together', (tester) async {
      await openPiano(tester);
      zoom(tester, 40);
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(tester.getSize(pianoKey('c4')).width, 40);
      final boundary = tester.getRect(pianoKey('c4')).right;
      expect(tester.getCenter(pianoKey('cs4')).dx, moreOrLessEquals(boundary, epsilon: 0.01));
      await tester.pumpAndSettle();
    });
  });

  testWidgets('hiding the system bars keeps the first key at the edge', (tester) async {
    await openPiano(tester, size: const Size(800, 390));
    tester.view.physicalSize = phoneSize;
    await tester.pumpAndSettle();
    final edge = tester.getRect(keyboard(0)).left;
    expect(tester.getRect(pianoKey('c4')).left, moreOrLessEquals(edge, epsilon: 0.01));
  });

  testWidgets('the small fixed keyboard shows and plays its octaves', (tester) async {
    setScreen(tester, phoneSize);
    await loadFonts(tester);
    Future<void> show(int octave) async {
      await tester.pumpWidget(
        MaterialApp(home: PianoKeyboard(octavesCount: 2, startOctave: octave)),
      );
      await tester.pumpAndSettle();
    }

    await show(3);
    expect(visibleKeys(tester), hasLength(15));
    expect((visibleKeys(tester).first, visibleKeys(tester).last), ('c3', 'c5'));
    await expectEveryKeyCorrect(tester, 0);
    await show(5);
    expect((visibleKeys(tester).first, visibleKeys(tester).last), ('c5', 'c7'));
  });

  testWidgets('a press only rebuilds the key it affects', (tester) async {
    await openPiano(tester);
    int rebuilds = 0;
    debugOnRebuildDirtyWidget = (e, _) {
      if (e.widget is PianoKey) rebuilds++;
    };
    final finger = await tester.startGesture(tester.getCenter(pianoKey('e4')));
    await tester.pump();
    debugOnRebuildDirtyWidget = null;
    expect(rebuilds, 1);
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('screen readers can find and play the keys', (tester) async {
    final semantics = tester.ensureSemantics();
    await openPiano(tester);
    expect(
      tester.getSemantics(find.bySemanticsLabel('F sharp 4')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    tester.semantics.tap(find.semantics.byLabel('F sharp 4'));
    await tester.pump(const Duration(seconds: 1));
    expect(audio.played, ['fs4']);
    expect(audio.released, ['fs4']);
    semantics.dispose();
  });
}

