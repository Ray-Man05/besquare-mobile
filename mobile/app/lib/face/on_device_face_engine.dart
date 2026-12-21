/// Détection + empreintes faciales 100% sur l'appareil (YuNet + SFace).
///
/// Aucune image ni vidéo n'est envoyée au service IA : seuls la boîte et les
/// vecteurs 128-D produits ici sont transmis (voir `AiServiceClient.scanEmbeddings`).
library;

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:opencv_dart/opencv_dart.dart' as cv;
import 'package:path_provider/path_provider.dart';

import '../services/ai_service_models.dart';

const String kFaceEmbeddingModelVersion =
    'face_recognition-sface-2021dec-int8-v1';

const String _yunetAsset = 'assets/models/face_detection_yunet_2023mar.onnx';
const String _sfaceAsset =
    'assets/models/face_recognition_sface_2021dec_int8.onnx';

/// Seuil de détection YuNet. 0.6 (défaut OpenCV) reste fiable en basse
/// lumière / visage légèrement incliné, là où 0.7 rejetait des photos nettes.
const double _scoreThreshold = 0.6;

/// Deux boîtes qui se recouvrent à plus de 35 % de la plus petite sont
/// considérées comme le même visage (YuNet peut doubler une boîte inclinée).
const double _duplicateOverlapThreshold = 0.35;

/// Erreur de traitement local (image invalide, modèles indisponibles...).
class FaceEmbeddingException implements Exception {
  final String message;
  const FaceEmbeddingException(this.message);

  @override
  String toString() => message;
}

/// Moteur local : décode une image, détecte les visages (YuNet), aligne et
/// calcule les empreintes 128-D (SFace). Ne fait aucun appel réseau.
class OnDeviceFaceEngine {
  static const String modelVersion = kFaceEmbeddingModelVersion;

  cv.FaceDetectorYN? _detector;
  cv.FaceRecognizerSF? _recognizer;

  bool get isReady => _detector != null && _recognizer != null;

  Future<void> init() async {
    if (isReady) return;
    final files = await ensureModelFiles();
    await initWithModelFiles(files.$1, files.$2);
  }

  /// Extrait les modèles embarqués vers le stockage de l'application (à
  /// appeler sur l'isolate principal) et retourne leurs chemins.
  static Future<(String, String)> ensureModelFiles() async {
    final dir = await getApplicationSupportDirectory();
    final yunetPath = await _ensureAsset(dir, _yunetAsset);
    final sfacePath = await _ensureAsset(dir, _sfaceAsset);
    return (yunetPath, sfacePath);
  }

  /// Initialise le moteur depuis des fichiers déjà extraits. Sans appel de
  /// canal Flutter : utilisable dans un isolate de fond (`Isolate.run`).
  Future<void> initWithModelFiles(String yunetPath, String sfacePath) async {
    if (isReady) return;
    try {
      _detector ??= cv.FaceDetectorYN.fromFile(
        yunetPath,
        '',
        (320, 320),
        scoreThreshold: _scoreThreshold,
        nmsThreshold: 0.3,
      );
      _recognizer ??= cv.FaceRecognizerSF.fromFile(sfacePath, '');
      if (!isReady) {
        throw const FaceEmbeddingException(
          'Modèle de reconnaissance faciale indisponible.',
        );
      }
    } on FaceEmbeddingException {
      rethrow;
    } catch (e) {
      dispose();
      throw FaceEmbeddingException(
        'Impossible de charger le modèle local : $e',
      );
    }
  }

