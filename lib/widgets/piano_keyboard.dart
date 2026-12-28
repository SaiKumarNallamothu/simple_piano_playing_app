import 'package:flutter/material.dart';
import '../models/note.dart';
import 'keyboard_viewport.dart';
import 'piano_keyboard_row.dart';

/// A small fixed keyboard: [octavesCount] octaves from [startOctave], plus the
/// C above them, stretched to the available width.
class PianoKeyboard extends StatefulWidget {
  final int octavesCount;
  final int startOctave;
  final bool showLabels;

  const PianoKeyboard({
    super.key,
    this.octavesCount = 1,
    this.startOctave = 4,
    this.showLabels = true,
  });

  @override
  State<PianoKeyboard> createState() => _PianoKeyboardState();
}

class _PianoKeyboardState extends State<PianoKeyboard> {
  late final _viewport = KeyboardViewport(startOctave: widget.startOctave)..anchorStart = true;

  @override
  void didUpdateWidget(PianoKeyboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.startOctave == widget.startOctave) return;
    // Moving rebuilds the keys, which is not allowed during this build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _viewport.moveTo(NoteModel.firstWhiteKeyOfOctave(widget.startOctave).toDouble());
      }
    });
  }

  @override
  void dispose() {
    _viewport.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => PianoKeyboardRow(
        viewport: _viewport,
        whiteKeyWidth: constraints.maxWidth / (widget.octavesCount * 7 + 1),
        showLabels: widget.showLabels,
      ),
    );
  }
}
