import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absence/state/app_state.dart';

// Connexion simulée : authStateChanges livre l'utilisateur, signOut est enregistré.
class _FakeAuth extends Fake implements fb.FirebaseAuth {
  _FakeAuth(this.uid);

  final String? uid;
  int signOutCalls = 0;

  @override
  Stream<fb.User?> authStateChanges() =>
      Stream<fb.User?>.value(uid == null ? null : _FakeAuthUser(uid!));

  @override
  Future<void> signOut() async => signOutCalls++;
}

class _FakeAuthUser extends Fake implements fb.User {
  _FakeAuthUser(this.uid);

  @override
  final String uid;
}

const cl1 = 'cl1';
const cl2 = 'cl2';
const cl3 = 'cl3';
const nomCl1 = 'L3 Informatique';
const nomCl2 = 'L3 Mathématiques';

Map<String, Object?> profile(
  String role, {
  String? classeId,
  String? groupe,
  bool biometricConsent = false,
}) => {
  'nom': 'Nom',
  'prenom': 'Prénom',
  'email': '$role@example.ma',
  'role': role,
  'groupe': groupe,
  'classeId': classeId,
  'matricule': null,
  'biometricConsent': biometricConsent,
};

Map<String, Object?> student(String classeId, String groupe) =>
    profile('etudiant', classeId: classeId, groupe: groupe);

Map<String, Object?> classe(
  String nom,
  String code,
  List<String> profIds,
  List<String> studentIds,
) => {
  'nom': nom,
  'code': code,
  'profIds': profIds,
  'studentIds': studentIds,
  'createdAt': DateTime.utc(2026, 9, 1),
};

