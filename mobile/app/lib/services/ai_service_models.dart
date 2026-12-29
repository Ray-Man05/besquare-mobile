// Modèles de données pour le service IA BeSquare (FastAPI).
//
// Le service IA ne stocke ni n'expose jamais d'images, noms ou emails :
// l'identité côté IA est le Firebase uid (studentId).

/// Réponse POST /voice/transcribe (transcription locale Whisper).
class VoiceTranscriptionResponse {
  final String transcript;
  final String model;

  const VoiceTranscriptionResponse({
    required this.transcript,
    required this.model,
  });

  factory VoiceTranscriptionResponse.fromMap(Map<String, dynamic> map) {
    return VoiceTranscriptionResponse(
      transcript: map['transcript'] as String,
      model: map['model'] as String,
    );
  }
}

/// Boîte d'un visage détecté sur l'appareil ou dans une image source.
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

  Map<String, dynamic> toMap() => {
        'top': top,
        'right': right,
        'bottom': bottom,
        'left': left,
      };
}

/// Proposition de reconnaissance par étudiant.
class Proposal {
  final String studentId;
  final double bestScore;
  final bool accepted;

  const Proposal({
    required this.studentId,
    required this.bestScore,
    required this.accepted,
  });

  factory Proposal.fromMap(Map<String, dynamic> map) {
    return Proposal(
      studentId: map['studentId'] as String,
      bestScore: (map['bestScore'] as num).toDouble(),
      accepted: map['accepted'] as bool? ?? false,
    );
  }
}

/// Réponse d'inscription avec empreintes calculées sur l'appareil.
class EnrollResponse {
  final int accepted;

  const EnrollResponse({required this.accepted});

  factory EnrollResponse.fromMap(Map<String, dynamic> map) {
    return EnrollResponse(accepted: (map['accepted'] as num).toInt());
  }
}

/// Réponse de scan avec empreintes calculées sur l'appareil.
class ScanResponse {
  final List<Proposal> proposals;

  const ScanResponse({required this.proposals});

  factory ScanResponse.fromMap(Map<String, dynamic> map) {
    return ScanResponse(
      proposals: (map['proposals'] as List)
          .map((proposal) => Proposal.fromMap(proposal as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// Métadonnées d'inscription d'un étudiant (GET /face/{studentId}).
class FaceStatusResponse {
  final bool enrolled;
  final int templateCount;
  final DateTime? updatedAt;

  const FaceStatusResponse({
    required this.enrolled,
    required this.templateCount,
    this.updatedAt,
  });

  factory FaceStatusResponse.fromMap(Map<String, dynamic> map) {
    return FaceStatusResponse(
      enrolled: map['enrolled'] as bool? ?? false,
      templateCount: (map['templateCount'] as num).toInt(),
      updatedAt: map['updatedAt'] == null
          ? null
          : DateTime.parse(map['updatedAt'] as String),
    );
  }
}

/// Visage détecté sur l'appareil : boîte + empreinte 128-D à envoyer au service.
class ScanEmbeddingFace {
  final Box box;
  final List<double> embedding;

  const ScanEmbeddingFace({required this.box, required this.embedding});

  Map<String, dynamic> toMap() => {'box': box.toMap(), 'embedding': embedding};
}

/// Cadre échantillonné sur l'appareil avec les visages détectés.
class ScanEmbeddingFrame {
  final int frameIndex;
  final List<ScanEmbeddingFace> faces;

  const ScanEmbeddingFrame({required this.frameIndex, required this.faces});

  Map<String, dynamic> toMap() => {
        'frameIndex': frameIndex,
        'faces': faces.map((face) => face.toMap()).toList(),
      };
}

/// Erreur levée par le service IA (corps JSON d'erreur).
class AiServiceException implements Exception {
  final String detail;
  final String code;
  final String? requestId;

  AiServiceException({required this.detail, required this.code, this.requestId});

  @override
  String toString() => 'AiServiceException(code: $code, detail: $detail'
      '${requestId == null ? '' : ', requestId: $requestId'})';
}

/// Erreur HTTP générique du service IA.
class AiServiceHttpException implements Exception {
  final int statusCode;
  final String message;

  AiServiceHttpException({required this.statusCode, required this.message});

  @override
  String toString() => 'AiServiceHttpException(status: $statusCode, $message)';
}
