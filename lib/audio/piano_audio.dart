import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import '../models/note.dart';

enum AudioStatus { loading, ready, failed }

/// One sounding note. Hand it back to [PianoAudioService.releaseNote] when the
/// key is let go.
class PlayingNote {
  const PlayingNote(this.noteId, [this.handle]);

  final String noteId;
  final SoundHandle? handle;
}

class PianoAudioService {
  PianoAudioService();

  /// Replaceable so tests can record notes without the native audio engine.
  static PianoAudioService instance = PianoAudioService();

  /// 48 kHz is the native rate of nearly all phones. Any other rate makes
  /// Android resample, which rules out its low-latency path.
  static const int _sampleRate = 48000;
  static const int _bufferSize = 256;

  /// Leaves room for about six notes at once. Louder than full scale, the engine
  /// clips harshly.
  static const double _noteVolume = 0.45;
  static const Duration _releaseTime = Duration(milliseconds: 250);

  /// The engine starts an isolate for every sound it loads, but decodes them one
  /// by one. Loading all 88 at once freezes the splash and saves no time.
  static const int _parallelLoads = 4;

  final ValueNotifier<AudioStatus> status = ValueNotifier(AudioStatus.loading);

  final Map<String, AudioSource> _sources = {};
  bool _wanted = false;
  bool _running = false;
  Future<void> _pending = Future.value();

  /// Starts the engine and loads all notes. Safe to call repeatedly, and to
  /// call again after a failure.
  Future<void> init() {
    _wanted = true;
    return _sync();
  }

  /// Releases the audio device while the app is in the background. The engine
  /// cannot pause its output on Android, so it is shut down instead.
  Future<void> suspend() {
    _wanted = false;
    return _sync();
  }

  /// Runs starts and stops strictly one after another, so quickly leaving and
  /// reopening the app always ends in the last requested state.
  Future<void> _sync() {
    return _pending = _pending.then((_) async {
      if (_wanted && !_running) {
        await _start();
      } else if (!_wanted && _running) {
        await _stop();
      }
    });
  }

  Future<void> _start() async {
    status.value = AudioStatus.loading;
    try {
      final soloud = SoLoud.instance;
      await soloud.init(sampleRate: _sampleRate, bufferSize: _bufferSize);
      // At the limit the engine refuses new notes. Ten fingers on chords need 40,
      // and released notes count until they have faded; the default is 16.
      soloud.setMaxActiveVoiceCount(64);
      await _loadNotes(soloud);
      _running = true;
      status.value = AudioStatus.ready;
    } catch (e) {
      debugPrint('Audio could not start: $e');
      await _stop();
      status.value = AudioStatus.failed;
    }
  }

  Future<void> _loadNotes(SoLoud soloud) async {
    final waiting = NoteModel.getAll88Notes().iterator;
    Future<void> load() async {
      while (waiting.moveNext()) {
        final note = waiting.current;
        _sources[note.id] = await soloud.loadAsset('assets/${note.soundAsset}');
      }
    }

    await Future.wait([for (int i = 0; i < _parallelLoads; i++) load()]);
  }

  Future<void> _stop() async {
    _running = false;
    _sources.clear();
    try {
      if (SoLoud.instance.isInitialized) await SoLoud.instance.deinitAsync();
    } catch (e) {
      debugPrint('Audio could not stop cleanly: $e');
    }
  }

  PlayingNote playNote(String noteId) {
    final source = _sources[noteId];
    if (!_running || source == null) return PlayingNote(noteId);
    try {
      return PlayingNote(noteId, SoLoud.instance.play(source, volume: _noteVolume));
    } catch (e) {
      debugPrint('Error playing note $noteId: $e');
      return PlayingNote(noteId);
    }
  }

  /// Fades the note out, like a damper falling back onto the string.
  void releaseNote(PlayingNote note) {
    final handle = note.handle;
    if (!_running || handle == null) return;
    try {
      if (!SoLoud.instance.getIsValidVoiceHandle(handle)) return;
      SoLoud.instance.fadeVolume(handle, 0, _releaseTime);
      SoLoud.instance.scheduleStop(handle, _releaseTime);
    } catch (e) {
      debugPrint('Error releasing note ${note.noteId}: $e');
    }
  }
}
