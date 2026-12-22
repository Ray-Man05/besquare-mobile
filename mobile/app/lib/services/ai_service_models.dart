// Modèles de données pour le service IA BeSquare (FastAPI).
//
// Ces modèles mirrorent le contrat OpenAPI :
// ai-service/contract/openapi.yaml
//
// Le service IA ne stocke ni n'expose jamais d'images, noms ou emails :
// l'identité côté IA est le Firebase uid (studentId).

/// Réponse GET /health
class HealthResponse {
  final String status;
  final String serviceVersion;
  final String modelVersion;
  final int templatesLoaded;
  final double uptimeSeconds;

  const HealthResponse({
    required this.status,
    required this.serviceVersion,
    required this.modelVersion,
    required this.templatesLoaded,
    required this.uptimeSeconds,
  });

  factory HealthResponse.fromMap(Map<String, dynamic> map) {
    return HealthResponse(
      status: map['status'] as String,
      serviceVersion: map['serviceVersion'] as String,
      modelVersion: map['modelVersion'] as String,
      templatesLoaded: (map['templatesLoaded'] as num).toInt(),
      uptimeSeconds: (map['uptimeSeconds'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'status': status,
      'serviceVersion': serviceVersion,
      'modelVersion': modelVersion,
      'templatesLoaded': templatesLoaded,
      'uptimeSeconds': uptimeSeconds,
    };
  }

  @override
  String toString() {
    return 'HealthResponse(status: $status, modelVersion: $modelVersion, '
        'templatesLoaded: $templatesLoaded)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is HealthResponse &&
        other.status == status &&
        other.serviceVersion == serviceVersion &&
        other.modelVersion == modelVersion &&
        other.templatesLoaded == templatesLoaded &&
        other.uptimeSeconds == uptimeSeconds;
  }

  @override
  int get hashCode =>
      status.hashCode ^
      serviceVersion.hashCode ^
      modelVersion.hashCode ^
      templatesLoaded.hashCode ^
      uptimeSeconds.hashCode;
}

/// Réponse POST /voice/transcribe (transcription locale Whisper).
class VoiceTranscriptionResponse {
  final String transcript;
  final String language;
  final String model;
  final double durationSeconds;

  const VoiceTranscriptionResponse({
    required this.transcript,
    required this.language,
    required this.model,
    required this.durationSeconds,
  });

  factory VoiceTranscriptionResponse.fromMap(Map<String, dynamic> map) {
    return VoiceTranscriptionResponse(
      transcript: map['transcript'] as String,
      language: map['language'] as String,
      model: map['model'] as String,
      durationSeconds: (map['durationSeconds'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'transcript': transcript,
      'language': language,
      'model': model,
      'durationSeconds': durationSeconds,
    };
  }
}

/// Un candidat de reconnaissance pour un visage détecté.
class Candidate {
  final String studentId;
  final double distance;
  final double score;

  const Candidate({
    required this.studentId,
    required this.distance,
    required this.score,
  });

  factory Candidate.fromMap(Map<String, dynamic> map) {
    return Candidate(
      studentId: map['studentId'] as String,
      distance: (map['distance'] as num).toDouble(),
      score: (map['score'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'distance': distance,
      'score': score,
    };
  }

  @override
  String toString() =>
      'Candidate(studentId: $studentId, distance: $distance, score: $score)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Candidate &&
        other.studentId == studentId &&
        other.distance == distance &&
        other.score == score;
  }

  @override
  int get hashCode =>
      studentId.hashCode ^ distance.hashCode ^ score.hashCode;
}

/// Boîte de détection d'un visage dans une image source.
class Box {
  final int top;
  final int right;
  final int bottom;
  final int left;

  const Box({
    required this.top,
    required this.right,
    required this.bottom,
    required this.left,
  });

  factory Box.fromMap(Map<String, dynamic> map) {
    return Box(
      top: (map['top'] as num).toInt(),
      right: (map['right'] as num).toInt(),
      bottom: (map['bottom'] as num).toInt(),
      left: (map['left'] as num).toInt(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'top': top,
      'right': right,
      'bottom': bottom,
      'left': left,
    };
  }

  @override
  String toString() => 'Box(top: $top, right: $right, bottom: $bottom, left: $left)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Box &&
        other.top == top &&
        other.right == right &&
        other.bottom == bottom &&
        other.left == left;
  }

  @override
  int get hashCode =>
      top.hashCode ^ right.hashCode ^ bottom.hashCode ^ left.hashCode;
}

/// Détection d'un visage dans une frame donnée.
class Detection {
  final int frameIndex;
  final Box box;
  final List<Candidate> candidates;

  const Detection({
    required this.frameIndex,
    required this.box,
    required this.candidates,
  });

  factory Detection.fromMap(Map<String, dynamic> map) {
    return Detection(
      frameIndex: (map['frameIndex'] as num).toInt(),
      box: Box.fromMap(map['box'] as Map<String, dynamic>),
      candidates: (map['candidates'] as List)
          .map((c) => Candidate.fromMap(c as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'frameIndex': frameIndex,
      'box': box.toMap(),
      'candidates': candidates.map((c) => c.toMap()).toList(),
    };
  }

  @override
  String toString() =>
      'Detection(frameIndex: $frameIndex, box: $box, candidates: ${candidates.length})';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Detection &&
        other.frameIndex == frameIndex &&
        other.box == box &&
        listEquals(other.candidates, candidates);
  }

  @override
  int get hashCode =>
      frameIndex.hashCode ^ box.hashCode ^ Object.hashAll(candidates);
}

/// Proposition de reconnaissance par étudiant (agrégée sur les frames).
class Proposal {
  final String studentId;
  final double bestDistance;
  final double bestScore;
  final int hits;
  final int framesProcessed;
  final double margin;
  final bool accepted;

  const Proposal({
    required this.studentId,
    required this.bestDistance,
    required this.bestScore,
    required this.hits,
    required this.framesProcessed,
    required this.margin,
    required this.accepted,
  });

  factory Proposal.fromMap(Map<String, dynamic> map) {
    return Proposal(
      studentId: map['studentId'] as String,
      bestDistance: (map['bestDistance'] as num).toDouble(),
      bestScore: (map['bestScore'] as num).toDouble(),
      hits: (map['hits'] as num).toInt(),
      framesProcessed: (map['framesProcessed'] as num).toInt(),
      margin: (map['margin'] as num).toDouble(),
      accepted: map['accepted'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'bestDistance': bestDistance,
      'bestScore': bestScore,
      'hits': hits,
      'framesProcessed': framesProcessed,
      'margin': margin,
      'accepted': accepted,
    };
  }

  @override
  String toString() =>
      'Proposal(studentId: $studentId, bestDistance: $bestDistance, '
      'hits: $hits, accepted: $accepted)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Proposal &&
        other.studentId == studentId &&
        other.bestDistance == bestDistance &&
        other.bestScore == bestScore &&
        other.hits == hits &&
        other.framesProcessed == framesProcessed &&
        other.margin == margin &&
        other.accepted == accepted;
  }

  @override
  int get hashCode =>
      studentId.hashCode ^
      bestDistance.hashCode ^
      bestScore.hashCode ^
      hits.hashCode ^
      framesProcessed.hashCode ^
      margin.hashCode ^
      accepted.hashCode;
}

/// Rejet d'une frame lors d'un scan.
class FrameRejection {
  final int index;
  final String reason;

  const FrameRejection({
    required this.index,
    required this.reason,
  });

  factory FrameRejection.fromMap(Map<String, dynamic> map) {
    return FrameRejection(
      index: (map['index'] as num).toInt(),
      reason: map['reason'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'index': index,
      'reason': reason,
    };
  }

  @override
  String toString() => 'FrameRejection(index: $index, reason: $reason)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FrameRejection &&
        other.index == index &&
        other.reason == reason;
  }

  @override
  int get hashCode => index.hashCode ^ reason.hashCode;
}

/// Résultat d'inscription par image (enroll).
class EnrollItem {
  final int index;
  final bool ok;
  final int? facePx;
  final double? blurScore;
  final double? brightness;
  final List<String> reasons;

  const EnrollItem({
    required this.index,
    required this.ok,
    this.facePx,
    this.blurScore,
    this.brightness,
    this.reasons = const [],
  });

  factory EnrollItem.fromMap(Map<String, dynamic> map) {
    return EnrollItem(
      index: (map['index'] as num).toInt(),
      ok: map['ok'] as bool? ?? false,
      facePx: (map['facePx'] as num?)?.toInt(),
      blurScore: (map['blurScore'] as num?)?.toDouble(),
      brightness: (map['brightness'] as num?)?.toDouble(),
      reasons: (map['reasons'] as List?)
          ?.map((r) => r as String)
          .toList() ??
      const [],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'index': index,
      'ok': ok,
      'facePx': facePx,
      'blurScore': blurScore,
      'brightness': brightness,
      'reasons': reasons,
    };
  }

  @override
  String toString() =>
      'EnrollItem(index: $index, ok: $ok, reasons: $reasons)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is EnrollItem &&
        other.index == index &&
        other.ok == ok &&
        other.facePx == facePx &&
        other.blurScore == blurScore &&
        other.brightness == brightness &&
        listEquals(other.reasons, reasons);
  }

  @override
  int get hashCode =>
      index.hashCode ^
      ok.hashCode ^
      facePx.hashCode ^
      blurScore.hashCode ^
      brightness.hashCode ^
      Object.hashAll(reasons);
}

/// Réponse POST /face/enroll
class EnrollResponse {
  final String studentId;
  final int accepted;
  final int rejected;
  final int templateCount;
  final String modelVersion;
  final String consentVersion;
  final List<EnrollItem> items;

  const EnrollResponse({
    required this.studentId,
    required this.accepted,
    required this.rejected,
    required this.templateCount,
    required this.modelVersion,
    required this.consentVersion,
    required this.items,
  });

  factory EnrollResponse.fromMap(Map<String, dynamic> map) {
    return EnrollResponse(
      studentId: map['studentId'] as String,
      accepted: (map['accepted'] as num).toInt(),
      rejected: (map['rejected'] as num).toInt(),
      templateCount: (map['templateCount'] as num).toInt(),
      modelVersion: map['modelVersion'] as String,
      consentVersion: map['consentVersion'] as String,
      items: (map['items'] as List)
          .map((i) => EnrollItem.fromMap(i as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'accepted': accepted,
      'rejected': rejected,
      'templateCount': templateCount,
      'modelVersion': modelVersion,
      'consentVersion': consentVersion,
      'items': items.map((i) => i.toMap()).toList(),
    };
  }

  @override
  String toString() =>
      'EnrollResponse(studentId: $studentId, accepted: $accepted, '
      'rejected: $rejected, templateCount: $templateCount)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is EnrollResponse &&
        other.studentId == studentId &&
        other.accepted == accepted &&
        other.rejected == rejected &&
        other.templateCount == templateCount &&
        other.modelVersion == modelVersion &&
        other.consentVersion == consentVersion &&
        listEquals(other.items, items);
  }

  @override
  int get hashCode =>
      studentId.hashCode ^
      accepted.hashCode ^
      rejected.hashCode ^
      templateCount.hashCode ^
      modelVersion.hashCode ^
      consentVersion.hashCode ^
      Object.hashAll(items);
}

/// Réponse POST /face/scan
class ScanResponse {
  final String requestId;
  final String modelVersion;
  final int framesReceived;
  final int framesProcessed;
  final List<FrameRejection> framesRejected;
  final List<Detection> detections;
  final List<Proposal> proposals;

  const ScanResponse({
    required this.requestId,
    required this.modelVersion,
    required this.framesReceived,
    required this.framesProcessed,
    required this.framesRejected,
    required this.detections,
    required this.proposals,
  });

  factory ScanResponse.fromMap(Map<String, dynamic> map) {
    return ScanResponse(
      requestId: map['requestId'] as String,
      modelVersion: map['modelVersion'] as String,
      framesReceived: (map['framesReceived'] as num).toInt(),
      framesProcessed: (map['framesProcessed'] as num).toInt(),
      framesRejected: (map['framesRejected'] as List?)
          ?.map((r) => FrameRejection.fromMap(r as Map<String, dynamic>))
          .toList() ??
          const [],
      detections: (map['detections'] as List)
          .map((d) => Detection.fromMap(d as Map<String, dynamic>))
          .toList(),
      proposals: (map['proposals'] as List)
          .map((p) => Proposal.fromMap(p as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'requestId': requestId,
      'modelVersion': modelVersion,
      'framesReceived': framesReceived,
      'framesProcessed': framesProcessed,
      'framesRejected': framesRejected.map((r) => r.toMap()).toList(),
      'detections': detections.map((d) => d.toMap()).toList(),
      'proposals': proposals.map((p) => p.toMap()).toList(),
    };
  }

  @override
  String toString() =>
      'ScanResponse(requestId: $requestId, modelVersion: $modelVersion, '
      'framesProcessed: $framesProcessed, proposals: ${proposals.length})';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ScanResponse &&
        other.requestId == requestId &&
        other.modelVersion == modelVersion &&
        other.framesReceived == framesReceived &&
        other.framesProcessed == framesProcessed &&
        listEquals(other.framesRejected, framesRejected) &&
        listEquals(other.detections, detections) &&
        listEquals(other.proposals, proposals);
  }

  @override
  int get hashCode =>
      requestId.hashCode ^
      modelVersion.hashCode ^
      framesReceived.hashCode ^
      framesProcessed.hashCode ^
      Object.hashAll(framesRejected) ^
      Object.hashAll(detections) ^
      Object.hashAll(proposals);
}

/// Métadonnées d'inscription d'un étudiant (GET /face/{studentId}).
class FaceStatusResponse {
  final String studentId;
  final bool enrolled;
  final int templateCount;
  final String modelVersion;
  final String? consentVersion;
  final DateTime? updatedAt;

  const FaceStatusResponse({
    required this.studentId,
    required this.enrolled,
    required this.templateCount,
    required this.modelVersion,
    this.consentVersion,
    this.updatedAt,
  });

  factory FaceStatusResponse.fromMap(Map<String, dynamic> map) {
    return FaceStatusResponse(
      studentId: map['studentId'] as String,
      enrolled: map['enrolled'] as bool? ?? false,
      templateCount: (map['templateCount'] as num).toInt(),
      modelVersion: map['modelVersion'] as String,
      consentVersion: map['consentVersion'] as String?,
      updatedAt: map['updatedAt'] == null
          ? null
          : DateTime.parse(map['updatedAt'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'enrolled': enrolled,
      'templateCount': templateCount,
      'modelVersion': modelVersion,
      'consentVersion': consentVersion,
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  @override
  String toString() =>
      'FaceStatusResponse(studentId: $studentId, enrolled: $enrolled, '
      'templateCount: $templateCount)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FaceStatusResponse &&
        other.studentId == studentId &&
        other.enrolled == enrolled &&
        other.templateCount == templateCount &&
        other.modelVersion == modelVersion &&
        other.consentVersion == consentVersion &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode =>
      studentId.hashCode ^
      enrolled.hashCode ^
      templateCount.hashCode ^
      modelVersion.hashCode ^
      consentVersion.hashCode ^
      updatedAt.hashCode;
}

/// Réponse DELETE /face/{studentId}
class DeleteResponse {
  final String studentId;
  final int deleted;
  final String auditId;

  const DeleteResponse({
    required this.studentId,
    required this.deleted,
    required this.auditId,
  });

  factory DeleteResponse.fromMap(Map<String, dynamic> map) {
    return DeleteResponse(
      studentId: map['studentId'] as String,
      deleted: (map['deleted'] as num).toInt(),
      auditId: map['auditId'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'deleted': deleted,
      'auditId': auditId,
    };
  }

  @override
  String toString() =>
      'DeleteResponse(studentId: $studentId, deleted: $deleted, auditId: $auditId)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DeleteResponse &&
        other.studentId == studentId &&
        other.deleted == deleted &&
        other.auditId == auditId;
  }

  @override
  int get hashCode =>
      studentId.hashCode ^ deleted.hashCode ^ auditId.hashCode;
}

/// Visage détecté sur l'appareil : boîte + empreinte 128-D à envoyer au service.
class ScanEmbeddingFace {
  final Box box;
  final List<double> embedding;

  const ScanEmbeddingFace({required this.box, required this.embedding});

  Map<String, dynamic> toMap() {
    return {'box': box.toMap(), 'embedding': embedding};
  }
}

/// Cadre échantillonné sur l'appareil avec les visages détectés.
class ScanEmbeddingFrame {
  final int frameIndex;
  final List<ScanEmbeddingFace> faces;

  const ScanEmbeddingFrame({required this.frameIndex, required this.faces});

  Map<String, dynamic> toMap() {
    return {
      'frameIndex': frameIndex,
      'faces': faces.map((face) => face.toMap()).toList(),
    };
  }
}

/// Helper pour comparer deux listes.
bool listEquals<T>(List<T>? a, List<T>? b) {
  if (a == null || b == null) return a == b;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Erreur levée par le service IA (corps JSON d'erreur).
class AiServiceException implements Exception {
  final String detail;
  final String code;
  final String? requestId;

  AiServiceException({
    required this.detail,
    required this.code,
    this.requestId,
  });

  @override
  String toString() => 'AiServiceException(code: $code, detail: $detail'
      '${requestId == null ? '' : ', requestId: $requestId'})';
}

/// Erreur HTTP générique du service IA.
class AiServiceHttpException implements Exception {
  final int statusCode;
  final String message;

  AiServiceHttpException({
    required this.statusCode,
    required this.message,
  });

  @override
  String toString() => 'AiServiceHttpException(status: $statusCode, $message)';
}
