// Service de capture d'images pour le service IA BeSquare.
//
// Utilise image_picker pour prendre des photos depuis l'appareil photo
// de l'appareil. Les images sont retournées sous forme d'octets (Uint8List)
// pretes a etre envoyees au service IA via AiServiceClient.
//
// Deux cas d'usage :
// - Inscription : 1 a 5 photos d'un etudiant (POST /face/enroll)
// - Scan de classe : 1 a 8 frames d'une seance (POST /face/scan)

import 'dart:io';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Erreur levee par le service de capture.
class CameraCaptureException implements Exception {
  final String message;
  const CameraCaptureException(this.message);

  @override
  String toString() => 'CameraCaptureException: $message';
}

/// Service de capture d'images depuis l'appareil photo.
class CameraCaptureService {
  /// Limite par défaut d'une vidéo (alignée sur AI_MAX_VIDEO_BYTES côté service).
  static const int defaultMaxVideoBytes = 50 * 1024 * 1024;

  final ImagePicker _picker;

  CameraCaptureService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  /// Prend une seule photo depuis l'appareil photo.
  ///
  /// Retourne les octets de l'image JPEG, ou null si l'utilisateur annule.
  Future<Uint8List?> captureImage({
    int imageQuality = 85,
    double maxWidth = 1600,
    double maxHeight = 1600,
  }) async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: imageQuality,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
      );
      if (photo == null) return null;
      return await photo.readAsBytes();
    } catch (e) {
      throw CameraCaptureException(
        'Echec de la capture d\'image : $e',
      );
    }
  }

  /// Prend plusieurs photos en sequence depuis l'appareil photo.
  ///
  /// [count] est le nombre de photos a prendre (entre 1 et 8).
  /// Retourne la liste des octets de chaque image.
  ///
  /// Si l'utilisateur annule avant d'avoir pris toutes les photos, retourne
  /// les photos deja capturees (peut etre vide).
  Future<List<Uint8List>> captureMultiple({
    required int count,
    int imageQuality = 85,
    double maxWidth = 1600,
    double maxHeight = 1600,
  }) async {
    if (count < 1 || count > 8) {
      throw ArgumentError('count doit etre compris entre 1 et 8.');
    }

    final List<Uint8List> images = [];
    for (var i = 0; i < count; i++) {
      final bytes = await captureImage(
        imageQuality: imageQuality,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
      );
      if (bytes == null) {
        // L'utilisateur a annule : on s'arrete avec ce qu'on a.
        break;
      }
      images.add(bytes);
    }
    return images;
  }

  /// Prend une photo depuis la galerie (fallback si l'appareil photo est
  /// indisponible).
  Future<Uint8List?> pickFromGallery({
    int imageQuality = 85,
    double maxWidth = 1600,
    double maxHeight = 1600,
  }) async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: imageQuality,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
      );
      if (photo == null) return null;
      return await photo.readAsBytes();
    } catch (e) {
      throw CameraCaptureException(
        'Echec de la selection depuis la galerie : $e',
      );
    }
  }

  /// Enregistre une vidéo et retourne son chemin local (sans lire son contenu).
  /// L'appelant doit supprimer le fichier après extraction des cadres.
  Future<String?> pickVideoFile({int? maxDurationSeconds}) async {
    try {
      final XFile? video = await _picker.pickVideo(
        source: ImageSource.camera,
        maxDuration: maxDurationSeconds == null
            ? null
            : Duration(seconds: maxDurationSeconds),
      );
      return video?.path;
    } catch (e) {
      throw CameraCaptureException(
        'Echec de l\'enregistrement vidéo : $e',
      );
    }
  }

  /// Supprime un fichier vidéo temporaire du cache.
  Future<void> deleteVideoFile(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Le nettoyage du cache ne doit pas masquer le résultat.
    }
  }

  /// Enregistre une vidéo depuis l'appareil photo.
  ///
  /// Retourne les octets de la vidéo, ou null si l'utilisateur annule.
  /// La vidéo temporaire créée par image_picker est supprimée dans tous les
  /// cas (annulation, taille dépassée, succès) pour ne jamais laisser de
  /// vidéo brute dans le cache de l'application.
  Future<Uint8List?> captureVideo({
    int? maxDurationSeconds,
    int maxVideoBytes = defaultMaxVideoBytes,
  }) async {
    XFile? video;
    try {
      video = await _picker.pickVideo(
        source: ImageSource.camera,
        maxDuration: maxDurationSeconds == null
            ? null
            : Duration(seconds: maxDurationSeconds),
      );
      if (video == null) return null;
      final file = File(video.path);
      final length = await file.length();
      if (length > maxVideoBytes) {
        final maxMb = (maxVideoBytes / (1024 * 1024)).round();
        throw CameraCaptureException(
          'La vidéo est trop volumineuse (max $maxMb Mo).',
        );
      }
      return await file.readAsBytes();
    } on CameraCaptureException {
      rethrow;
    } catch (e) {
      throw CameraCaptureException(
        'Echec de l\'enregistrement vidéo : $e',
      );
    } finally {
      if (video != null) {
        try {
          final file = File(video.path);
          if (await file.exists()) await file.delete();
        } catch (_) {
          // Le nettoyage du cache ne doit pas masquer le résultat.
        }
      }
    }
  }
}
