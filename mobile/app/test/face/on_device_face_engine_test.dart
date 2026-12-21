import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:opencv_dart/opencv_dart.dart' as cv;

void main() {
  test('YuNet + SFace produce a 128-D embedding from the sample face', () {
    final yunetPath =
        File('assets/models/face_detection_yunet_2023mar.onnx').absolute.path;
    final sfacePath = File(
      'assets/models/face_recognition_sface_2021dec_int8.onnx',
    ).absolute.path;
    final imagePath =
        File('../../face_test/known_faces/the-dictator.png').absolute.path;
    expect(File(yunetPath).existsSync(), isTrue);
    expect(File(sfacePath).existsSync(), isTrue);
    expect(File(imagePath).existsSync(), isTrue);

    final detector = cv.FaceDetectorYN.fromFile(
      yunetPath,
      '',
      (320, 320),
      scoreThreshold: 0.7,
      nmsThreshold: 0.3,
    );
    final recognizer = cv.FaceRecognizerSF.fromFile(sfacePath, '');
    cv.Mat? image;
    cv.Mat? resized;
    cv.Mat? detections;
    cv.Mat? row;
    cv.Mat? aligned;
    cv.Mat? feature;
    try {
      image = cv.imdecode(File(imagePath).readAsBytesSync(), cv.IMREAD_COLOR);
      expect(image.isEmpty, isFalse);
      if (math.max(image.cols, image.rows) > 1024) {
        final scale = 1024 / math.max(image.cols, image.rows);
        resized = cv.resize(
          image,
          ((image.cols * scale).round(), (image.rows * scale).round()),
        );
      }
      final input = resized ?? image;
      detector.setInputSize((input.cols, input.rows));
      detections = detector.detect(input);
      expect(detections.isEmpty, isFalse);
      expect(detections.rows, greaterThanOrEqualTo(1));

      row = detections.row(0);
      final values = row.toList().first.map((v) => v.toDouble()).toList();
      expect(values.length, 15);
      expect(values[14], greaterThan(0.7));

      aligned = recognizer.alignCrop(input, row);
      feature = recognizer.feature(aligned, clone: true);
      final embeddings = feature.toList();
      final embedding = embeddings.first.map((v) => v.toDouble()).toList();
      expect(embedding.length, 128);

      var normSquared = 0.0;
      for (final value in embedding) {
        expect(value.isFinite, isTrue);
        normSquared += value * value;
      }
      expect(math.sqrt(normSquared), greaterThan(0));
    } finally {
      feature?.dispose();
      aligned?.dispose();
      row?.dispose();
      detections?.dispose();
      if (resized != null) resized.dispose();
      image?.dispose();
      recognizer.dispose();
      detector.dispose();
    }
  });
}
