/// Classe académique (filière / groupe d'étudiants).
class Classe {
  final String id;
  final String nom;
  final String code;
  final List<String> profIds;
  final List<String> studentIds;
  final DateTime? createdAt;

  const Classe({
    required this.id,
    required this.nom,
    required this.code,
    this.profIds = const [],
    this.studentIds = const [],
    this.createdAt,
  });

  Classe copyWith({
    String? id,
    String? nom,
    String? code,
    List<String>? profIds,
    List<String>? studentIds,
    DateTime? createdAt,
  }) {
    return Classe(
      id: id ?? this.id,
      nom: nom ?? this.nom,
      code: code ?? this.code,
      profIds: profIds ?? List<String>.from(this.profIds),
      studentIds: studentIds ?? List<String>.from(this.studentIds),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory Classe.fromMap(Map<String, dynamic> map) {
    return Classe(
      id: map['id'] as String,
      nom: map['nom'] as String,
      code: map['code'] as String,
      profIds: List<String>.from(map['profIds'] as List? ?? const []),
      studentIds: List<String>.from(map['studentIds'] as List? ?? const []),
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nom': nom,
      'code': code,
      'profIds': profIds,
      'studentIds': studentIds,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  @override
  String toString() => 'Classe(id: $id, $code - $nom)';
}
