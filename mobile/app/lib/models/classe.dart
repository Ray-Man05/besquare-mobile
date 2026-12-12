import 'package:cloud_firestore/cloud_firestore.dart';

/// Classe académique (filière / groupe d'étudiants), document `classes/{id}`.
/// [nom] est la clé de jointure avec `User.groupe`.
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

  factory Classe.fromMap(String id, Map<String, dynamic> map) {
    return Classe(
      id: id,
      nom: map['nom'] as String,
      code: map['code'] as String,
      profIds: List<String>.from(map['profIds'] as List? ?? const []),
      studentIds: List<String>.from(map['studentIds'] as List? ?? const []),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  // Firestore stocke les DateTime comme des Timestamp.
  Map<String, dynamic> toMap() {
    return {
      'nom': nom,
      'code': code,
      'profIds': profIds,
      'studentIds': studentIds,
      'createdAt': createdAt,
    };
  }
}
