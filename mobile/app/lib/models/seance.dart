/// Séance de présence créée par un enseignant.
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

  Seance copyWith({
    String? id,
    String? titre,
    String? classeId,
    String? profId,
    DateTime? debut,
    DateTime? fin,
    bool clearFin = false,
    int? dureeMinutes,
    int? maxDureeMinutes,
    String? statut,
    String? salle,
    bool clearSalle = false,
    bool? ouverteJusquaArret,
  }) {
    return Seance(
      id: id ?? this.id,
      titre: titre ?? this.titre,
      classeId: classeId ?? this.classeId,
      profId: profId ?? this.profId,
      debut: debut ?? this.debut,
      fin: clearFin ? null : (fin ?? this.fin),
      dureeMinutes: dureeMinutes ?? this.dureeMinutes,
      maxDureeMinutes: maxDureeMinutes ?? this.maxDureeMinutes,
      statut: statut ?? this.statut,
      salle: clearSalle ? null : (salle ?? this.salle),
      ouverteJusquaArret: ouverteJusquaArret ?? this.ouverteJusquaArret,
    );
  }

  factory Seance.fromMap(Map<String, dynamic> map) {
    return Seance(
      id: map['id'] as String,
      titre: map['titre'] as String,
      classeId: map['classeId'] as String,
      profId: map['profId'] as String,
      debut: DateTime.parse(map['debut'] as String),
      fin: map['fin'] != null ? DateTime.parse(map['fin'] as String) : null,
      dureeMinutes: map['dureeMinutes'] as int? ?? 180,
      maxDureeMinutes: map['maxDureeMinutes'] as int? ?? 180,
      statut: map['statut'] as String? ?? 'ouverte',
      salle: map['salle'] as String?,
      ouverteJusquaArret: map['ouverteJusquaArret'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'titre': titre,
      'classeId': classeId,
      'profId': profId,
      'debut': debut.toIso8601String(),
      'fin': fin?.toIso8601String(),
      'dureeMinutes': dureeMinutes,
      'maxDureeMinutes': maxDureeMinutes,
      'statut': statut,
      'salle': salle,
      'ouverteJusquaArret': ouverteJusquaArret,
    };
  }

  @override
  String toString() {
    return 'Seance(id: $id, $titre, $statut)';
  }
}
