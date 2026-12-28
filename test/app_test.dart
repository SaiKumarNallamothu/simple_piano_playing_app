import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simple_piano_playing_app/audio/piano_audio.dart';
import 'package:simple_piano_playing_app/main.dart';
import 'package:simple_piano_playing_app/models/note.dart';
import 'package:simple_piano_playing_app/screens/home_screen.dart';
import 'package:simple_piano_playing_app/theme/piano_theme.dart';
import 'package:simple_piano_playing_app/widgets/banner_ad_widget.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeAudio audio;
  setUp(() => audio = setUpApp());

  test('every note has a sound file', () {
    for (final note in NoteModel.getAll88Notes()) {
      expect(File('assets/${note.soundAsset}').existsSync(), isTrue, reason: note.id);
    }
  });

  testWidgets('the splash shows at once and makes way after a second', (tester) async {
    setScreen(tester, phoneSize);
    await tester.pumpWidget(const SimplePianoApp());
    expect(find.text('Simple Piano'), findsOneWidget);
    expect(find.text('Play'), findsNothing);
    await tester.pumpAndSettle(const Duration(milliseconds: 1100));
    expect(find.text('Play'), findsOneWidget);
  });

  testWidgets('audio stops in the background and comes back', (tester) async {
    await tester.pumpWidget(const SimplePianoApp());
    await tester.pumpAndSettle(const Duration(milliseconds: 1100));
    final starts = audio.starts;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    expect(audio.suspends, 1);
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    expect(audio.starts, starts + 1);
    await tester.pumpAndSettle();
  });

  testWidgets('an audio failure is shown and can be retried', (tester) async {
    audio.result = AudioStatus.failed;
    await openPiano(tester);
    expect(find.textContaining('Sound couldn’t start'), findsOneWidget);
    audio.result = AudioStatus.ready;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sound couldn’t start'), findsNothing);
  });

  testWidgets('the piano is full screen and home is not', (tester) async {
    final modes = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
      if (c.method == 'SystemChrome.setEnabledSystemUIMode') modes.add(c.arguments);
      return null;
    });
    await openPiano(tester);
    expect(modes.last, 'SystemUiMode.immersiveSticky');
    await tester.pumpWidget(const SizedBox());
    expect(modes.last, 'SystemUiMode.edgeToEdge');
  });

  group('layout', () {
    for (final size in const [
      Size(568, 320),
      Size(640, 360),
      Size(740, 360),
      phoneSize,
      Size(1180, 820),
    ]) {
      for (final textScale in [1.0, 1.3, 2.0]) {
        final name = '${size.width.toInt()}x${size.height.toInt()} at ${textScale}x text';

        testWidgets('piano fits $name', (tester) async {
          await openPiano(tester, size: size, textScale: textScale);
          expect(tester.takeException(), isNull);
          for (final mode in ['Double', 'Dual Player', 'Chords']) {
            await tester.ensureVisible(find.text(mode));
            await tester.tap(find.text(mode));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: mode);
          }
        });

        testWidgets('home fits $name', (tester) async {
          setScreen(tester, size, textScale: textScale);
          await loadFonts(tester);
          await tester.pumpWidget(MaterialApp(theme: PianoTheme.darkTheme, home: const HomeScreen()));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          // The ad's space is reserved from the start and fully on screen.
          final ad = tester.getRect(find.byType(BannerAdWidget));
          expect(ad.height, 50);
          expect(ad.bottom, lessThanOrEqualTo(size.height));
          if (textScale == 1) {
            expect(tester.getRect(find.byType(ElevatedButton)).bottom, lessThan(ad.top - 16));
          }
        });
      }
    }

    testWidgets('controls are big enough to tap', (tester) async {
      await openPiano(tester);
      for (final label in ['Single', 'Chords', 'Oct 0', 'Oct 7']) {
        final target = find.ancestor(of: find.text(label), matching: find.byType(InkWell)).first;
        expect(tester.getSize(target).height, greaterThanOrEqualTo(48), reason: label);
        expect(tester.getSize(target).width, greaterThanOrEqualTo(48), reason: label);
      }
    });
  });
}
