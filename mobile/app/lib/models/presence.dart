import 'package:cloud_firestore/cloud_firestore.dart';

/// Présence d'un étudiant à une séance, document `attendance/{seanceId}_{etudiantId}`.
/// L'identifiant déterministe fait qu'un nouveau pointage remplace l'ancien.
class Presence {
  final String id;
  final String etudiantId;
  final String seanceId;
  final String statut; // 'present' | 'absent' | 'retard' | 'excuse'
  final String methode; // 'manuel' | 'qr' | 'face' | 'voice'
  final DateTime timestamp;
  final bool checkedByHuman;
  final double? score;
  final String? modelVersion;

  const Presence({
    required this.id,
    required this.etudiantId,
    required this.seanceId,
    required this.statut,
    required this.methode,
    required this.timestamp,
    this.checkedByHuman = false,
    this.score,
    this.modelVersion,
  });

  static String idFor(String seanceId, String etudiantId) =>
      '${seanceId}_$etudiantId';

  String get methodeLibelle {
    switch (methode) {
      case 'face':
        return 'Face';
      case 'voice':
        return 'Voix';
      case 'qr':
        return 'QR';
      case 'manuel':
      default:
        return 'Manuel';
    }
  }

  factory Presence.fromMap(String id, Map<String, dynamic> map) {
    return Presence(
      id: id,
      etudiantId: map['etudiantId'] as String,
      seanceId: map['seanceId'] as String,
      statut: map['statut'] as String,
      methode: map['methode'] as String,
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      checkedByHuman: map['checkedByHuman'] as bool? ?? false,
      score: (map['score'] as num?)?.toDouble(),
      modelVersion: map['modelVersion'] as String?,
    );
  }

  // Firestore stocke les DateTime comme des Timestamp.
  Map<String, dynamic> toMap() {
    return {
      'etudiantId': etudiantId,
      'seanceId': seanceId,
      'statut': statut,
      'methode': methode,
      'timestamp': timestamp,
      'checkedByHuman': checkedByHuman,
      'score': score,
      'modelVersion': modelVersion,
    };
  }
}
