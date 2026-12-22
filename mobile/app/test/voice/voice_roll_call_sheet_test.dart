import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import 'package:smart_absence/models/seance.dart';
import 'package:smart_absence/models/user.dart';
import 'package:smart_absence/screens/voice_roll_call_sheet.dart';
import 'package:smart_absence/services/ai_service_client.dart';
import 'package:smart_absence/state/app_state.dart';
import 'package:smart_absence/voice/voice_recorder.dart';
import 'package:smart_absence/voice/wav_encoder.dart';

class _MockAppState extends Mock implements AppState {}

class _FakeRecorder implements VoiceRecorder {
  bool permission = true;
  Uint8List? stopResult;
  Completer<void>? startCompleter;
  int startCalls = 0;
  int stopCalls = 0;
  int cancelCalls = 0;
  int disposeCalls = 0;
  void Function(Object error)? lastOnError;
  void Function()? lastOnDone;

  _FakeRecorder({Uint8List? wav}) : stopResult = wav;

  @override
  Future<bool> hasPermission() async => permission;

  @override
  Future<void> start({
    void Function(Object error)? onError,
    void Function()? onDone,
  }) async {
    startCalls++;
    lastOnError = onError;
    lastOnDone = onDone;
    final completer = startCompleter;
    if (completer != null) await completer.future;
  }

  @override
  Future<Uint8List?> stop() async {
    stopCalls++;
    return stopResult;
  }

  @override
  Future<void> cancel() async {
    cancelCalls++;
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;
  }
}

class _MockClient extends http.BaseClient {
  final List<http.BaseRequest> requests = [];
  final Future<http.Response> Function(http.BaseRequest request) handler;

  _MockClient(this.handler);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    final response = await handler(request);
    return http.StreamedResponse(
      http.ByteStream(Stream.value(response.bodyBytes)),
      response.statusCode,
      headers: response.headers,
    );
  }
}

Uint8List _wav() => pcm16ToWav(Uint8List.fromList(List.filled(320, 1)));

Seance _seance() => Seance(
  id: 's1',
  titre: 'Dev Mobile',
  classeId: 'c1',
  profId: 'p1',
  debut: DateTime(2026, 12, 21),
  dureeMinutes: 90,
);

List<User> _students() => const [
  User(
    id: 'e1',
    nom: 'Elouzi',
    prenom: 'Salmane',
    email: 's@example.ma',
    role: 'etudiant',
    biometricConsent: true,
  ),
  User(
    id: 'e2',
    nom: 'Hach',
    prenom: 'Mohamed Aniss',
    email: 'm@example.ma',
    role: 'etudiant',
    biometricConsent: true,
  ),
];

