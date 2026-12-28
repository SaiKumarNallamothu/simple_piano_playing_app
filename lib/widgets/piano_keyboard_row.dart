import 'dart:async';

import 'package:flutter/material.dart';

import '../audio/piano_audio.dart';
import '../models/note.dart';
import '../theme/piano_theme.dart';
import 'keyboard_viewport.dart';
import 'piano_key.dart';

/// The playable keys. Dragging across them plays each key in turn; scrolling is
/// done with the [KeyboardNavigator] strip instead.
class PianoKeyboardRow extends StatefulWidget {
  const PianoKeyboardRow({
    super.key,
    required this.viewport,
    this.whiteKeyWidth = 55.0,
    this.showLabels = true,
  });

  final KeyboardViewport viewport;
  final double whiteKeyWidth;
  final bool showLabels;

  @override
  State<PianoKeyboardRow> createState() => _PianoKeyboardRowState();
}

class _PianoKeyboardRowState extends State<PianoKeyboardRow> {
  static const double _blackWidthRatio = 0.64;
  static const double _blackHeightRatio = 0.58;

  static final List<NoteModel> _whiteNotes = NoteModel.getWhiteNotesOnly();

  /// Black keys by the white-key boundary they sit on: 1 is the boundary
  /// between the first and second white key.
  static final Map<int, NoteModel> _blackNotes = () {
    final byMidi = {for (final n in NoteModel.getAll88Notes()) n.midi: n};
    return {
      for (int i = 1; i < _whiteNotes.length; i++)
        if (byMidi[_whiteNotes[i].midi - 1]!.isBlack) i: byMidi[_whiteNotes[i].midi - 1]!,
    };
  }();

  /// Fingers currently on a key.
  final Map<int, PlayingNote> _touches = {};

  /// One notifier per key, so a press only rebuilds the key it affects.
  final Map<String, ValueNotifier<bool>> _pressed = {
    for (final n in NoteModel.getAll88Notes()) n.id: ValueNotifier(false),
  };

  final Set<Timer> _semanticReleases = {};

  @override
  void dispose() {
    for (final timer in _semanticReleases) {
      timer.cancel();
    }
    // The keyboard can go away while keys are held, e.g. on a mode change.
    _touches.values.forEach(PianoAudioService.instance.releaseNote);
    for (final notifier in _pressed.values) {
      notifier.dispose();
    }
    super.dispose();
  }

  void _handlePointer(PointerEvent event, Size size) {
    // A held finger keeps reporting here after this keyboard is gone.
    if (!mounted) return;
    final lifted = event is PointerUpEvent || event is PointerCancelEvent;
    // localPosition, unlike position, accounts for Player 2's rotated keyboard.
    _setTouch(event.pointer, lifted ? null : _noteAt(event.localPosition, size));
  }

  String? _noteAt(Offset position, Size size) {
    if (!size.contains(position)) return null;
    final x = widget.viewport.first + position.dx / widget.whiteKeyWidth;
    if (position.dy <= size.height * _blackHeightRatio) {
      final boundary = x.round();
      final black = _blackNotes[boundary];
      if (black != null && (x - boundary).abs() <= _blackWidthRatio / 2) return black.id;
    }
    final index = x.floor();
    return index < _whiteNotes.length ? _whiteNotes[index].id : null;
  }

  void _setTouch(int pointer, String? noteId) {
    final previous = _touches[pointer];
    if (previous?.noteId == noteId) return;
    if (previous != null) {
      _touches.remove(pointer);
      PianoAudioService.instance.releaseNote(previous);
      _refreshPressed(previous.noteId);
    }
    if (noteId != null) {
      _touches[pointer] = PianoAudioService.instance.playNote(noteId);
      _refreshPressed(noteId);
    }
  }

  void _refreshPressed(String noteId) {
    _pressed[noteId]!.value = _touches.values.any((t) => t.noteId == noteId);
  }

  /// Screen readers send a single activation instead of touch down and up.
  void _playFromSemantics(String noteId) {
    final note = PianoAudioService.instance.playNote(noteId);
    late final Timer timer;
    timer = Timer(const Duration(milliseconds: 600), () {
      _semanticReleases.remove(timer);
      PianoAudioService.instance.releaseNote(note);
    });
    _semanticReleases.add(timer);
  }

  Widget _buildKey(NoteModel note, double width, double height) {
    return Semantics(
      container: true,
      button: true,
      label: note.spokenLabel,
      onTap: () => _playFromSemantics(note.id),
      excludeSemantics: true,
      child: ValueListenableBuilder<bool>(
        valueListenable: _pressed[note.id]!,
        builder: (context, isPressed, _) => PianoKey(
          note: note,
          isPressed: isPressed,
          showLabel: widget.showLabels,
          width: width,
          height: height,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final keyWidth = widget.whiteKeyWidth;
        final blackWidth = keyWidth * _blackWidthRatio;
        widget.viewport.updateLayout(width: size.width, keyWidth: keyWidth);

        final keys = RepaintBoundary(
          child: Stack(
            children: [
              for (int i = 0; i < _whiteNotes.length; i++)
                Positioned(
                  left: i * keyWidth,
                  child: _buildKey(_whiteNotes[i], keyWidth, size.height),
                ),
              for (final MapEntry(key: boundary, value: note) in _blackNotes.entries)
                Positioned(
                  left: boundary * keyWidth - blackWidth / 2,
                  child: _buildKey(note, blackWidth, size.height * _blackHeightRatio),
                ),
            ],
          ),
        );

        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) => _handlePointer(e, size),
          onPointerMove: (e) => _handlePointer(e, size),
          onPointerUp: (e) => _handlePointer(e, size),
          onPointerCancel: (e) => _handlePointer(e, size),
          child: ColoredBox(
            color: PianoTheme.pianoBodyDark,
            child: ListenableBuilder(
              listenable: widget.viewport,
              builder: (context, child) => Stack(
                children: [
                  Positioned(
                    left: -widget.viewport.first * keyWidth,
                    top: 0,
                    width: _whiteNotes.length * keyWidth,
                    height: size.height,
                    child: child!,
                  ),
                ],
              ),
              child: keys,
            ),
          ),
        );
      },
    );
  }
}
