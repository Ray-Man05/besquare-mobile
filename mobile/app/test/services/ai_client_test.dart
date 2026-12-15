import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_absence/services/ai_client.dart';

http.Response reply(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

Matcher throwsCode(String code) =>
    throwsA(isA<AiException>().having((e) => e.code, 'code', code));

void main() {
  late Directory dir;
  late List<String> photos;
  late List<http.Request> sent;

  AiClient client(Object body, {int status = 200, String apiKey = 'demo'}) =>
      AiClient(
        baseUrl: 'http://ai.test/',
        apiKey: apiKey,
        tokenProvider: () async => 'jeton',
        client: MockClient((request) async {
          sent.add(request);
          return reply(body, status);
        }),
      );

  setUp(() {
    sent = [];
    dir = Directory.systemTemp.createTempSync('ai_client_test');
    photos = [
      for (final name in ['a.jpg', 'b.jpg'])
        (File('${dir.path}/$name')..writeAsStringSync('photo $name')).path,
    ];
  });

  tearDown(() => dir.deleteSync(recursive: true));

  test('every call sends the Firebase token and the API key', () async {
    final ai = client({'studentId': 's1', 'enrolled': true});

    expect(await ai.status('s1'), isTrue);

    final request = sent.single;
    expect(request.method, 'GET');
    expect(request.url, Uri.parse('http://ai.test/face/s1'));
    expect(request.headers['authorization'], 'Bearer jeton');
    expect(request.headers['x-api-key'], 'demo');
  });

  test('no token and no key means no header', () async {
    final ai = AiClient(
      baseUrl: 'http://ai.test',
      tokenProvider: () async => null,
      client: MockClient((request) async {
        sent.add(request);
        return reply({'studentId': 's 1', 'deleted': 0, 'auditId': 'a1'});
      }),
    );

    await ai.deleteTemplates('s 1');

    final request = sent.single;
    expect(request.method, 'DELETE');
    expect(request.url.path, '/face/s%201');
    expect(request.headers.containsKey('authorization'), isFalse);
    expect(request.headers.containsKey('x-api-key'), isFalse);
  });

  test('enroll posts the fields and one images part per photo', () async {
    final ai = client({
      'studentId': 's1',
      'accepted': 1,
      'rejected': 1,
      'templateCount': 1,
      'modelVersion': 'sface',
      'consentVersion': 'v1',
      'items': [
        {'index': 0, 'ok': true, 'reasons': <String>[]},
        {
          'index': 1,
          'ok': false,
          'reasons': ['too_blurry'],
        },
      ],
    });

    final result = await ai.enroll('s1', photos, consentVersion: 'v1');

    final request = sent.single;
    expect(request.url, Uri.parse('http://ai.test/face/enroll'));
    expect(request.headers['content-type'], startsWith('multipart/form-data'));
    expect(request.body, contains('name="studentId"\r\n\r\ns1\r\n'));
    expect(request.body, contains('name="consentVersion"\r\n\r\nv1\r\n'));
    expect(request.body, contains('name="images"; filename="a.jpg"'));
    expect(request.body, contains('name="images"; filename="b.jpg"'));
    expect(request.body, contains('photo b.jpg'));
    expect(result.accepted, 1);
    expect(result.reasons, [
      <String>[],
      ['too_blurry'],
    ]);
  });

  test('scan posts the class roster and parses the proposals', () async {
    final ai = client({
      'requestId': 'r1',
      'modelVersion': 'yunet-sface-v1',
      'framesReceived': 2,
      'framesProcessed': 2,
      'framesRejected': <Object>[],
      'detections': [{}, {}, {}],
      'proposals': [
        {
          'studentId': 's1',
          'bestDistance': 0.38,
          'bestScore': 0.62,
          'hits': 2,
          'framesProcessed': 2,
          'margin': 0.2,
          'accepted': true,
        },
        {
          'studentId': 's2',
          'bestDistance': 0.7,
          'bestScore': 0.3,
          'hits': 1,
          'framesProcessed': 2,
          'margin': 0.01,
          'accepted': false,
        },
      ],
    });

    final result = await ai.scan(
      sessionId: 'se1',
      classId: 'cl1',
      studentIds: ['s1', 's2'],
      framePaths: photos,
    );

    final body = sent.single.body;
    expect(sent.single.url, Uri.parse('http://ai.test/face/scan'));
    expect(body, contains('name="sessionId"\r\n\r\nse1\r\n'));
    expect(body, contains('name="classId"\r\n\r\ncl1\r\n'));
    expect(body, contains('name="studentIds"\r\n\r\n["s1","s2"]\r\n'));
    expect('name="frames"; filename='.allMatches(body), hasLength(2));
    expect(result.modelVersion, 'yunet-sface-v1');
    expect(result.faces, 3);
    expect(result.framesProcessed, 2);
    expect([for (final p in result.proposals) p.studentId], ['s1', 's2']);
    expect(result.proposals.first.bestScore, 0.62);
    expect([for (final p in result.proposals) p.accepted], [true, false]);
  });

  test('the error envelope becomes an AiException in French', () async {
    final ai = client(status: 422, {
      'detail': 'Need at least 2 usable images',
      'code': 'INSUFFICIENT_USABLE_IMAGES',
      'requestId': 'r1',
      'items': [
        {
          'index': 0,
          'ok': false,
          'reasons': ['no_face'],
        },
        {
          'index': 1,
          'ok': false,
          'reasons': ['too_dark', 'too_small'],
        },
      ],
    });

    await expectLater(
      ai.enroll('s1', photos, consentVersion: 'v1'),
      throwsA(
        isA<AiException>()
            .having((e) => e.code, 'code', 'INSUFFICIENT_USABLE_IMAGES')
            .having((e) => e.message, 'message', startsWith('Moins de deux'))
            .having((e) => e.reasons, 'reasons', [
              ['no_face'],
              ['too_dark', 'too_small'],
            ]),
      ),
    );
  });

  test('contract codes have French messages', () {
    expect(
      const AiException('UNAUTHORIZED').message,
      'Accès au service IA refusé : reconnectez-vous.',
    );
    expect(
      const AiException('FORBIDDEN').message,
      'Action non autorisée pour votre compte.',
    );
    expect(
      const AiException('CONSENT_REQUIRED').message,
      'Activez d\'abord le consentement biométrique.',
    );
    expect(
      const AiException('NEW_CODE').message,
      'Erreur du service IA (NEW_CODE).',
    );
  });

  test('a FORBIDDEN reply is raised with its code', () async {
    final ai = client(status: 403, {
      'detail': 'Not yours',
      'code': 'FORBIDDEN',
    });

    await expectLater(ai.status('s2'), throwsCode('FORBIDDEN'));
  });

  test('an error without envelope keeps the HTTP status', () async {
    final ai = AiClient(
      baseUrl: 'http://ai.test',
      tokenProvider: () async => 'jeton',
      client: MockClient((_) async => http.Response('Bad gateway', 502)),
    );

    await expectLater(ai.status('s1'), throwsCode('HTTP_502'));
  });

  test('an unreachable service raises UNREACHABLE', () async {
    final ai = AiClient(
      baseUrl: 'http://ai.test',
      tokenProvider: () async => 'jeton',
      client: MockClient((_) => throw http.ClientException('refused')),
    );

    await expectLater(ai.status('s1'), throwsCode('UNREACHABLE'));
  });

  test('without a base URL the client is not configured', () {
    expect(
      AiClient(baseUrl: '', tokenProvider: () async => null).isConfigured,
      isFalse,
    );
    expect(client(const {}).isConfigured, isTrue);
  });
}
