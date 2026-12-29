/// Extraction locale de cadres depuis une vidéo (Android MediaMetadataRetriever).
///
/// Les cadres ne quittent jamais l'appareil : ils sont analysés localement par
/// [OnDeviceFaceEngine] puis supprimés.
library;

import 'package:flutter/services.dart';

class VideoFrameExtractorException implements Exception {
  final String message;
  const VideoFrameExtractorException(this.message);

  @override
  String toString() => message;
}

class VideoFrameExtractor {
  static const MethodChannel _channel = MethodChannel(
    'com.fstmarrakech.smart_absence/frames',
  );

  /// Extrait jusqu'à 8 images JPEG de la vidéo [path].
  Future<List<Uint8List>> extractFrames({required String path}) async {
    try {
      final result = await _channel.invokeMethod<List<Object?>>('extractFrames', {
        'path': path,
        'maxFrames': 8,
      });
      if (result == null) return const [];
      return result
          .whereType<Uint8List>()
          .toList(growable: false);
    } on PlatformException catch (e) {
      throw VideoFrameExtractorException(
        'Impossible de lire la vidéo : ${e.message ?? e.code}',
      );
    } on MissingPluginException {
      throw const VideoFrameExtractorException(
        'Extraction vidéo indisponible sur cet appareil.',
      );
    }
  }
}
