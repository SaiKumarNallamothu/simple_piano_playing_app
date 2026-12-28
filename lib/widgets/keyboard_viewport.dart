import 'package:flutter/widgets.dart';

import '../models/note.dart';

/// Which part of the 88-key keyboard is on screen.
///
/// Measured in white keys rather than pixels, so the position survives zooming
/// and switching between playing modes.
class KeyboardViewport extends ChangeNotifier {
  KeyboardViewport({required int startOctave})
      : _first = NoteModel.firstWhiteKeyOfOctave(startOctave).toDouble();

  static final int keyCount = NoteModel.getWhiteNotesOnly().length;

  double _first;
  double? _width;
  double? _keyWidth;
  bool _disposed = false;

  /// When true, zooming keeps the left-most key in place. Otherwise it keeps
  /// the middle of the visible range in place.
  bool anchorStart = false;

  /// How many white keys fit on screen.
  double get visible => _width == null ? 1 : _width! / _keyWidth!;

  /// Index of the left-most visible white key; fractional while scrolling.
  double get first => clampFirst(_first);

  double clampFirst(double value) =>
      value.clamp(0.0, (keyCount - visible).clamp(0.0, keyCount.toDouble()));

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void moveTo(double first) {
    if (_first == first) return;
    _first = first;
    notifyListeners();
  }

  void centreOn(double key) => moveTo(clampFirst(key - visible / 2));

  void moveBy(double keys) => moveTo(clampFirst(first + keys));

  /// Called during layout. Listeners cannot rebuild at that point, so they are
  /// told once the frame is done.
  void updateLayout({required double width, required double keyWidth}) {
    if (_width == width && _keyWidth == keyWidth) return;
    // Only zooming moves the keyboard. More room, as when the system bars hide,
    // must not push the first key off the edge.
    final zoomed = _keyWidth != null && _keyWidth != keyWidth;
    final centre = first + visible / 2;
    _width = width;
    _keyWidth = keyWidth;
    if (zoomed && !anchorStart) _first = clampFirst(centre - visible / 2);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_disposed) notifyListeners();
    });
  }
}
