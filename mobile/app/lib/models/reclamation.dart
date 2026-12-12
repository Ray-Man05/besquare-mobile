import 'package:cloud_firestore/cloud_firestore.dart';

/// Réclamation d'un étudiant sur une absence ou un retard, document `complaints/{id}`.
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

  factory Reclamation.fromMap(String id, Map<String, dynamic> map) {
    return Reclamation(
      id: id,
      etudiantId: map['etudiantId'] as String,
      seanceId: map['seanceId'] as String,
      text: map['text'] as String,
      raison: map['raison'] as String?,
      statut: map['statut'] as String? ?? 'pending',
      dateReclamation: (map['dateReclamation'] as Timestamp).toDate(),
      reviewedBy: map['reviewedBy'] as String?,
      reviewedAt: (map['reviewedAt'] as Timestamp?)?.toDate(),
      reviewReason: map['reviewReason'] as String?,
    );
  }

  // Firestore stocke les DateTime comme des Timestamp.
  Map<String, dynamic> toMap() {
    return {
      'etudiantId': etudiantId,
      'seanceId': seanceId,
      'text': text,
      'raison': raison,
      'statut': statut,
      'dateReclamation': dateReclamation,
      'reviewedBy': reviewedBy,
      'reviewedAt': reviewedAt,
      'reviewReason': reviewReason,
    };
  }
}
