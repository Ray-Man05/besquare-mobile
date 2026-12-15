import 'dart:convert';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_absence/services/ai_client.dart';
import 'package:smart_absence/state/app_state.dart';

// Personne n'est connecté : seul le changement de consentement est en jeu.
class _SignedOut extends Fake implements fb.FirebaseAuth {
  @override
  Stream<fb.User?> authStateChanges() => Stream<fb.User?>.value(null);
}

void main() {
  late FakeFirebaseFirestore firestore;
  late List<http.Request> calls;

  Future<Object?> consent() async =>
      (await firestore.doc('users/stu').get()).data()?['biometricConsent'];

  AppState stateWithService(int status, Map<String, Object?> body) => AppState(
    auth: _SignedOut(),
    firestore: firestore,
    ai: AiClient(
      baseUrl: 'http://ai.test',
      tokenProvider: () async => 'jeton',
      client: MockClient((request) async {
        calls.add(request);
        expect(await consent(), isFalse, reason: 'Firestore is written first');
        return http.Response(jsonEncode(body), status);
      }),
    ),
  );

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    calls = [];
    await firestore.doc('users/stu').set({'biometricConsent': true});
  });

  test('withdrawing consent deletes the face templates', () async {
    final state = stateWithService(200, {
      'studentId': 'stu',
      'deleted': 3,
      'auditId': 'a1',
    });

    await state.toggleBiometricConsent('stu', false);

    expect(calls.single.method, 'DELETE');
    expect(calls.single.url.path, '/face/stu');
  });

  test('a failed deletion surfaces, consent stays withdrawn', () async {
    final state = stateWithService(503, {
      'detail': 'Firebase unreachable',
      'code': 'AUTH_UNAVAILABLE',
    });

    await expectLater(
      state.toggleBiometricConsent('stu', false),
      throwsA(isA<AiException>()),
    );
    expect(await consent(), isFalse);
  });

  test('granting consent does not call the service', () async {
    await firestore.doc('users/stu').update({'biometricConsent': false});
    final state = stateWithService(200, const {});

    await state.toggleBiometricConsent('stu', true);

    expect(await consent(), isTrue);
    expect(calls, isEmpty);
  });
}