  static Future<String> _ensureAsset(Directory dir, String asset) async {
    final name = asset.split('/').last;
    final file = File('${dir.path}/$name');
    if (await file.exists() && await file.length() > 0) return file.path;
    final data = await rootBundle.load(asset);
    await file.writeAsBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      flush: true,
    );
    return file.path;
  }

  /// Détecte les visages et calcule une empreinte 128-D normalisée par visage.
  Future<List<ScanEmbeddingFace>> detectAndEmbed(Uint8List imageBytes) async {
    await init();
    final detector = _detector!;
    final recognizer = _recognizer!;

    cv.Mat? original;
    cv.Mat? resized;
    try {
      original = cv.imdecode(imageBytes, cv.IMREAD_COLOR);
      if (original.isEmpty) {
        throw const FaceEmbeddingException('Image invalide.');
      }
      final origW = original.cols;
      final origH = original.rows;

      const maxSide = 1024;
      final longSide = math.max(origW, origH);
      if (longSide > maxSide) {
        final scale = maxSide / longSide;
        final w = math.max(16, (origW * scale).round());
        final h = math.max(16, (origH * scale).round());
        resized = cv.resize(original, (w, h));
      }
      final base = resized ?? original;

      // Certains appareils photo (ex. TECNO) enregistrent les photos tournées
      // de 90/180/270° sans balise EXIF. On essaie l'orientation d'origine,
      // puis les 3 rotations, et on s'arrête à la première qui détecte.
      const orientations = <int?>[
        null,
        cv.ROTATE_90_CLOCKWISE,
        cv.ROTATE_180,
        cv.ROTATE_90_COUNTERCLOCKWISE,
      ];
      for (final orientation in orientations) {
        cv.Mat? rotated;
        try {
          final image = orientation == null
              ? base
              : (rotated = cv.rotate(base, orientation));
          final faces = _detectInOrientedImage(
            detector: detector,
            recognizer: recognizer,
            image: image,
            origW: origW,
            origH: origH,
            orientation: orientation,
          );
          if (faces.isNotEmpty) return faces;
        } finally {
          rotated?.dispose();
        }
      }
      return const [];
    } on FaceEmbeddingException {
      rethrow;
    } catch (e) {
      throw FaceEmbeddingException('Analyse faciale locale impossible : $e');
    } finally {
      if (resized != null && !identical(resized, original)) resized.dispose();
      original?.dispose();
    }
  }

  List<ScanEmbeddingFace> _detectInOrientedImage({
    required cv.FaceDetectorYN detector,
    required cv.FaceRecognizerSF recognizer,
    required cv.Mat image,
    required int origW,
    required int origH,
    required int? orientation,
  }) {
    final w = image.cols;
    final h = image.rows;
    detector.setInputSize((w, h));
    cv.Mat? detections;
    try {
      detections = detector.detect(image);
      if (detections.isEmpty) return const [];

      // Récupère les boîtes candidates (score + taille minimale).
      final candidates = <_FaceCandidate>[];
      final rows = detections.rows;
      for (var i = 0; i < rows; i++) {
        final row = detections.row(i);
        try {
          final values = row.toList();
          if (values.isEmpty || values.first.length < 15) continue;
          final data = values.first.map((v) => v.toDouble()).toList();
          final score = data[14];
          if (score < _scoreThreshold) continue;
          final x = data[0];
          final y = data[1];
          final bw = data[2];
          final bh = data[3];
          // Ignore les visages trop petits pour être fiables.
          if (bw < 24 || bh < 24) continue;
          candidates.add(_FaceCandidate(
            rowIndex: i,
            x: x,
            y: y,
            w: bw,
            h: bh,
            score: score,
          ));
        } finally {
          row.dispose();
        }
      }
      if (candidates.isEmpty) return const [];

      // Supprime les doublons (même visage détecté dans deux boîtes
      // fortement recouvrantes) en gardant le meilleur score.
      candidates.sort((a, b) => b.score.compareTo(a.score));
      final kept = <_FaceCandidate>[];
      for (final candidate in candidates) {
        final duplicate = kept.any(
          (k) => k.overlapOverSmaller(candidate) > _duplicateOverlapThreshold,
        );
        if (!duplicate) kept.add(candidate);
      }

      final faces = <ScanEmbeddingFace>[];
      for (final candidate in kept) {
        if (faces.length >= 30) break;
        cv.Mat? row;
        cv.Mat? aligned;
        cv.Mat? feature;
        try {
          row = detections.row(candidate.rowIndex);
          aligned = recognizer.alignCrop(image, row);
          feature = recognizer.feature(aligned, clone: true);
          final featureRows = feature.toList();
          if (featureRows.isEmpty || featureRows.first.isEmpty) continue;
          final embedding = featureRows.first.map((v) => v.toDouble()).toList();

          var norm = 0.0;
          for (final v in embedding) {
            norm += v * v;
          }
          norm = math.sqrt(norm);
          if (norm <= 0 || !norm.isFinite) continue;

          final normalized = embedding.map((v) => v / norm).toList();
          faces.add(
            ScanEmbeddingFace(
              box: _boxToOriginal(
                candidate: candidate,
                orientedW: w,
                orientedH: h,
                origW: origW,
                origH: origH,
                orientation: orientation,
              ),
              embedding: normalized,
            ),
          );
        } finally {
          feature?.dispose();
          aligned?.dispose();
          row?.dispose();
        }
      }
      return faces;
    } finally {
      detections?.dispose();
    }
  }

  /// Convertit une boîte exprimée dans l'image orientée vers l'image d'origine.
  Box _boxToOriginal({
    required _FaceCandidate candidate,
    required int orientedW,
    required int orientedH,
    required int origW,
    required int origH,
    required int? orientation,
  }) {
    final nx0 = candidate.x / orientedW;
    final nx1 = (candidate.x + candidate.w) / orientedW;
    final ny0 = candidate.y / orientedH;
    final ny1 = (candidate.y + candidate.h) / orientedH;

    double bx0;
    double bx1;
    double by0;
    double by1;
    if (orientation == cv.ROTATE_90_CLOCKWISE) {
      // dst(x', y') = src(y', h - x')  ->  base_x = ny, base_y = 1 - nx
      bx0 = ny0;
      bx1 = ny1;
      by0 = 1 - ny1;
      by1 = 1 - ny0;
    } else if (orientation == cv.ROTATE_180) {
      bx0 = 1 - nx1;
      bx1 = 1 - nx0;
      by0 = 1 - ny1;
      by1 = 1 - ny0;
    } else if (orientation == cv.ROTATE_90_COUNTERCLOCKWISE) {
      // dst(x', y') = src(w - y', x')  ->  base_x = 1 - ny, base_y = nx
      bx0 = 1 - ny1;
      bx1 = 1 - ny0;
      by0 = nx0;
      by1 = nx1;
    } else {
      bx0 = nx0;
      bx1 = nx1;
      by0 = ny0;
      by1 = ny1;
    }

    return Box(
      top: _clampInt(by0 * origH, 0, origH),
      right: _clampInt(bx1 * origW, 0, origW),
      bottom: _clampInt(by1 * origH, 0, origH),
      left: _clampInt(bx0 * origW, 0, origW),
    );
  }

  /// Extrait une empreinte pour une photo d'inscription (un seul visage attendu).
  /// Retourne null si aucun visage ou plusieurs visages sont détectés.
  Future<List<double>?> embedSingleFace(Uint8List imageBytes) async {
    final faces = await detectAndEmbed(imageBytes);
    if (faces.length != 1) return null;
    return faces.first.embedding;
  }

  void dispose() {
    _detector?.dispose();
    _recognizer?.dispose();
    _detector = null;
    _recognizer = null;
  }

  static int _clampInt(num value, int min, int max) {
    final rounded = value.round();
    if (rounded < min) return min;
    if (rounded > max) return max;
    return rounded;
  }
}

class _FaceCandidate {
  final int rowIndex;
  final double x;
  final double y;
  final double w;
  final double h;
  final double score;

  const _FaceCandidate({
    required this.rowIndex,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.score,
  });

  double get area => w * h;

  double overlapOverSmaller(_FaceCandidate other) {
    final left = math.max(x, other.x);
    final top = math.max(y, other.y);
    final right = math.min(x + w, other.x + other.w);
    final bottom = math.min(y + h, other.y + other.h);
    final iw = right - left;
    final ih = bottom - top;
    if (iw <= 0 || ih <= 0) return 0;
    final smaller = math.min(area, other.area);
    if (smaller <= 0) return 0;
    return (iw * ih) / smaller;
  }
}
