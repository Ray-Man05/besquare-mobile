import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absence/state/app_state.dart';

// Personne n'est connecté : seule l'écriture des pointages est en jeu.
class _SignedOut extends Fake implements fb.FirebaseAuth {
  @override
  Stream<fb.User?> authStateChanges() => Stream<fb.User?>.value(null);
}

void main() {
  test('a validated roll call writes presents and absents together', () async {
    final firestore = FakeFirebaseFirestore();
    final state = AppState(auth: _SignedOut(), firestore: firestore);

    await state.applyBatchPresences(
      seanceId: 's1',
      validatedStudentScores: {'e1': 1.0},
      absentStudentIds: ['e2'],
      methode: 'voice',
      modelVersion: 'speech_to_text',
    );

    final attendance = await firestore.collection('attendance').get();
    final byId = {for (final d in attendance.docs) d.id: d.data()};
    expect(byId.keys, unorderedEquals(['s1_e1', 's1_e2']));
    expect(byId['s1_e1']?['statut'], 'present');
    expect(byId['s1_e2']?['statut'], 'absent');
    expect(byId['s1_e2']?['methode'], 'voice');
  });
}
