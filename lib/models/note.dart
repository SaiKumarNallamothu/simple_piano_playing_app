enum KeyType { white, black }

class NoteModel {
  final String id;
  final String name; // e.g. "C", "C#", "D"
  final int octave;
  final int midi; // 21 (A0) to 108 (C8)
  final KeyType type;
  final String soundAsset;

  const NoteModel({
    required this.id,
    required this.name,
    required this.octave,
    required this.midi,
    required this.type,
    required this.soundAsset,
  });

  String get fullLabel => '$name$octave';

  /// Name for screen readers, e.g. "C sharp 4".
  String get spokenLabel => '${name.replaceAll('#', ' sharp')} $octave';
  bool get isBlack => type == KeyType.black;
  bool get isWhite => type == KeyType.white;

  static const List<String> noteNames = [
    'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'
  ];

  static List<NoteModel> _all88Notes = [];

  static List<NoteModel> getAll88Notes() {
    if (_all88Notes.isNotEmpty) return _all88Notes;

    final List<NoteModel> notes = [];
    for (int midi = 21; midi <= 108; midi++) {
      final octave = (midi ~/ 12) - 1;
      final nameIdx = midi % 12;
      final name = noteNames[nameIdx];
      final isBlack = name.contains('#');
      final nameClean = name.toLowerCase().replaceAll('#', 's');
      final id = '$nameClean$octave';

      notes.add(
        NoteModel(
          id: id,
          name: name,
          octave: octave,
          midi: midi,
          type: isBlack ? KeyType.black : KeyType.white,
          soundAsset: 'sounds/$id.flac',
        ),
      );
    }
    _all88Notes = List.unmodifiable(notes);
    return _all88Notes;
  }

  static final List<NoteModel> _whiteNotes =
      List.unmodifiable(getAll88Notes().where((n) => n.isWhite));

  static List<NoteModel> getWhiteNotesOnly() => _whiteNotes;

  /// Position of the first white key of [octave] among all white keys.
  static int firstWhiteKeyOfOctave(int octave) =>
      _whiteNotes.indexWhere((n) => n.octave == octave);
}
