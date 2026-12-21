import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:record/record.dart';

import 'package:smart_absence/voice/voice_recorder.dart';

class _MockAudioRecorder extends Mock implements AudioRecorder {}

void main() {
  late _MockAudioRecorder raw;
  late StreamController<Uint8List> controller;

  setUpAll(() {
    registerFallbackValue(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 16000,
        numChannels: 1,
      ),
    );
  });

  setUp(() {
    raw = _MockAudioRecorder();
    controller = StreamController<Uint8List>();
    when(() => raw.hasPermission()).thenAnswer((_) async => true);
    when(() => raw.startStream(any())).thenAnswer((_) async => controller.stream);
    when(() => raw.stop()).thenAnswer((_) async => null);
    when(() => raw.cancel()).thenAnswer((_) async {});
    when(() => raw.dispose()).thenAnswer((_) async {});
  });

  tearDown(() {
    if (!controller.isClosed) unawaited(controller.close());
  });

  test('buffers PCM chunks in memory and returns a WAV on stop', () async {
    final recorder = RecordVoiceRecorder(recorder: raw);

    await recorder.start();
    final config = verify(() => raw.startStream(captureAny())).captured.single
        as RecordConfig;
    expect(config.encoder, AudioEncoder.pcm16bits);
    expect(config.sampleRate, 16000);
    expect(config.numChannels, 1);

    controller.add(Uint8List.fromList([1, 2, 3, 4]));
    await Future<void>.delayed(Duration.zero);
    final wav = await recorder.stop();

    expect(wav, isNotNull);
    expect(String.fromCharCodes(wav!.sublist(0, 4)), 'RIFF');
    expect(wav.sublist(44), [1, 2, 3, 4]);
  });

  test('trims an odd trailing byte before building the WAV', () async {
    final recorder = RecordVoiceRecorder(recorder: raw);
    await recorder.start();
    controller.add(Uint8List.fromList([1, 2, 3]));
    await Future<void>.delayed(Duration.zero);

    final wav = await recorder.stop();

    expect(wav, isNotNull);
    expect(wav!.length, 46);
    expect(wav.sublist(44), [1, 2]);
  });

  test('returns null when no audio was received', () async {
    final recorder = RecordVoiceRecorder(recorder: raw);
    await recorder.start();

    expect(await recorder.stop(), isNull);
    verify(() => raw.stop()).called(1);
  });

  test('stop failure forces native cleanup and keeps buffered audio', () async {
    when(() => raw.stop()).thenThrow(Exception('stop failed'));
    final recorder = RecordVoiceRecorder(recorder: raw);
    await recorder.start();
    controller.add(Uint8List.fromList([5, 6]));
    await Future<void>.delayed(Duration.zero);

    final wav = await recorder.stop();

    expect(wav, isNotNull);
    expect(wav!.sublist(44), [5, 6]);
    verify(() => raw.cancel()).called(1);
  });

  test('stream errors notify the callback and stop buffering', () async {
    final recorder = RecordVoiceRecorder(recorder: raw);
    Object? streamError;
    await recorder.start(onError: (error) => streamError = error);

    controller.addError(Exception('microphone lost'));
    await Future<void>.delayed(Duration.zero);

    expect(streamError, isA<Exception>());
    expect(await recorder.stop(), isNull);
  });

  test('dispose cancels native capture and ignores later start', () async {
    final recorder = RecordVoiceRecorder(recorder: raw);
    await recorder.start();
    await recorder.dispose();

    verify(() => raw.cancel()).called(1);
    verify(() => raw.dispose()).called(1);

    clearInteractions(raw);
    await recorder.start();
    verifyNever(() => raw.startStream(any()));
  });

  test('dispose during pending start cancels the native stream', () async {
    final streamCompleter = Completer<Stream<Uint8List>>();
    when(() => raw.startStream(any())).thenAnswer((_) => streamCompleter.future);
    final recorder = RecordVoiceRecorder(recorder: raw);

    final starting = recorder.start();
    await recorder.dispose();
    streamCompleter.complete(controller.stream);
    await starting;

    verify(() => raw.cancel()).called(greaterThanOrEqualTo(1));
    expect(await recorder.stop(), isNull);
  });
}
