import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absence/models/user.dart';

void main() {
  group('User', () {
    const user = User(
      id: 'u1',
      nom: 'Doe',
      prenom: 'Jane',
      email: 'jane@example.com',
      role: 'etudiant',
      groupe: 'G1',
      classeId: 'cl1',
      matricule: 'M001',
    );

    test('builds the full name in first-name last-name order', () {
      expect(user.nomComplet, 'Jane Doe');
    });

    test('defaults biometric consent to false', () {
      const value = User(
        id: 'u2',
        nom: 'Smith',
        prenom: 'John',
        email: 'john@example.com',
        role: 'prof',
      );
      expect(value.biometricConsent, isFalse);
    });

    test('copyWith changes supplied fields and preserves identity fields', () {
      final updated = user.copyWith(
        nom: 'Roe',
        role: 'prof',
        biometricConsent: true,
      );

      expect(updated.id, user.id);
      expect(updated.email, user.email);
      expect(updated.nom, 'Roe');
      expect(updated.prenom, user.prenom);
      expect(updated.role, 'prof');
      expect(updated.groupe, 'G1');
      expect(updated.classeId, 'cl1');
      expect(updated.matricule, 'M001');
      expect(updated.biometricConsent, isTrue);
    });

    test('copyWith can explicitly clear optional group and matricule', () {
      final updated = user.copyWith(clearGroupe: true, clearMatricule: true);
      expect(updated.groupe, isNull);
      expect(updated.matricule, isNull);
    });

    test('copyWith changes or clears the class reference', () {
      expect(user.copyWith(classeId: 'cl2').classeId, 'cl2');
      expect(user.copyWith(clearClasseId: true).classeId, isNull);
      expect(user.copyWith(clearClasseId: true).groupe, 'G1');
    });

    test(
      'fromMap uses the document id and defaults missing biometric consent',
      () {
        final value = User.fromMap('doc-1', {
          'nom': 'Doe',
          'prenom': 'Jane',
          'email': 'jane@example.com',
          'role': 'etudiant',
        });

        expect(value.id, 'doc-1');
        expect(value.biometricConsent, isFalse);
        expect(value.groupe, isNull);
        expect(value.classeId, isNull);
        expect(value.matricule, isNull);
      },
    );

    test('fromMap reads the class reference next to the group label', () {
      final value = User.fromMap('doc-2', {
        'nom': 'Doe',
        'prenom': 'Jane',
        'email': 'jane@example.com',
        'role': 'etudiant',
        'groupe': 'G1',
        'classeId': 'cl1',
      });

      expect(value.groupe, 'G1');
      expect(value.classeId, 'cl1');
    });

    test('toMap excludes id and includes nullable fields', () {
      final map = user.toMap();

      expect(map, {
        'nom': 'Doe',
        'prenom': 'Jane',
        'email': 'jane@example.com',
        'role': 'etudiant',
        'groupe': 'G1',
        'classeId': 'cl1',
        'matricule': 'M001',
        'biometricConsent': false,
      });
      expect(map.containsKey('id'), isFalse);
    });
  });
}
