import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:smart_absence/services/camera_capture_service.dart';

class _FakePicker extends ImagePicker {
  XFile? nextVideo;
  ImageSource? requestedSource;
  Duration? requestedMaxDuration;

  @override
  Future<XFile?> pickVideo({
    required ImageSource source,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    Duration? maxDuration,
  }) async {
    requestedSource = source;
    requestedMaxDuration = maxDuration;
    return nextVideo;
  }
}

void main() {
  group('CameraCaptureService.captureVideo', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('capture_video_test');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('returns null when the user cancels recording', () async {
      final picker = _FakePicker();
      final service = CameraCaptureService(picker: picker);

      final result = await service.captureVideo(maxDurationSeconds: 30);

      expect(result, isNull);
      expect(picker.requestedSource, ImageSource.camera);
      expect(picker.requestedMaxDuration, const Duration(seconds: 30));
    });

    test('returns video bytes and deletes the cached video file', () async {
      final file = File('${tempDir.path}/clip.mp4');
      await file.writeAsBytes([1, 2, 3, 4]);
      final picker = _FakePicker()..nextVideo = XFile(file.path);
      final service = CameraCaptureService(picker: picker);

      final bytes = await service.captureVideo();

      expect(bytes, [1, 2, 3, 4]);
      expect(await file.exists(), isFalse);
    });

    test('rejects a video larger than maxVideoBytes and deletes it', () async {
      final file = File('${tempDir.path}/big.mp4');
      await file.writeAsBytes(List.filled(20, 7));
      final picker = _FakePicker()..nextVideo = XFile(file.path);
      final service = CameraCaptureService(picker: picker);

      await expectLater(
        service.captureVideo(maxVideoBytes: 10),
        throwsA(isA<CameraCaptureException>()),
      );
      expect(await file.exists(), isFalse);
    });
  });
}