Future<void> _openSheet(
  WidgetTester tester, {
  required _FakeRecorder recorder,
  required _MockClient client,
  List<User>? students,
  AppState? appState,
}) async {
  tester.view.physicalSize = const Size(420, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final seance = _seance();
  final roster = students ?? _students();
  final app = MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => ElevatedButton(
          onPressed: () => showVoiceRollCallSheet(
            context,
            seance: seance,
            students: roster,
            recorder: recorder,
            client: AiServiceClient(
              baseUrl: 'http://127.0.0.1:8000',
              httpClient: client,
            ),
          ),
          child: const Text('open'),
        ),
      ),
    ),
  );
  await tester.pumpWidget(
    appState == null
        ? app
        : Provider<AppState>.value(value: appState, child: app),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> _recordAndStop(WidgetTester tester) async {
  await tester.tap(find.text('Parler'));
  await tester.pump();
  expect(find.text('Arrêter et analyser'), findsOneWidget);
  await tester.tap(find.text('Arrêter et analyser'));
  await tester.pumpAndSettle();
}

Future<http.Response> _okResponse() async => http.Response(
  jsonEncode({
    'transcript': 'Salmane El Ouzi présent',
    'language': 'fr',
    'model': 'faster-whisper-small',
    'durationSeconds': 1.2,
  }),
  200,
);

void main() {
  Provider.debugCheckInvalidValueType = null;

  testWidgets('records a clip, posts it, and shows matched present row', (
    tester,
  ) async {
    final recorder = _FakeRecorder(wav: _wav());
    final client = _MockClient((request) async {
      final multipart = request as http.MultipartRequest;
      expect(
        multipart.fields['rosterNames'],
        jsonEncode(['Salmane Elouzi', 'Mohamed Aniss Hach']),
      );
      expect(multipart.files.single.field, 'audio');
      expect(multipart.files.single.filename, 'voice.wav');
      return _okResponse();
    });

    await _openSheet(tester, recorder: recorder, client: client);
    await _recordAndStop(tester);

    expect(recorder.startCalls, 1);
    expect(recorder.stopCalls, 1);
    expect(client.requests, hasLength(1));
    expect(find.text('Présent (voix)'), findsOneWidget);
    expect(find.textContaining('Salmane El Ouzi présent'), findsOneWidget);
    final button = tester.widget<ElevatedButton>(
      find.ancestor(
        of: find.text('Valider 1 réponse(s) vocale(s)'),
        matching: find.byType(ElevatedButton),
      ),
    );
    expect(button.onPressed, isNotNull);
  });

  testWidgets('shows error and re-enables recording when service fails', (
    tester,
  ) async {
    final recorder = _FakeRecorder(wav: _wav());
    final client = _MockClient((request) async {
      throw http.ClientException('Connection failed', request.url);
    });

    await _openSheet(tester, recorder: recorder, client: client);
    await _recordAndStop(tester);

    expect(find.textContaining('Impossible de joindre'), findsOneWidget);
    expect(find.text('Parler'), findsOneWidget);
  });

  testWidgets('server 503 shows French service message', (tester) async {
    final recorder = _FakeRecorder(wav: _wav());
    final client = _MockClient(
      (request) async => http.Response(
        jsonEncode({
          'detail': 'Modèle vocal indisponible : boom',
          'code': 'VOICE_UNAVAILABLE',
        }),
        503,
      ),
    );

    await _openSheet(tester, recorder: recorder, client: client);
    await _recordAndStop(tester);

    expect(
      find.textContaining('Service vocal indisponible sur le PC'),
      findsOneWidget,
    );
    expect(find.text('Parler'), findsOneWidget);
  });

  testWidgets('failed second clip preserves previous transcript and match', (
    tester,
  ) async {
    final recorder = _FakeRecorder(wav: _wav());
    var calls = 0;
    final client = _MockClient((request) async {
      calls++;
      if (calls == 1) return _okResponse();
      throw http.ClientException('Connection lost', request.url);
    });

    await _openSheet(tester, recorder: recorder, client: client);
    await _recordAndStop(tester);
    expect(find.text('Présent (voix)'), findsOneWidget);

    await _recordAndStop(tester);
    expect(calls, 2);
    expect(find.textContaining('Impossible de joindre'), findsOneWidget);
    expect(find.textContaining('Salmane El Ouzi présent'), findsOneWidget);
    expect(find.text('Présent (voix)'), findsOneWidget);
    final button = tester.widget<ElevatedButton>(
      find.ancestor(
        of: find.text('Valider 1 réponse(s) vocale(s)'),
        matching: find.byType(ElevatedButton),
      ),
    );
    expect(button.onPressed, isNotNull);
  });

  testWidgets('permission denied shows message and does not record', (
    tester,
  ) async {
    final recorder = _FakeRecorder(wav: _wav())..permission = false;
    final client = _MockClient(
      (request) async => http.Response('{}', 200),
    );

    await _openSheet(tester, recorder: recorder, client: client);
    await tester.tap(find.text('Parler'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Autorisez le microphone'), findsOneWidget);
    expect(recorder.startCalls, 0);
    expect(client.requests, isEmpty);
  });

  testWidgets('empty recording shows message and sends nothing', (
    tester,
  ) async {
    final recorder = _FakeRecorder(wav: null);
    final client = _MockClient(
      (request) async => http.Response('{}', 200),
    );

    await _openSheet(tester, recorder: recorder, client: client);
    await _recordAndStop(tester);

    expect(find.textContaining('Enregistrement vide'), findsOneWidget);
    expect(client.requests, isEmpty);
  });

  testWidgets('empty transcript shows message and keeps rows unchanged', (
    tester,
  ) async {
    final recorder = _FakeRecorder(wav: _wav());
    final client = _MockClient(
      (request) async => http.Response(
        jsonEncode({
          'transcript': '',
          'language': 'fr',
          'model': 'faster-whisper-small',
          'durationSeconds': 1.0,
        }),
        200,
      ),
    );

    await _openSheet(tester, recorder: recorder, client: client);
    await _recordAndStop(tester);

    expect(find.textContaining('Aucune parole reconnue'), findsOneWidget);
    final button = tester.widget<ElevatedButton>(
      find.ancestor(
        of: find.text('Valider 0 réponse(s) vocale(s)'),
        matching: find.byType(ElevatedButton),
      ),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('double tap on Parler starts recording only once', (
    tester,
  ) async {
    final recorder = _FakeRecorder(wav: _wav())
      ..startCompleter = Completer<void>();
    final client = _MockClient((request) async => http.Response('{}', 200));

    await _openSheet(tester, recorder: recorder, client: client);
    await tester.tap(find.text('Parler'));
    await tester.tap(find.text('Parler'));
    await tester.pump();
    expect(find.text('Démarrage...'), findsOneWidget);

    recorder.startCompleter!.complete();
    await tester.pumpAndSettle();

    expect(recorder.startCalls, 1);
    expect(find.text('Arrêter et analyser'), findsOneWidget);

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pop();
    await tester.pumpAndSettle();
  });

  testWidgets('Valider is disabled while recording', (tester) async {
    final recorder = _FakeRecorder(wav: _wav());
    final client = _MockClient((request) async => http.Response('{}', 200));

    await _openSheet(tester, recorder: recorder, client: client);
    await tester.tap(find.byType(CheckboxListTile).first);
    await tester.pump();
    expect(
      tester
          .widget<ElevatedButton>(
            find.ancestor(
              of: find.text('Valider 1 réponse(s) vocale(s)'),
              matching: find.byType(ElevatedButton),
            ),
          )
          .onPressed,
      isNotNull,
    );

    await tester.tap(find.text('Parler'));
    await tester.pump();
    expect(find.text('Arrêter et analyser'), findsOneWidget);
    expect(
      tester
          .widget<ElevatedButton>(
            find.ancestor(
              of: find.text('Valider 1 réponse(s) vocale(s)'),
              matching: find.byType(ElevatedButton),
            ),
          )
          .onPressed,
      isNull,
    );

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pop();
    await tester.pumpAndSettle();
  });

  testWidgets('ambiguous name shows warning and no preselection', (
    tester,
  ) async {
    const students = [
      User(
        id: 'a',
        nom: 'Ali',
        prenom: 'Mohamed',
        email: 'a@example.ma',
        role: 'etudiant',
        biometricConsent: true,
      ),
      User(
        id: 'b',
        nom: 'Ali',
        prenom: 'Mohamed',
        email: 'b@example.ma',
        role: 'etudiant',
        biometricConsent: true,
      ),
    ];
    final recorder = _FakeRecorder(wav: _wav());
    final client = _MockClient(
      (request) async => http.Response(
        jsonEncode({
          'transcript': 'Mohamed Ali présent',
          'language': 'fr',
          'model': 'faster-whisper-small',
          'durationSeconds': 1.0,
        }),
        200,
      ),
    );

    await _openSheet(
      tester,
      recorder: recorder,
      client: client,
      students: students,
    );
    await _recordAndStop(tester);

    expect(find.textContaining('Nom ambigu'), findsOneWidget);
    expect(find.text('Présent (voix)'), findsNothing);
  });

  testWidgets('validates with voice method and Whisper model version', (
    tester,
  ) async {
    final appState = _MockAppState();
    when(
      () => appState.applyBatchPresences(
        seanceId: any(named: 'seanceId'),
        validatedStudentScores: any(named: 'validatedStudentScores'),
        methode: any(named: 'methode'),
        modelVersion: any(named: 'modelVersion'),
      ),
    ).thenAnswer((_) async {});
    final recorder = _FakeRecorder(wav: _wav());
    final client = _MockClient((request) async => _okResponse());

    await _openSheet(
      tester,
      recorder: recorder,
      client: client,
      appState: appState,
    );
    await _recordAndStop(tester);
    await tester.tap(find.text('Valider 1 réponse(s) vocale(s)'));
    await tester.pumpAndSettle();

    final captured = verify(
      () => appState.applyBatchPresences(
        seanceId: captureAny(named: 'seanceId'),
        validatedStudentScores: captureAny(named: 'validatedStudentScores'),
        methode: captureAny(named: 'methode'),
        modelVersion: captureAny(named: 'modelVersion'),
      ),
    ).captured;
    expect(captured[0], 's1');
    expect((captured[1] as Map<String, double>).keys, contains('e1'));
    expect(captured[2], 'voice');
    expect(captured[3], 'faster-whisper-small');
  });

  testWidgets('auto-stops after 28 seconds', (tester) async {
    final recorder = _FakeRecorder(wav: _wav());
    final client = _MockClient((request) async => _okResponse());

    await _openSheet(tester, recorder: recorder, client: client);
    await tester.tap(find.text('Parler'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 29));
    await tester.pumpAndSettle();

    expect(recorder.stopCalls, 1);
    expect(client.requests, hasLength(1));
  });

  testWidgets('dispose cancels recording and leaves no pending timer', (
    tester,
  ) async {
    final recorder = _FakeRecorder(wav: _wav());
    final client = _MockClient((request) async => http.Response('{}', 200));

    await _openSheet(tester, recorder: recorder, client: client);
    await tester.tap(find.text('Parler'));
    await tester.pump();

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pop();
    await tester.pumpAndSettle();

    expect(recorder.cancelCalls + recorder.disposeCalls, greaterThan(0));
  });

  testWidgets('dispose during pending start releases recorder safely', (
    tester,
  ) async {
    final recorder = _FakeRecorder(wav: _wav())
      ..startCompleter = Completer<void>();
    final client = _MockClient((request) async => http.Response('{}', 200));

    await _openSheet(tester, recorder: recorder, client: client);
    await tester.tap(find.text('Parler'));
    await tester.pump();
    expect(find.text('Démarrage...'), findsOneWidget);

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pop();
    await tester.pumpAndSettle();
    recorder.startCompleter!.complete();
    await tester.pumpAndSettle();

    expect(recorder.startCalls, 1);
    expect(recorder.disposeCalls, greaterThan(0));
    expect(tester.takeException(), isNull);
  });
}
