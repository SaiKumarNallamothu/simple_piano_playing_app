import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../audio/piano_audio.dart';
import '../models/note.dart';
import '../theme/piano_theme.dart';
import '../widgets/chords_keyboard_view.dart';
import '../widgets/keyboard_pane.dart';
import '../widgets/keyboard_viewport.dart';

enum KeyboardMode { singleRow, doubleRow, dualPlayers, chords }

class PianoScreen extends StatefulWidget {
  const PianoScreen({super.key});

  @override
  State<PianoScreen> createState() => _PianoScreenState();
}

class _PianoScreenState extends State<PianoScreen> with SingleTickerProviderStateMixin {
  /// Android's minimum recommended touch target.
  static const double _touchTarget = 48;

  KeyboardMode _currentMode = KeyboardMode.singleRow;
  bool _showLabels = true;
  double _keyWidth = 55.0; // Adjustable key size

  final _singleViewport = KeyboardViewport(startOctave: 4);
  final _doubleTopViewport = KeyboardViewport(startOctave: 5);
  final _doubleBottomViewport = KeyboardViewport(startOctave: 3);
  final _player1Viewport = KeyboardViewport(startOctave: 4);
  final _player2Viewport = KeyboardViewport(startOctave: 4);

  /// The octave last jumped to, for as long as the keyboard stays there.
  int? _selectedOctave;
  bool _octaveLocked = false;

