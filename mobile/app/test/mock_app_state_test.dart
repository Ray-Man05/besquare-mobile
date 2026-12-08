// Data-layer tests for MockAppState and DemoData (no screens imported).

import 'package:flutter_test/flutter_test.dart';

import 'package:smart_absence/mock_data/demo_data.dart';
import 'package:smart_absence/mock_data/mock_app_state.dart';

void main() {
  late MockAppState state;

  setUp(() => state = MockAppState());

  List<String> classIdsOf(String studentId) => [
    for (final c in state.classes)
      if (c.studentIds.contains(studentId)) c.id,
  ];

  test(
    'updateClassRoster moves students and clears groupe of removed ones',
    () {
      // e1 joins L3 Math; e6 is dropped from it.
      state.updateClassRoster('cl2', studentIds: ['e1', 'e7', 'e8']);

      expect(state.userById('e1')!.groupe, 'L3 Mathématiques');
      expect(classIdsOf('e1'), ['cl2']);
      expect(state.userById('e6')!.groupe, isNull);
      expect(classIdsOf('e6'), isEmpty);
    },
  );

  test('updateUser keeps class membership in line with groupe and role', () {
    state.updateUser(
      state.userById('e1')!.copyWith(groupe: 'L3 Mathématiques'),
    );
    expect(classIdsOf('e1'), ['cl2']);

    // Becoming a prof drops groupe and student membership.
    state.updateUser(state.userById('e1')!.copyWith(role: 'prof'));
    expect(state.userById('e1')!.groupe, isNull);
    expect(classIdsOf('e1'), isEmpty);

    // A prof turned student leaves profIds.
    state.updateUser(state.userById('u2')!.copyWith(role: 'etudiant'));
    expect(state.classById('cl2')!.profIds, ['u1']);
  });

  test('deleteUser removes the user records and clears currentUser', () {
    state.login('aniss@example.ma');
    state.deleteUser('e2');

    expect(state.currentUser, isNull);
    expect(state.presences.where((p) => p.etudiantId == 'e2'), isEmpty);
    expect(state.reclamations.where((r) => r.etudiantId == 'e2'), isEmpty);
    expect(state.notifications.where((n) => n.userId == 'e2'), isEmpty);
    // The prof's notification about e2's réclamation r1 goes too.
    expect(state.notifications.where((n) => n.entityId == 'r1'), isEmpty);
  });

  test(
    'createClass refuses duplicate nom or code and syncs initial students',
    () {
      final before = state.classes.length;
      expect(state.createClass(nom: 'Autre', code: 'l3-info').id, 'cl1');
      expect(state.createClass(nom: 'L3 Informatique', code: 'NEW').id, 'cl1');
      expect(state.classes.length, before);

      final created = state.createClass(
        nom: 'M1 IA',
        code: 'm1-ia',
        studentIds: ['e1'],
      );
      expect(created.code, 'M1-IA');
      expect(created.studentIds, ['e1']);
      expect(state.userById('e1')!.groupe, 'M1 IA');
      expect(classIdsOf('e1'), [created.id]);
    },
  );

  test('createSession closes the prof previous open séance', () {
    expect(state.activeSessionForProf('u1')!.id, 's1');

    final created = state.createSession(
      titre: 'Nouveau TD',
      classeId: 'cl1',
      profId: 'u1',
    );

    expect(state.seanceById('s1')!.estFermee, isTrue);
    expect(
      state.seances.where((s) => s.profId == 'u1' && s.estOuverte),
      hasLength(1),
    );
    expect(state.activeSessionForProf('u1')!.id, created.id);
  });

  test('studentsInClass is empty for an unknown class', () {
    expect(state.studentsInClass('nope'), isEmpty);

    final s = state.createSession(titre: 'X', classeId: 'nope', profId: 'u2');
    expect(state.presencesForSession(s.id), isEmpty);
  });

  test('submitReclamation returns the existing pending one', () {
    final notifs = state.notifications.length;
    final again = state.submitReclamation(
      etudiantId: 'e2',
      seanceId: 's2',
      raison: 'Autre',
      text: 'Encore',
    );

    expect(again.id, 'r1');
    expect(state.reclamations.where((r) => r.etudiantId == 'e2'), hasLength(1));
    expect(state.notifications.length, notifs);
  });

  test('accept/reject are no-ops once a réclamation is reviewed', () {
    state.rejectReclamation('r1', 'u1', reviewReason: 'Non');
    final notifs = state.notifications.length;

    state.acceptReclamation('r1', 'u1');
    state.rejectReclamation('r1', 'u1', reviewReason: 'Encore');

    final r1 = state.reclamations.firstWhere((r) => r.id == 'r1');
    expect(r1.statut, 'rejected');
    expect(r1.reviewReason, 'Non');
    expect(state.presenceFor('s2', 'e2')!.statut, 'absent');
    expect(state.notifications.length, notifs);
  });

  test('demo data references are consistent', () {
    final userIds = DemoData.allUsers.map((u) => u.id).toSet();
    final classIds = DemoData.classes.map((c) => c.id).toSet();
    final seances = {for (final s in DemoData.seancesProf) s.id: s};

    for (final c in DemoData.classes) {
      expect(userIds.containsAll([...c.profIds, ...c.studentIds]), isTrue);
    }
    for (final u in DemoData.etudiants) {
      final owning = DemoData.classes.where((c) => c.studentIds.contains(u.id));
      expect(owning.map((c) => c.nom), [u.groupe], reason: u.id);
    }
    for (final s in DemoData.seancesProf) {
      expect(classIds, contains(s.classeId));
      expect(userIds, contains(s.profId));
    }
    for (final p in DemoData.presencesInitiales) {
      final classe = DemoData.classes.firstWhere(
        (c) => c.id == seances[p.seanceId]!.classeId,
      );
      expect(classe.studentIds, contains(p.etudiantId), reason: p.id);
    }
    for (final r in DemoData.reclamations) {
      expect(userIds, contains(r.etudiantId));
      expect(
        r.dateReclamation.isAfter(seances[r.seanceId]!.debut),
        isTrue,
        reason: r.id,
      );
      if (r.statut == 'accepted') {
        final p = DemoData.presencesInitiales.firstWhere(
          (p) => p.seanceId == r.seanceId && p.etudiantId == r.etudiantId,
        );
        expect(p.statut, 'present', reason: r.id);
      }
    }
    for (final n in DemoData.notifications) {
      expect(userIds, contains(n.userId));
    }
  });
}
