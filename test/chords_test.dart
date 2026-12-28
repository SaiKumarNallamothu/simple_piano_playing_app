import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeAudio audio;
  setUp(() => audio = setUpApp());

  bool isLit(WidgetTester tester, String chord) {
    final pad = tester.widget<AnimatedContainer>(
      find.ancestor(of: find.text(chord), matching: find.byType(AnimatedContainer)).first,
    );
    return pad.duration == Duration.zero;
  }

  testWidgets('a chord sounds on touch and stops on release', (tester) async {
    await openPiano(tester, mode: 'Chords');
    final finger = await tester.startGesture(tester.getCenter(find.text('D Maj')));
    // No time has passed: there must be no gesture delay.
    expect(audio.played, ['d4', 'fs4', 'a4']);
    await tester.pump();
    expect(isLit(tester, 'D Maj'), isTrue);

    await finger.up();
    await tester.pump();
    expect(audio.released, ['d4', 'fs4', 'a4']);
    expect(isLit(tester, 'D Maj'), isFalse);
    await tester.pumpAndSettle();
  });

  testWidgets('all 28 chords fit on a small phone', (tester) async {
    await openPiano(tester, size: const Size(568, 320), mode: 'Chords');
    for (final chord in ['C Maj', 'B Maj', 'C Maj7', 'B Maj7']) {
      expect(find.text(chord).hitTestable(), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('note names use sharps and follow the label toggle', (tester) async {
    await openPiano(tester, mode: 'Chords');
    expect(find.text('D F# A'), findsOneWidget);
    await tester.tap(find.byTooltip('Hide note names'));
    await tester.pumpAndSettle();
    expect(find.text('D F# A'), findsNothing);
    expect(find.text('D Maj'), findsOneWidget);
  });
}
