/// Enregistrement de présence d'un étudiant pour une séance.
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

  /// Code couleur hexadécimal associé au statut (pour l'interface).
  String get statutColorHex {
    switch (statut) {
      case 'present':
        return '#2E7D32'; // vert
      case 'absent':
        return '#C62828'; // rouge
      case 'retard':
        return '#F57C00'; // orange
      case 'excuse':
        return '#7B1FA2'; // violet
      default:
        return '#616161'; // gris
    }
  }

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

  String get statutLibelle {
    switch (statut) {
      case 'present':
        return 'Présent';
      case 'absent':
        return 'Absent';
      case 'retard':
        return 'Retard';
      case 'excuse':
        return 'Excusé';
      default:
        return statut;
    }
  }

  Presence copyWith({
    String? id,
    String? etudiantId,
    String? seanceId,
    String? statut,
    String? methode,
    DateTime? timestamp,
    bool? checkedByHuman,
    double? score,
    bool clearScore = false,
    String? modelVersion,
    bool clearModelVersion = false,
  }) {
    return Presence(
      id: id ?? this.id,
      etudiantId: etudiantId ?? this.etudiantId,
      seanceId: seanceId ?? this.seanceId,
      statut: statut ?? this.statut,
      methode: methode ?? this.methode,
      timestamp: timestamp ?? this.timestamp,
      checkedByHuman: checkedByHuman ?? this.checkedByHuman,
      score: clearScore ? null : (score ?? this.score),
      modelVersion: clearModelVersion
          ? null
          : (modelVersion ?? this.modelVersion),
    );
  }

  factory Presence.fromMap(Map<String, dynamic> map) {
    return Presence(
      id: map['id'] as String,
      etudiantId: map['etudiantId'] as String,
      seanceId: map['seanceId'] as String,
      statut: map['statut'] as String,
      methode: map['methode'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
      checkedByHuman: map['checkedByHuman'] as bool? ?? false,
      score: (map['score'] as num?)?.toDouble(),
      modelVersion: map['modelVersion'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'etudiantId': etudiantId,
      'seanceId': seanceId,
      'statut': statut,
      'methode': methode,
      'timestamp': timestamp.toIso8601String(),
      'checkedByHuman': checkedByHuman,
      'score': score,
      'modelVersion': modelVersion,
    };
  }

  @override
  String toString() {
    return 'Presence(id: $id, etudiant: $etudiantId, $statut via $methode)';
  }
}
