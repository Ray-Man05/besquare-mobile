/// Réclamation d'un étudiant sur une absence.
class Reclamation {
  final String id;
  final String etudiantId;
  final String seanceId;
  final String text;
  final String? raison;
  final String statut; // 'pending' | 'accepted' | 'rejected'
  final DateTime dateReclamation;
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final String? reviewReason;

  const Reclamation({
    required this.id,
    required this.etudiantId,
    required this.seanceId,
    required this.text,
    this.raison,
    this.statut = 'pending',
    required this.dateReclamation,
    this.reviewedBy,
    this.reviewedAt,
    this.reviewReason,
  });

  Reclamation copyWith({
    String? id,
    String? etudiantId,
    String? seanceId,
    String? text,
    String? raison,
    bool clearRaison = false,
    String? statut,
    DateTime? dateReclamation,
    String? reviewedBy,
    bool clearReviewedBy = false,
    DateTime? reviewedAt,
    bool clearReviewedAt = false,
    String? reviewReason,
    bool clearReviewReason = false,
  }) {
    return Reclamation(
      id: id ?? this.id,
      etudiantId: etudiantId ?? this.etudiantId,
      seanceId: seanceId ?? this.seanceId,
      text: text ?? this.text,
      raison: clearRaison ? null : (raison ?? this.raison),
      statut: statut ?? this.statut,
      dateReclamation: dateReclamation ?? this.dateReclamation,
      reviewedBy: clearReviewedBy ? null : (reviewedBy ?? this.reviewedBy),
      reviewedAt: clearReviewedAt ? null : (reviewedAt ?? this.reviewedAt),
      reviewReason: clearReviewReason
          ? null
          : (reviewReason ?? this.reviewReason),
    );
  }

  factory Reclamation.fromMap(Map<String, dynamic> map) {
    return Reclamation(
      id: map['id'] as String,
      etudiantId: map['etudiantId'] as String,
      seanceId: map['seanceId'] as String,
      text: map['text'] as String,
      raison: map['raison'] as String?,
      statut: map['statut'] as String? ?? 'pending',
      dateReclamation: DateTime.parse(map['dateReclamation'] as String),
      reviewedBy: map['reviewedBy'] as String?,
      reviewedAt: map['reviewedAt'] != null
          ? DateTime.parse(map['reviewedAt'] as String)
          : null,
      reviewReason: map['reviewReason'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'etudiantId': etudiantId,
      'seanceId': seanceId,
      'text': text,
      'raison': raison,
      'statut': statut,
      'dateReclamation': dateReclamation.toIso8601String(),
      'reviewedBy': reviewedBy,
      'reviewedAt': reviewedAt?.toIso8601String(),
      'reviewReason': reviewReason,
    };
  }

  @override
  String toString() {
    return 'Reclamation(id: $id, statut: $statut)';
  }
}
