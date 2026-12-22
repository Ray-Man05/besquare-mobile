/// Enregistrement vocal éphémère en mémoire (PCM16 16 kHz mono → WAV).
///
/// Aucun fichier audio n'est écrit sur le téléphone : le flux PCM est
/// collecté dans un buffer mémoire puis converti en WAV pour l'appel HTTP.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:record/record.dart';

import 'wav_encoder.dart';

/// Interface d'enregistrement, injectable dans les tests.
abstract class VoiceRecorder {
  Future<bool> hasPermission();

  Future<void> start({
    void Function(Object error)? onError,
    void Function()? onDone,
  });

  Future<Uint8List?> stop();
  Future<void> cancel();
  Future<void> dispose();
}

class RecordVoiceRecorder implements VoiceRecorder {
  final AudioRecorder _recorder;
  final BytesBuilder _pcm = BytesBuilder(copy: false);
  StreamSubscription<Uint8List>? _subscription;
  bool _recording = false;
  bool _starting = false;
  bool _disposed = false;

  RecordVoiceRecorder({AudioRecorder? recorder})
    : _recorder = recorder ?? AudioRecorder();

  @override
  Future<bool> hasPermission() => _recorder.hasPermission();

  @override
  Future<void> start({
    void Function(Object error)? onError,
    void Function()? onDone,
  }) async {
    if (_disposed || _recording || _starting) return;
    _starting = true;
    _pcm.clear();
    try {
      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );
      if (_disposed) {
        try {
          await _recorder.cancel();
        } catch (_) {}
        return;
      }
      _recording = true;
      _subscription = stream.listen(
        (chunk) {
          if (_recording) _pcm.add(chunk);
        },
        onError: (Object error, StackTrace stackTrace) {
          _recording = false;
          onError?.call(error);
        },
        onDone: () {
          _recording = false;
          onDone?.call();
        },
      );
    } finally {
      _starting = false;
    }
  }

  @override
  Future<Uint8List?> stop() async {
    if (!_recording) return null;
    _recording = false;
    final subscription = _subscription;
    _subscription = null;
    try {
      await _recorder.stop();
    } catch (_) {
      // Native stop failure: force cleanup so capture cannot stay active.
      try {
        await _recorder.cancel();
      } catch (_) {}
    }
    try {
      await subscription?.cancel();
    } catch (_) {}
    final pcm = _pcm.takeBytes();
    if (pcm.isEmpty) return null;
    // PCM16 : on ignore une éventuelle fin d'octet impaire.
    final usable = pcm.length.isOdd
        ? Uint8List.sublistView(pcm, 0, pcm.length - 1)
        : pcm;
    if (usable.isEmpty) return null;
    return pcm16ToWav(usable);
  }

  @override
  Future<void> cancel() async {
    _recording = false;
    _pcm.clear();
    final subscription = _subscription;
    _subscription = null;
    try {
      await _recorder.cancel();
    } catch (_) {}
    try {
      await subscription?.cancel();
    } catch (_) {}
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    await cancel();
    try {
      await _recorder.dispose();
    } catch (_) {}
  }
}
