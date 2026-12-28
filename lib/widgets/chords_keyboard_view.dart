import 'package:flutter/material.dart';

import '../audio/piano_audio.dart';
import '../models/note.dart';
import '../theme/piano_theme.dart';

class ChordDefinition {
  const ChordDefinition({required this.name, required this.notes});

  final String name; // e.g. "C Maj7"
  final List<NoteModel> notes;
}

/// One-tap chords: a column per root note and a row per chord type. The grid
/// always fits the screen, so a touch can sound at once instead of waiting to
/// see whether it turns into a scroll.
class ChordsKeyboardView extends StatelessWidget {
  const ChordsKeyboardView({super.key, this.showLabels = true});

  final bool showLabels;

  static const List<String> _roots = ['C', 'D', 'E', 'F', 'G', 'A', 'B'];
  static const Map<String, List<int>> _types = {
    'Maj': [0, 4, 7],
    'Min': [0, 3, 7],
    '7': [0, 4, 7, 10],
    'Maj7': [0, 4, 7, 11],
  };

  static ChordDefinition _chord(String root, String type) {
    final notes = NoteModel.getAll88Notes();
    final rootIndex = notes.indexWhere((n) => n.name == root && n.octave == 4);
    return ChordDefinition(
      name: '$root $type',
      notes: [for (final interval in _types[type]!) notes[rootIndex + interval]],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: PianoTheme.background,
      padding: const EdgeInsets.all(5),
      child: Column(
        children: [
          for (final type in _types.keys)
            Expanded(
              child: Row(
                children: [
                  for (final root in _roots)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: _ChordPad(chord: _chord(root, type), showNotes: showLabels),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ChordPad extends StatefulWidget {
  const _ChordPad({required this.chord, required this.showNotes});

  final ChordDefinition chord;
  final bool showNotes;

  @override
  State<_ChordPad> createState() => _ChordPadState();
}

class _ChordPadState extends State<_ChordPad> {
  final Set<int> _pointers = {};
  List<PlayingNote> _playing = const [];

  bool get _isPressed => _pointers.isNotEmpty;

  @override
  void dispose() {
    _silence();
    super.dispose();
  }

  void _silence() {
    _playing.forEach(PianoAudioService.instance.releaseNote);
    _playing = const [];
  }

  void _strike() {
    _silence();
    _playing = [
      for (final note in widget.chord.notes) PianoAudioService.instance.playNote(note.id),
    ];
  }

  void _down(PointerDownEvent event) {
    setState(() => _pointers.add(event.pointer));
    _strike();
  }

  void _up(PointerEvent event) {
    if (!mounted) return;
    setState(() => _pointers.remove(event.pointer));
    if (!_isPressed) _silence();
  }

  Future<void> _playFromSemantics() async {
    _strike();
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (mounted && !_isPressed) _silence();
  }

  @override
  Widget build(BuildContext context) {
    final pressed = _isPressed;
    return Semantics(
      container: true,
      button: true,
      label: '${widget.chord.name} chord',
      onTap: _playFromSemantics,
      excludeSemantics: true,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _down,
        onPointerUp: _up,
        onPointerCancel: _up,
        child: AnimatedContainer(
          // Lights up at once and fades out, so even a quick tap is visible.
          duration: Duration(milliseconds: pressed ? 0 : 180),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(PianoTheme.radiusSmall + 2),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: pressed
                  ? const [PianoTheme.goldAccent, PianoTheme.goldDeep]
                  : const [PianoTheme.surfaceElevated, PianoTheme.surfaceDark],
            ),
            border: Border.all(color: pressed ? PianoTheme.goldLight : Colors.white12),
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.all(4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.chord.name,
                  style: PianoTheme.titleSerif.copyWith(
                    fontSize: 17,
                    color: pressed ? PianoTheme.background : Colors.white,
                  ),
                ),
                if (widget.showNotes)
                  Text(
                    widget.chord.notes.map((n) => n.name).join(' '),
                    style: PianoTheme.labelSans.copyWith(
                      fontSize: 12,
                      color: pressed ? const Color(0xFF2C2416) : const Color(0xFF94A3B8),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