void main() {
  late FakeFirebaseFirestore firestore;
  late AppState state;
  late _FakeAuth auth;

  // Jeu de données : mêmes profils que les tests des règles Firestore.
  Future<void> seed() async {
    final users = <String, Map<String, Object?>>{
      'admin': profile('admin'),
      'prof-cl1': profile('prof'),
      'prof-cl2': profile('prof'),
      'prof-both': profile('prof'),
      'prof-none': profile('prof'),
      'stu-cl1-a': student(cl1, nomCl1),
      'stu-cl1-b': student(cl1, nomCl1),
      'stu-cl2-a': student(cl2, nomCl2),
      'stu-none': profile('etudiant'),
    };
    for (final entry in users.entries) {
      await firestore.collection('users').doc(entry.key).set(entry.value);
    }
    final classes = {
      cl1: classe(
        nomCl1,
        'L3-INFO',
        ['prof-cl1', 'prof-both'],
        ['stu-cl1-a', 'stu-cl1-b'],
      ),
      cl2: classe(nomCl2, 'L3-MATH', ['prof-cl2', 'prof-both'], ['stu-cl2-a']),
      cl3: classe('L3 Physique', 'L3-PHYS', ['prof-none'], []),
    };
    for (final entry in classes.entries) {
      await firestore.collection('classes').doc(entry.key).set(entry.value);
    }
  }

  // Laisse les flux Firestore livrer leurs événements.
  Future<void> settle() => pumpEventQueue(times: 60);

  Future<void> signInAs(String uid) async {
    auth = _FakeAuth(uid);
    state = AppState(auth: auth, firestore: firestore);
    for (var i = 0; i < 100 && !state.ready; i++) {
      await pumpEventQueue(times: 5);
    }
    expect(state.ready, isTrue);
    await settle();
  }

  Set<String> visibleIds() => state.users.map((u) => u.id).toSet();

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seed();
  });

  tearDown(() {
    state.dispose();
  });

  group('student profile access', () {
    test('only the own profile is loaded', () async {
      await signInAs('stu-cl1-a');

      expect(state.currentUser!.id, 'stu-cl1-a');
      expect(state.currentUser!.classeId, cl1);
      expect(visibleIds(), {'stu-cl1-a'});
      expect(state.userById('stu-cl1-b'), isNull);
      expect(state.userById('prof-cl1'), isNull);
      expect(state.etudiants.map((u) => u.id), ['stu-cl1-a']);
    });

    test('other profiles created later stay out of the cache', () async {
      await signInAs('stu-cl1-a');

      await firestore
          .collection('users')
          .doc('stu-cl1-c')
          .set(student(cl1, nomCl1));
      await settle();

      expect(visibleIds(), {'stu-cl1-a'});
    });

    test('a class change updates the own profile only', () async {
      await signInAs('stu-cl1-a');

      await firestore.collection('users').doc('stu-cl1-a').update({
        'classeId': cl2,
        'groupe': nomCl2,
      });
      await settle();

      expect(state.currentUser!.classeId, cl2);
      expect(state.currentUser!.groupe, nomCl2);
      expect(visibleIds(), {'stu-cl1-a'});
    });

    test('a student without class loads normally', () async {
      await signInAs('stu-none');

      expect(state.currentUser!.classeId, isNull);
      expect(visibleIds(), {'stu-none'});
    });
  });

  group('teacher profile access', () {
    test('receives the own profile and the students of the class', () async {
      await signInAs('prof-cl1');

      expect(visibleIds(), {'prof-cl1', 'stu-cl1-a', 'stu-cl1-b'});
      expect(state.currentUser!.id, 'prof-cl1');
      expect(state.studentsInClass(cl1).map((u) => u.id).toSet(), {
        'stu-cl1-a',
        'stu-cl1-b',
      });
      expect(state.studentsInClass(cl2), isEmpty);
      expect(state.userById('stu-cl2-a'), isNull);
      expect(state.userById('prof-cl2'), isNull);
      expect(state.userById('admin'), isNull);
      expect(state.userById('stu-none'), isNull);
    });

    test('receives the students of every assigned class', () async {
      await signInAs('prof-both');

      expect(visibleIds(), {
        'prof-both',
        'stu-cl1-a',
        'stu-cl1-b',
        'stu-cl2-a',
      });
    });

    test('a teacher without student classes only sees themselves', () async {
      await signInAs('prof-none');

      // cl3 est affectée mais vide ; aucune autre classe.
      expect(visibleIds(), {'prof-none'});
    });

    test('is ready only once the class listeners have delivered', () async {
      await signInAs('prof-both');

      // Dès que ready est vrai, les étudiants sont déjà là (pas d'écran vide).
      expect(state.etudiants, hasLength(3));
    });

    test('a new student in an assigned class appears', () async {
      await signInAs('prof-cl1');

      await firestore
          .collection('users')
          .doc('stu-cl1-c')
          .set(student(cl1, nomCl1));
      await firestore
          .collection('users')
          .doc('stu-cl2-b')
          .set(student(cl2, nomCl2));
      await settle();

      expect(visibleIds(), {'prof-cl1', 'stu-cl1-a', 'stu-cl1-b', 'stu-cl1-c'});
    });

    test('keeps the own profile up to date', () async {
      await signInAs('prof-cl1');

      await firestore.collection('users').doc('prof-cl1').update({
        'biometricConsent': true,
      });
      await settle();

      expect(state.currentUser!.biometricConsent, isTrue);
      expect(state.userById('prof-cl1')!.biometricConsent, isTrue);
    });
  });

  group('class transfers', () {
    Future<void> transfer(String id, String? classeId, String? groupe) async {
      await firestore.collection('users').doc(id).update({
        'classeId': classeId,
        'groupe': groupe,
      });
      await settle();
    }

    test(
      'the former teacher loses the student, the new one gains it',
      () async {
        await signInAs('prof-cl1');
        expect(visibleIds(), contains('stu-cl1-a'));

        await transfer('stu-cl1-a', cl2, nomCl2);

        expect(visibleIds(), {'prof-cl1', 'stu-cl1-b'});
        expect(state.studentsInClass(cl1).map((u) => u.id), ['stu-cl1-b']);

        state.dispose();
        await signInAs('prof-cl2');
        expect(visibleIds(), {'prof-cl2', 'stu-cl1-a', 'stu-cl2-a'});
      },
    );

    test('a teacher on both classes keeps the student exactly once', () async {
      await signInAs('prof-both');

      await transfer('stu-cl1-a', cl2, nomCl2);

      expect(state.users.where((u) => u.id == 'stu-cl1-a'), hasLength(1));
      expect(state.userById('stu-cl1-a')!.classeId, cl2);
      expect(state.studentsInClass(cl1).map((u) => u.id), ['stu-cl1-b']);
      expect(state.studentsInClass(cl2).map((u) => u.id).toSet(), {
        'stu-cl1-a',
        'stu-cl2-a',
      });
    });

    test('a student removed from the class leaves the teacher cache', () async {
      await signInAs('prof-cl1');

      await transfer('stu-cl1-a', null, null);

      expect(visibleIds(), {'prof-cl1', 'stu-cl1-b'});
    });

    test('a transfer never flips the app back to loading', () async {
      await signInAs('prof-both');
      final readiness = <bool>[];
      state.addListener(() => readiness.add(state.ready));

      await transfer('stu-cl1-a', cl2, nomCl2);

      expect(readiness, isNotEmpty);
      expect(readiness, everyElement(isTrue));
    });
  });

  group('teacher assignment changes (listener replacement)', () {
    test(
      'a removed class closes its listener and purges its students',
      () async {
        await signInAs('prof-both');
        expect(visibleIds(), contains('stu-cl2-a'));

        await firestore.collection('classes').doc(cl2).update({
          'profIds': ['prof-cl2'],
        });
        await settle();

        expect(visibleIds(), {'prof-both', 'stu-cl1-a', 'stu-cl1-b'});

        // L'ancienne écoute est bien fermée : un nouvel étudiant de cl2 n'arrive pas.
        await firestore
            .collection('users')
            .doc('stu-cl2-b')
            .set(student(cl2, nomCl2));
        await settle();
        expect(visibleIds(), isNot(contains('stu-cl2-b')));
      },
    );

    test('an added class opens a listener without a loading flash', () async {
      await signInAs('prof-cl1');
      final readiness = <bool>[];
      state.addListener(() => readiness.add(state.ready));

      await firestore.collection('classes').doc(cl2).update({
        'profIds': ['prof-cl2', 'prof-both', 'prof-cl1'],
      });
      await settle();

      expect(visibleIds(), {'prof-cl1', 'stu-cl1-a', 'stu-cl1-b', 'stu-cl2-a'});
      expect(readiness, everyElement(isTrue));

      // La nouvelle écoute suit la classe.
      await firestore
          .collection('users')
          .doc('stu-cl2-b')
          .set(student(cl2, nomCl2));
      await settle();
      expect(visibleIds(), contains('stu-cl2-b'));
    });

    test('losing then regaining a class never duplicates students', () async {
      await signInAs('prof-both');

      await firestore.collection('classes').doc(cl1).update({
        'profIds': ['prof-cl1'],
      });
      await settle();
      expect(visibleIds(), {'prof-both', 'stu-cl2-a'});

      await firestore.collection('classes').doc(cl1).update({
        'profIds': ['prof-cl1', 'prof-both'],
      });
      await settle();

      expect(state.users, hasLength(4));
      expect(visibleIds(), {
        'prof-both',
        'stu-cl1-a',
        'stu-cl1-b',
        'stu-cl2-a',
      });
    });

    test('unrelated class edits keep the existing listeners', () async {
      await signInAs('prof-cl1');

      await firestore.collection('classes').doc(cl3).update({'code': 'L3-P'});
      await firestore.collection('classes').doc(cl1).update({
        'studentIds': ['stu-cl1-a'],
      });
      await settle();

      expect(visibleIds(), {'prof-cl1', 'stu-cl1-a', 'stu-cl1-b'});
    });
  });

  group('session lifecycle', () {
    test('deleting the own profile ends the session', () async {
      await signInAs('prof-cl1');

      await firestore.collection('users').doc('prof-cl1').delete();
      await settle();

      expect(auth.signOutCalls, greaterThanOrEqualTo(1));
      expect(state.currentUser, isNull);
      expect(state.users, isEmpty);
    });

    test('a role change reopens the listeners for the new role', () async {
      await signInAs('prof-cl1');
      expect(visibleIds(), contains('stu-cl1-a'));

      await firestore.collection('users').doc('prof-cl1').update({
        'role': 'etudiant',
      });
      await settle();

      expect(state.currentUser!.role, 'etudiant');
      expect(visibleIds(), {'prof-cl1'});
      expect(state.ready, isTrue);
      expect(auth.signOutCalls, 0);
    });

    test('signing out clears every cache', () async {
      await signInAs('prof-both');
      expect(state.users, isNotEmpty);

      await state.signOut();

      expect(state.currentUser, isNull);
      expect(state.users, isEmpty);
      expect(state.classes, isEmpty);
    });
  });

  group('administrator profile access', () {
    test('receives every profile and follows changes', () async {
      await signInAs('admin');

      expect(state.users, hasLength(9));
      expect(state.currentUser!.role, 'admin');

      await firestore
          .collection('users')
          .doc('stu-cl3-a')
          .set(student(cl3, 'L3 Physique'));
      await settle();

      expect(state.users, hasLength(10));
    });
  });

  group('administration writes keep classeId and groupe together', () {
    Future<Map<String, dynamic>?> userDoc(String id) async =>
        (await firestore.collection('users').doc(id).get()).data();

    Future<List<dynamic>> classStudents(String id) async =>
        ((await firestore.collection('classes').doc(id).get())
                .data()!['studentIds']
            as List);

    test('updateUser derives classeId from the chosen group name', () async {
      await signInAs('admin');
      final me = state.userById('stu-cl1-a')!;

      await state.updateUser(me.copyWith(groupe: nomCl2));

      final doc = await userDoc('stu-cl1-a');
      expect(doc!['classeId'], cl2);
      expect(doc['groupe'], nomCl2);
      expect(await classStudents(cl1), isNot(contains('stu-cl1-a')));
      expect(await classStudents(cl2), contains('stu-cl1-a'));
    });

    test('updateUser clears the class of a non-student', () async {
      await signInAs('admin');
      final me = state.userById('stu-cl1-a')!;

      await state.updateUser(me.copyWith(role: 'prof'));

      final doc = await userDoc('stu-cl1-a');
      expect(doc!['role'], 'prof');
      expect(doc['classeId'], isNull);
      expect(doc['groupe'], isNull);
      expect(await classStudents(cl1), isNot(contains('stu-cl1-a')));
    });

    test('updateUser refuses a group that names no class', () async {
      await signInAs('admin');
      final me = state.userById('stu-cl1-a')!;

      await expectLater(
        state.updateUser(me.copyWith(groupe: 'Groupe fantôme')),
        throwsA(isA<ArgumentError>()),
      );

      final doc = await userDoc('stu-cl1-a');
      expect(doc!['classeId'], cl1);
      expect(doc['groupe'], nomCl1);
    });

    test('addUser checks the class before creating any account', () async {
      await signInAs('admin');

      await expectLater(
        state.addUser(
          nom: 'Nouveau',
          prenom: 'Élève',
          email: 'nouveau@example.ma',
          password: 'secret1',
          role: 'etudiant',
          groupe: 'Groupe fantôme',
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('updateClassRoster moves students and rewrites classeId', () async {
      await signInAs('admin');

      await state.updateClassRoster(
        cl2,
        studentIds: ['stu-cl2-a', 'stu-cl1-a'],
      );

      final moved = await userDoc('stu-cl1-a');
      expect(moved!['classeId'], cl2);
      expect(moved['groupe'], nomCl2);
      final untouched = await userDoc('stu-cl1-b');
      expect(untouched!['classeId'], cl1);
      expect(await classStudents(cl1), ['stu-cl1-b']);
      expect((await classStudents(cl2)).toSet(), {'stu-cl2-a', 'stu-cl1-a'});
    });

    test('updateClassRoster releases removed students', () async {
      await signInAs('admin');

      await state.updateClassRoster(cl1, studentIds: ['stu-cl1-a']);

      final released = await userDoc('stu-cl1-b');
      expect(released!['classeId'], isNull);
      expect(released['groupe'], isNull);
      expect(await classStudents(cl1), ['stu-cl1-a']);
    });

    test('profiles from before the migration still join their class', () async {
      // Ancien format : groupe seul, sans classeId.
      await firestore
          .collection('users')
          .doc('stu-legacy')
          .set({...profile('etudiant', groupe: nomCl1)}..remove('classeId'));
      await signInAs('admin');

      expect(
        state.studentsInClass(cl1).map((u) => u.id),
        contains('stu-legacy'),
      );

      await state.updateClassRoster(cl2, studentIds: ['stu-legacy']);

      final doc = await userDoc('stu-legacy');
      expect(doc!['classeId'], cl2);
      expect(doc['groupe'], nomCl2);
    });
  });

  group('attendance flow', () {
    test('open, mark, close, complain, accept', () async {
      await signInAs('prof-cl1');
      final seance = await state.createSession(
        titre: 'TD',
        classeId: cl1,
        profId: 'prof-cl1',
      );
      await settle();
      // Tous absents à l'ouverture, mais une séance ouverte ne compte pas encore.
      expect(state.presencesForSession(seance.id), hasLength(2));
      expect(state.absencesCountForStudent('stu-cl1-b'), 0);

      await state.setPresence(
        seanceId: seance.id,
        etudiantId: 'stu-cl1-a',
        statut: 'present',
      );
      await settle();
      await state.closeSession(seance.id);
      await settle();

      expect(state.seanceById(seance.id)!.estFermee, isTrue);
      expect(state.tauxPresenceForStudent('stu-cl1-a'), 1);
      expect(state.absencesCountForStudent('stu-cl1-b'), 1);
      final alerts = await firestore.collection('notifications').get();
      expect(alerts.docs.map((d) => d.data()['userId']), ['stu-cl1-b']);
      state.dispose();

      await signInAs('stu-cl1-b');
      await state.submitReclamation(
        etudiantId: 'stu-cl1-b',
        seanceId: seance.id,
        raison: 'Oubli du professeur',
        text: 'J\'étais présent.',
      );
      await settle();
      final claim = state.reclamationsForStudent('stu-cl1-b').single;
      state.dispose();

      await signInAs('prof-cl1');
      await state.acceptReclamation(claim.id, 'prof-cl1');
      await settle();

      expect(state.pendingReclamationsCount, 0);
      expect(state.presenceFor(seance.id, 'stu-cl1-b')!.statut, 'present');
    });

    test('a closed session keeps the students it was held with', () async {
      await signInAs('prof-cl1');
      final seance = await state.createSession(
        titre: 'TD',
        classeId: cl1,
        profId: 'prof-cl1',
      );
      await settle();
      await state.closeSession(seance.id);
      await firestore
          .collection('users')
          .doc('stu-new')
          .set(student(cl1, nomCl1));
      await settle();

      final closed = state.seanceById(seance.id)!;
      expect(state.studentsInClass(cl1).map((u) => u.id), contains('stu-new'));
      expect(state.studentsInSession(closed).map((u) => u.id).toSet(), {
        'stu-cl1-a',
        'stu-cl1-b',
      });
    });

    test('a malformed complaint does not hide the others', () async {
      final complaints = firestore.collection('complaints');
      await complaints.doc('bad').set({
        'etudiantId': 'stu-cl1-a',
        'seanceId': 's1',
        'statut': 'pending',
      });
      await complaints.doc('good').set({
        'etudiantId': 'stu-cl1-b',
        'seanceId': 's1',
        'statut': 'pending',
        'text': 'Présent',
        'dateReclamation': DateTime.utc(2026, 12, 2),
      });

      await signInAs('prof-cl1');

      expect(state.reclamations.map((r) => r.id), ['good']);
    });
  });

  test('the AI server address accepts the form shown on screen', () async {
    await signInAs('prof-cl1');

    state.setAiServerHost(' http://192.168.1.42:8000/ ');

    expect(state.aiServerHost, '192.168.1.42');
  });
}
