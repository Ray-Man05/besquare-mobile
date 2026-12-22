/// Encodage WAV PCM16 en mémoire (aucun fichier temporaire).
library;

import 'dart:typed_data';

/// Enveloppe des échantillons PCM16 little-endian dans un en-tête WAV
/// (RIFF/WAVE, format PCM, 16 bits).
///
/// Par défaut : 16 kHz mono, le format attendu par `POST /voice/transcribe`.
Uint8List pcm16ToWav(
  Uint8List pcm16, {
  int sampleRate = 16000,
  int channels = 1,
}) {
  const headerSize = 44;
  final bytesPerSample = 2;
  final blockAlign = channels * bytesPerSample;
  final byteRate = sampleRate * blockAlign;
  final dataLength = pcm16.length;
  final out = Uint8List(headerSize + dataLength);
  final data = ByteData.sublistView(out);

  void writeAscii(int offset, String text) {
    for (var i = 0; i < text.length; i++) {
      out[offset + i] = text.codeUnitAt(i);
    }
  }

  writeAscii(0, 'RIFF');
  data.setUint32(4, 36 + dataLength, Endian.little);
  writeAscii(8, 'WAVE');
  writeAscii(12, 'fmt ');
  data.setUint32(16, 16, Endian.little); // taille du bloc fmt
  data.setUint16(20, 1, Endian.little); // PCM
  data.setUint16(22, channels, Endian.little);
  data.setUint32(24, sampleRate, Endian.little);
  data.setUint32(28, byteRate, Endian.little);
  data.setUint16(32, blockAlign, Endian.little);
  data.setUint16(34, 16, Endian.little); // bits par échantillon
  writeAscii(36, 'data');
  data.setUint32(40, dataLength, Endian.little);
  out.setRange(headerSize, headerSize + dataLength, pcm16);
  return out;
}
