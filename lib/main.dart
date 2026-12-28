import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'audio/piano_audio.dart';
import 'screens/splash_screen.dart';
import 'theme/piano_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // All fonts ship with the app, so the first launch also looks right offline.
  GoogleFonts.config.allowRuntimeFetching = false;
  LicenseRegistry.addLicense(() async* {
    for (final font in const ['CormorantGaramond', 'Inter', 'PlayfairDisplay']) {
      yield LicenseEntryWithLineBreaks(
        [font],
        await rootBundle.loadString('google_fonts/OFL-$font.txt'),
      );
    }
  });

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: PianoTheme.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const SimplePianoApp());
}

class SimplePianoApp extends StatefulWidget {
  const SimplePianoApp({super.key});

  @override
  State<SimplePianoApp> createState() => _SimplePianoAppState();
}

class _SimplePianoAppState extends State<SimplePianoApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onPause: () => PianoAudioService.instance.suspend(),
      onResume: () => PianoAudioService.instance.init(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Simple Piano',
      debugShowCheckedModeBanner: false,
      theme: PianoTheme.darkTheme,
      home: const SplashScreen(),
    );
  }
}