  late final AnimationController _jump =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 300))
        ..addListener(_onJumpTick);
  Tween<double>? _jumpTween;

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    PianoAudioService.instance.init();
    _enterFullScreen();
    // Android brings the system bars back when the app is left and reopened.
    _lifecycle = AppLifecycleListener(onResume: _enterFullScreen);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _jump.dispose();
    _singleViewport.dispose();
    _doubleTopViewport.dispose();
    _doubleBottomViewport.dispose();
    _player1Viewport.dispose();
    _player2Viewport.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  /// Hides the status and navigation bars, whose buttons are otherwise right
  /// next to the keys and easy to hit while playing.
  void _enterFullScreen() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  void _onJumpTick() {
    final tween = _jumpTween;
    if (tween == null) return;
    _singleViewport.moveTo(tween.transform(Curves.easeOutCubic.transform(_jump.value)));
  }

  /// First tap jumps to the octave, a second tap locks the keyboard there and a
  /// third unlocks it. While locked, tapping another octave moves the lock.
  void _onOctaveTap(int octave) {
    if (_selectedOctave == octave) {
      final locked = !_octaveLocked;
      setState(() => _octaveLocked = locked);
      _singleViewport.anchorStart = locked;
      if (!locked) return;
    }
    // Also when locking, as zooming may have moved the octave since the jump.
    setState(() => _selectedOctave = octave);
    _jumpTween = Tween(
      begin: _singleViewport.first,
      end: NoteModel.firstWhiteKeyOfOctave(octave).toDouble(),
    );
    _jump.forward(from: 0);
  }

  void _onNavigatorTouched() {
    _jump.stop();
    _jumpTween = null;
    if (_selectedOctave != null) setState(() => _selectedOctave = null);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PianoTheme.background,
      // The keyboard needs the room, so very large system text is capped here.
      body: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Stack(
          children: [
            // Ambient Glow Background
            const Positioned.fill(
              child: DecoratedBox(decoration: BoxDecoration(gradient: PianoTheme.backgroundGlow)),
            ),
            SafeArea(
              child: Column(
                children: [
                  _buildHeader(),
                  _buildAudioError(),
                  Expanded(child: _buildPianoBody()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: PianoTheme.surfaceDark.withAlpha(220),
            border: Border(
              bottom: BorderSide(color: PianoTheme.goldAccent.withAlpha(50), width: 1),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTitleRow(),
              if (_currentMode == KeyboardMode.singleRow) _buildOctaveRow(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTitleRow() {
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          IconButton(
            tooltip: 'Back',
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: PianoTheme.goldLight,
              size: 18,
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
          // The mode tabs matter more than the title on narrow screens.
          if (constraints.maxWidth >= 680) ...[
            const Icon(Icons.piano_rounded, color: PianoTheme.goldAccent, size: 20),
            const SizedBox(width: 8),
            Text(
              '88-Key Piano',
              style: PianoTheme.titleSerif.copyWith(fontSize: 15, letterSpacing: 0.5),
            ),
          ],
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildModeTab('Single', KeyboardMode.singleRow),
                    _buildModeTab('Double', KeyboardMode.doubleRow),
                    _buildModeTab('Dual Player', KeyboardMode.dualPlayers),
                    _buildModeTab('Chords', KeyboardMode.chords),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: _showLabels ? 'Hide note names' : 'Show note names',
            isSelected: _showLabels,
            icon: Icon(
              _showLabels ? Icons.subtitles_rounded : Icons.subtitles_off_rounded,
              color: _showLabels ? PianoTheme.goldAccent : const Color(0xFF94A3B8),
              size: 20,
            ),
            onPressed: () => setState(() => _showLabels = !_showLabels),
          ),
        ],
      ),
    );
  }

  Widget _buildOctaveRow() {
    return Row(
      children: [
        const SizedBox(width: 8),
        Icon(
          _octaveLocked ? Icons.lock_rounded : Icons.lock_open_rounded,
          size: 14,
          color: _octaveLocked ? PianoTheme.goldLight : const Color(0xFF94A3B8),
        ),
        const SizedBox(width: 4),
        Text(
          _octaveLocked ? 'Locked' : 'Octave',
          style: PianoTheme.labelSans.copyWith(
            color: _octaveLocked ? PianoTheme.goldLight : const Color(0xFF94A3B8),
          ),
        ),
        const SizedBox(width: 2),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [for (int i = 0; i < 8; i++) _buildOctaveButton(i)]),
          ),
        ),
        const Icon(Icons.zoom_out, size: 16, color: Color(0xFF94A3B8)),
        SizedBox(
          width: 110,
          height: _touchTarget,
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: PianoTheme.goldAccent,
              inactiveTrackColor: Colors.white24,
              thumbColor: PianoTheme.goldLight,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
              trackHeight: 2.0,
            ),
            child: Slider(
              value: _keyWidth,
              min: 40.0,
              max: 80.0,
              semanticFormatterCallback: (v) => 'Key size ${v.round()}',
              onChanged: (val) => setState(() => _keyWidth = val),
            ),
          ),
        ),
        const Icon(Icons.zoom_in, size: 16, color: Color(0xFF94A3B8)),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildOctaveButton(int octave) {
    final isSelected = _selectedOctave == octave;
    return _HeaderButton(
      label: 'Oct $octave',
      semanticLabel: isSelected
          ? 'Octave $octave, ${_octaveLocked ? 'locked. Tap to unlock' : 'tap to lock'}'
          : 'Octave $octave',
      icon: isSelected && _octaveLocked ? Icons.lock_rounded : null,
      isSelected: isSelected,
      isFilled: isSelected && _octaveLocked,
      onTap: () => _onOctaveTap(octave),
    );
  }

  Widget _buildModeTab(String title, KeyboardMode mode) {
    final isSelected = _currentMode == mode;
    return _HeaderButton(
      label: title,
      isSelected: isSelected,
      isFilled: isSelected,
      onTap: () => setState(() => _currentMode = mode),
    );
  }

  Widget _buildAudioError() {
    return ValueListenableBuilder(
      valueListenable: PianoAudioService.instance.status,
      builder: (context, status, _) {
        if (status != AudioStatus.failed) return const SizedBox.shrink();
        return Container(
          color: const Color(0xFF7F1D1D),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              const Icon(Icons.volume_off_rounded, color: Colors.white, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Sound couldn’t start, so the keys are silent.',
                  style: PianoTheme.bodySans.copyWith(color: Colors.white),
                ),
              ),
              TextButton(
                onPressed: PianoAudioService.instance.init,
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                child: const Text('Try again'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPianoBody() {
    return Padding(
      padding: const EdgeInsets.all(6),
      child: Container(
        decoration: BoxDecoration(
          color: PianoTheme.pianoBodyDark,
          borderRadius: BorderRadius.circular(PianoTheme.radiusMedium),
          border: Border.all(color: const Color(0xFF282C38), width: 1.5),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(PianoTheme.radiusMedium - 1.5),
          child: _buildActiveModeView(),
        ),
      ),
    );
  }

  Widget _buildPane(
    KeyboardViewport viewport, {
    bool canScroll = true,
    VoidCallback? onScroll,
    String? player,
    Color? playerColor,
    bool flipped = false,
  }) {
    return KeyboardPane(
      key: ObjectKey(viewport),
      viewport: viewport,
      whiteKeyWidth: _keyWidth,
      showLabels: _showLabels,
      canScroll: canScroll,
      onScroll: onScroll,
      player: player,
      playerColor: playerColor,
      flipped: flipped,
    );
  }

  Widget _buildActiveModeView() {
    switch (_currentMode) {
      case KeyboardMode.singleRow:
        return _buildPane(
          _singleViewport,
          canScroll: !_octaveLocked,
          onScroll: _onNavigatorTouched,
        );

      case KeyboardMode.doubleRow:
        return Column(
          children: [
            Expanded(child: _buildPane(_doubleTopViewport)),
            Expanded(child: _buildPane(_doubleBottomViewport)),
          ],
        );

      case KeyboardMode.dualPlayers:
        return Column(
          children: [
            Expanded(
              child: _buildPane(
                _player2Viewport,
                player: 'Player 2',
                playerColor: PianoTheme.goldLight,
                flipped: true,
              ),
            ),
            Expanded(
              child: _buildPane(
                _player1Viewport,
                player: 'Player 1',
                playerColor: const Color(0xFF7DD3FC),
              ),
            ),
          ],
        );

      case KeyboardMode.chords:
        return ChordsKeyboardView(showLabels: _showLabels);
    }
  }
}

/// A compact chip with a full-height touch target around it.
class _HeaderButton extends StatelessWidget {
  const _HeaderButton({
    required this.label,
    required this.isSelected,
    required this.isFilled,
    required this.onTap,
    this.semanticLabel,
    this.icon,
  });

  final String label;
  final String? semanticLabel;
  final IconData? icon;
  final bool isSelected;
  final bool isFilled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = isFilled ? PianoTheme.background : const Color(0xFFD2D6DF);
    return Semantics(
      button: true,
      selected: isSelected,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PianoTheme.radiusSmall),
        child: Container(
          constraints: const BoxConstraints(
            minWidth: _PianoScreenState._touchTarget,
            minHeight: _PianoScreenState._touchTarget,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 2),
          alignment: Alignment.center,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
            decoration: BoxDecoration(
              color: isFilled ? PianoTheme.goldAccent : PianoTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(PianoTheme.radiusSmall),
              border: Border.all(color: isSelected ? PianoTheme.goldLight : Colors.white10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 11, color: foreground),
                  const SizedBox(width: 3),
                ],
                Text(label, style: PianoTheme.labelSans.copyWith(color: foreground)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
