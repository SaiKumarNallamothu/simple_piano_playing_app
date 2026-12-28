import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:simple_piano_playing_app/audio/piano_audio.dart';
import 'package:simple_piano_playing_app/screens/piano_screen.dart';
import 'package:simple_piano_playing_app/theme/piano_theme.dart';
import 'package:simple_piano_playing_app/widgets/piano_key.dart';
import 'package:simple_piano_playing_app/widgets/piano_keyboard_row.dart';

/// Records which notes start and stop instead of playing them.
class FakeAudio extends PianoAudioService {
  final List<String> played = [];
  final List<String> released = [];
  int starts = 0;
  int suspends = 0;
  AudioStatus result = AudioStatus.ready;

  @override
  Future<void> init() async {
    starts++;
    status.value = result;
  }

  @override
  Future<void> suspend() async => suspends++;

  @override
  PlayingNote playNote(String noteId) {
    played.add(noteId);
    return PlayingNote(noteId);
  }

  @override
  void releaseNote(PlayingNote note) => released.add(note.noteId);
}

const phoneSize = Size(844, 390);

/// Call from setUp. Lays the app out with its real fonts and without plugins.
FakeAudio setUpApp() {
  GoogleFonts.config.allowRuntimeFetching = false;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMessageHandler(
    'plugins.flutter.io/google_mobile_ads',
    (_) async => const StandardMethodCodec().encodeSuccessEnvelope(null),
  );
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMessageHandler(
    'plugins.flutter.io/google_mobile_ads/ump',
    (_) async => const StandardMethodCodec().encodeErrorEnvelope(code: '1', message: 'offline'),
  );
  final audio = FakeAudio();
  PianoAudioService.instance = audio;
  return audio;
}

void setScreen(WidgetTester tester, Size size, {double textScale = 1}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

Future<void> loadFonts(WidgetTester tester) => tester.runAsync(() async {
      PianoTheme.titleSerif;
      PianoTheme.bodySans;
      PianoTheme.labelSans;
      PianoTheme.keyNoteLabel;
      await GoogleFonts.pendingFonts();
    });

Future<void> openPiano(
  WidgetTester tester, {
  Size size = phoneSize,
  double textScale = 1,
  String? mode,
}) async {
  setScreen(tester, size, textScale: textScale);
  await loadFonts(tester);
  await tester.pumpWidget(MaterialApp(theme: PianoTheme.darkTheme, home: const PianoScreen()));
  await tester.pumpAndSettle();
  if (mode != null) {
    await tester.tap(find.text(mode));
    await tester.pumpAndSettle();
  }
}

Finder keyboard(int index) => find.byType(PianoKeyboardRow).at(index);

Finder pianoKey(String id, {int row = 0}) => find.descendant(
      of: keyboard(row),
      matching: find.byWidgetPredicate((w) => w is PianoKey && w.note.id == id),
    );

/// White keys whose centre is on screen, lowest first.
List<String> visibleKeys(WidgetTester tester, {int row = 0}) {
  final area = tester.getRect(keyboard(row));
  final keys = find.descendant(of: keyboard(row), matching: find.byType(PianoKey));
  return [
    for (final e in keys.evaluate())
      if ((e.widget as PianoKey).note.isWhite &&
          area.contains(tester.getCenter(find.byWidget(e.widget))))
        (e.widget as PianoKey).note.id,
  ];
}
