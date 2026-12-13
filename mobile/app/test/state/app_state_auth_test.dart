import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_absence/state/app_state.dart';

class MockFirebaseAuth extends Mock implements fb.FirebaseAuth {}

class MockFirebaseUser extends Mock implements fb.User {}

void main() {
  late MockFirebaseAuth auth;
  late FakeFirebaseFirestore firestore;
  late AppState appState;

  setUp(() {
    auth = MockFirebaseAuth();
    firestore = FakeFirebaseFirestore();

    when(() => auth.authStateChanges())
        .thenAnswer((_) => Stream<fb.User?>.value(null));

    when(() => auth.signOut()).thenAnswer((_) async {});
  });

  Future<void> waitForReady() async {
    if (appState.ready) return;

    final completer = Completer<void>();

    void listener() {
      if (appState.ready && !completer.isCompleted) {
        completer.complete();
      }
    }

    appState.addListener(listener);

    try {
      if (appState.ready && !completer.isCompleted) {
        completer.complete();
      }

      await completer.future.timeout(const Duration(seconds: 3));
    } finally {
      appState.removeListener(listener);
    }
  }

  Future<void> authenticateAs(String uid) async {
    final firebaseUser = MockFirebaseUser();

    when(() => firebaseUser.uid).thenReturn(uid);
    when(() => auth.authStateChanges())
        .thenAnswer((_) => Stream<fb.User?>.value(firebaseUser));
  }

  Future<void> seedAccessFixtures() async {
    final profiles = [
      {
        'id': 'student-001',
        'nom': 'Dupont',
        'prenom': 'Jean',
        'email': 'jean@example.com',
        'role': 'etudiant',
        'groupe': 'A',
      },
      {
        'id': 'student-002',
        'nom': 'Martin',
        'prenom': 'Marie',
        'email': 'marie@example.com',
        'role': 'etudiant',
        'groupe': 'B',
      },
      {
        'id': 'prof-001',
        'nom': 'Bernard',
        'prenom': 'Paul',
        'email': 'paul@example.com',
        'role': 'prof',
        'groupe': null,
      },
    ];

    for (final user in profiles) {
      final id = user['id']!;
      await firestore.collection('users').doc(id).set({
        'nom': user['nom'],
        'prenom': user['prenom'],
        'email': user['email'],
        'role': user['role'],
        'groupe': user['groupe'],
        'matricule': null,
        'biometricConsent': false,
      });
    }

    for (final studentId in ['student-001', 'student-002']) {
      await firestore.collection('attendance').doc('session_$studentId').set({
        'etudiantId': studentId,
        'seanceId': 'session-001',
        'statut': 'present',
        'methode': 'manuel',
        'timestamp': DateTime.utc(2026, 12, 1),
        'checkedByHuman': true,
      });

      await firestore.collection('complaints').doc('complaint_$studentId').set({
        'etudiantId': studentId,
        'seanceId': 'session-001',
        'text': 'Test complaint',
        'statut': 'pending',
        'dateReclamation': DateTime.utc(2026, 12, 2),
      });
    }

    for (final userId in ['student-001', 'student-002', 'prof-001']) {
      await firestore
          .collection('notifications')
          .doc('notification_$userId')
          .set({
            'userId': userId,
            'type': 'info',
            'title': 'Test notification',
            'body': 'Test body',
            'read': false,
            'createdAt': DateTime.utc(2026, 12, 3),
          });
    }
  }

  tearDown(() {
    appState.dispose();
  });

  group('AppState authentication', () {
    test('restores successfully when no Firebase session exists', () async {
      appState = AppState(auth: auth, firestore: firestore);

      await waitForReady();

      expect(appState.ready, isTrue);
      expect(appState.currentUser, isNull);
      expect(appState.users, isEmpty);

      verify(() => auth.authStateChanges()).called(1);
      verifyNever(() => auth.signOut());
    });

    test('returns a readable message for invalid credentials', () async {
      appState = AppState(auth: auth, firestore: firestore);

      await waitForReady();

      when(
        () => auth.signInWithEmailAndPassword(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenThrow(fb.FirebaseAuthException(code: 'invalid-credential'));

      final result = await appState.signIn(
        '  student@example.com  ',
        'wrong-password',
      );

      expect(result, 'Email ou mot de passe incorrect.');
      expect(appState.currentUser, isNull);

      verify(
        () => auth.signInWithEmailAndPassword(
          email: 'student@example.com',
          password: 'wrong-password',
        ),
      ).called(1);

      verify(() => auth.signOut()).called(1);
    });

    test('restores an authenticated student profile from Firestore', () async {
      const uid = 'student-001';

      final firebaseUser = MockFirebaseUser();

      when(() => firebaseUser.uid).thenReturn(uid);

      when(() => auth.authStateChanges())
          .thenAnswer((_) => Stream<fb.User?>.value(firebaseUser));

      await firestore.collection('users').doc(uid).set({
        'nom': 'Dupont',
        'prenom': 'Jean',
        'email': 'jean.dupont@example.com',
        'role': 'etudiant',
        'groupe': 'Groupe A',
        'matricule': 'ST001',
        'biometricConsent': false,
      });

      appState = AppState(auth: auth, firestore: firestore);

      await waitForReady();

      expect(appState.ready, isTrue);
      expect(appState.currentUser, isNotNull);
      expect(appState.currentUser!.id, uid);
      expect(appState.currentUser!.nom, 'Dupont');
      expect(appState.currentUser!.prenom, 'Jean');
      expect(appState.currentUser!.email, 'jean.dupont@example.com');
      expect(appState.currentUser!.role, 'etudiant');
      expect(appState.currentUser!.groupe, 'Groupe A');
      expect(appState.currentUser!.matricule, 'ST001');
      expect(appState.currentUser!.biometricConsent, isFalse);

      verify(() => auth.authStateChanges()).called(1);
      verifyNever(() => auth.signOut());
    });

    test('student only receives their own attendance, complaints and notifications', () async {
      await seedAccessFixtures();
      await authenticateAs('student-001');

      appState = AppState(auth: auth, firestore: firestore);
      await waitForReady();

      expect(appState.presences.map((p) => p.etudiantId).toSet(), {
        'student-001',
      });
      expect(appState.reclamations.map((r) => r.etudiantId).toSet(), {
        'student-001',
      });
      expect(appState.notifications.map((n) => n.userId).toSet(), {
        'student-001',
      });

      expect(appState.presences, hasLength(1));
      expect(appState.reclamations, hasLength(1));
      expect(appState.notifications, hasLength(1));
    });

    test(
      'staff receives global attendance and complaints but own notifications',
      () async {
        await seedAccessFixtures();
        await authenticateAs('prof-001');

        appState = AppState(auth: auth, firestore: firestore);
        await waitForReady();

        expect(appState.presences.map((p) => p.etudiantId).toSet(), {
          'student-001',
          'student-002',
        });
        expect(appState.reclamations.map((r) => r.etudiantId).toSet(), {
          'student-001',
          'student-002',
        });
        expect(appState.notifications.map((n) => n.userId).toSet(), {
          'prof-001',
        });

        expect(appState.presences, hasLength(2));
        expect(appState.reclamations, hasLength(2));
        expect(appState.notifications, hasLength(1));
      },
    );
  });
}
