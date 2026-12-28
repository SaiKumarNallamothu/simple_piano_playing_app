import 'package:flutter/material.dart';

import '../models/note.dart';
import '../theme/piano_theme.dart';
import 'keyboard_viewport.dart';

/// A miniature of all 88 keys with the visible part highlighted. Tap or drag it
/// to move the keyboard below.
class KeyboardNavigator extends StatelessWidget {
  const KeyboardNavigator({super.key, required this.viewport, this.enabled = true, this.onScroll});

  static const double height = 36;

  final KeyboardViewport viewport;
  final bool enabled;

  /// Called whenever the user moves the keyboard with this strip.
  final VoidCallback? onScroll;

  String get _range {
    final notes = NoteModel.getWhiteNotesOnly();
    final first = viewport.first.round();
    final last = (viewport.first + viewport.visible).round() - 1;
    return '${notes[first.clamp(0, notes.length - 1)].fullLabel} to '
        '${notes[last.clamp(0, notes.length - 1)].fullLabel}';
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        void moveToFinger(Offset position) {
          onScroll?.call();
          viewport.centreOn(position.dx / constraints.maxWidth * KeyboardViewport.keyCount);
        }

        void moveBy(double keys) {
          onScroll?.call();
          viewport.moveBy(keys);
        }

        return ListenableBuilder(
          listenable: viewport,
          builder: (context, child) => Semantics(
            container: true,
            label: 'Keyboard position',
            value: _range,
            increasedValue: 'Higher notes',
            decreasedValue: 'Lower notes',
            onIncrease: enabled ? () => moveBy(7) : null,
            onDecrease: enabled ? () => moveBy(-7) : null,
            child: child,
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onHorizontalDragDown: enabled ? (d) => moveToFinger(d.localPosition) : null,
            onHorizontalDragUpdate: enabled ? (d) => moveToFinger(d.localPosition) : null,
            child: Opacity(
              opacity: enabled ? 1 : 0.45,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: CustomPaint(
                  size: Size(constraints.maxWidth, height - 10),
                  painter: _MiniKeyboardPainter(viewport),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MiniKeyboardPainter extends CustomPainter {
  _MiniKeyboardPainter(this.viewport) : super(repaint: viewport);

  final KeyboardViewport viewport;

  @override
  void paint(Canvas canvas, Size size) {
    final notes = NoteModel.getWhiteNotesOnly();
    final keyWidth = size.width / notes.length;
    final shape = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(4));
    canvas.save();
    canvas.clipRRect(shape);

    canvas.drawRect(Offset.zero & size, Paint()..color = PianoTheme.ivoryBottom);
    final black = Paint()..color = PianoTheme.ebonyMid;
    final line = Paint()
      ..color = const Color(0x55000000)
      ..strokeWidth = 0.6;
    for (int i = 1; i < notes.length; i++) {
      final x = i * keyWidth;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
      if (notes[i].midi - notes[i - 1].midi == 2) {
        canvas.drawRect(Rect.fromLTWH(x - keyWidth * 0.32, 0, keyWidth * 0.64, size.height * 0.58), black);
      }
    }

    final window = Rect.fromLTWH(
      viewport.first * keyWidth,
      0,
      viewport.visible.clamp(0.0, notes.length.toDouble()) * keyWidth,
      size.height,
    );
    final shade = Paint()..color = const Color(0xB3090A0F);
    canvas.drawRect(Rect.fromLTRB(0, 0, window.left, size.height), shade);
    canvas.drawRect(Rect.fromLTRB(window.right, 0, size.width, size.height), shade);
    canvas.restore();

    canvas.drawRRect(
      RRect.fromRectAndRadius(window.deflate(1), const Radius.circular(4)),
      Paint()
        ..color = PianoTheme.goldAccent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  /// Also covers a new key width, which changes the visible range silently.
  @override
  bool shouldRepaint(_MiniKeyboardPainter oldDelegate) => true;
}
