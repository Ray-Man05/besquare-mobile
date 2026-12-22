import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:smart_absence/voice/wav_encoder.dart';

void main() {
  group('pcm16ToWav', () {
    test('wraps PCM16 bytes in a valid mono 16 kHz WAV header', () {
      final pcm = Uint8List.fromList([0x01, 0x02, 0x7f, 0x80]);

      final wav = pcm16ToWav(pcm);
      final data = ByteData.sublistView(wav);

      expect(wav.length, 44 + 4);
      expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
      expect(data.getUint32(4, Endian.little), 36 + 4);
      expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
      expect(String.fromCharCodes(wav.sublist(12, 16)), 'fmt ');
      expect(data.getUint32(16, Endian.little), 16);
      expect(data.getUint16(20, Endian.little), 1);
      expect(data.getUint16(22, Endian.little), 1);
      expect(data.getUint32(24, Endian.little), 16000);
      expect(data.getUint32(28, Endian.little), 32000);
      expect(data.getUint16(32, Endian.little), 2);
      expect(data.getUint16(34, Endian.little), 16);
      expect(String.fromCharCodes(wav.sublist(36, 40)), 'data');
      expect(data.getUint32(40, Endian.little), 4);
      expect(wav.sublist(44), [0x01, 0x02, 0x7f, 0x80]);
    });

    test('empty PCM produces a valid 44-byte header', () {
      final wav = pcm16ToWav(Uint8List(0));
      final data = ByteData.sublistView(wav);

      expect(wav.length, 44);
      expect(data.getUint32(4, Endian.little), 36);
      expect(data.getUint32(40, Endian.little), 0);
    });
  });
}
