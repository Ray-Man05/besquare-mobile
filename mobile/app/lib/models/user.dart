/// Utilisateur du système : administrateur, enseignant ou étudiant.
class User {
  final String id;
  final String nom;
  final String prenom;
  final String email;
  final String role; // 'admin', 'prof', 'etudiant'
  final String? groupe; // uniquement pour les étudiants
  final String? matricule;
  final bool biometricConsent;

  const User({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
    required this.role,
    this.groupe,
    this.matricule,
    this.biometricConsent = false,
  });

  String get nomComplet => '$prenom $nom';

  User copyWith({
    String? id,
    String? nom,
    String? prenom,
    String? email,
    String? role,
    String? groupe,
    bool clearGroupe = false,
    String? matricule,
    bool clearMatricule = false,
    bool? biometricConsent,
  }) {
    return User(
      id: id ?? this.id,
      nom: nom ?? this.nom,
      prenom: prenom ?? this.prenom,
      email: email ?? this.email,
      role: role ?? this.role,
      groupe: clearGroupe ? null : (groupe ?? this.groupe),
      matricule: clearMatricule ? null : (matricule ?? this.matricule),
      biometricConsent: biometricConsent ?? this.biometricConsent,
    );
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'] as String,
      nom: map['nom'] as String,
      prenom: map['prenom'] as String,
      email: map['email'] as String,
      role: map['role'] as String,
      groupe: map['groupe'] as String?,
      matricule: map['matricule'] as String?,
      biometricConsent: map['biometricConsent'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nom': nom,
      'prenom': prenom,
      'email': email,
      'role': role,
      'groupe': groupe,
      'matricule': matricule,
      'biometricConsent': biometricConsent,
    };
  }

  @override
  String toString() {
    return 'User(id: $id, $nomComplet, $role)';
  }
}
