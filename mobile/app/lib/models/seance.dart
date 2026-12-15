import 'package:cloud_firestore/cloud_firestore.dart';

/// Séance de présence créée par un enseignant, document `sessions/{id}`.
class Seance {
  final String id;
  final String titre;
  final String classeId;
  final String profId;
  final DateTime debut;
  final DateTime? fin;
  final int dureeMinutes;
  final int maxDureeMinutes;
  final String statut; // 'ouverte' | 'fermee'
  final String? salle;
  final bool ouverteJusquaArret;

  const Seance({
    required this.id,
    required this.titre,
    required this.classeId,
    required this.profId,
    required this.debut,
    this.fin,
    required this.dureeMinutes,
    this.maxDureeMinutes = 180,
    this.statut = 'ouverte',
    this.salle,
    this.ouverteJusquaArret = false,
  });

  bool get estOuverte => statut == 'ouverte';
  bool get estFermee => statut == 'fermee';

  factory Seance.fromMap(String id, Map<String, dynamic> map) {
    return Seance(
      id: id,
      titre: map['titre'] as String,
      classeId: map['classeId'] as String,
      profId: map['profId'] as String,
      debut: (map['debut'] as Timestamp).toDate(),
      fin: (map['fin'] as Timestamp?)?.toDate(),
      dureeMinutes: map['dureeMinutes'] as int? ?? 120,
      maxDureeMinutes: map['maxDureeMinutes'] as int? ?? 180,
      statut: map['statut'] as String? ?? 'ouverte',
      salle: map['salle'] as String?,
      ouverteJusquaArret: map['ouverteJusquaArret'] as bool? ?? false,
    );
  }

  // Firestore stocke les DateTime comme des Timestamp.
  Map<String, dynamic> toMap() {
    return {
      'titre': titre,
      'classeId': classeId,
      'profId': profId,
      'debut': debut,
      'fin': fin,
      'dureeMinutes': dureeMinutes,
      'maxDureeMinutes': maxDureeMinutes,
      'statut': statut,
      'salle': salle,
      'ouverteJusquaArret': ouverteJusquaArret,
    };
  }
}
