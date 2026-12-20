import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:smart_absence/services/ai_service_client.dart';
import 'package:smart_absence/services/ai_service_models.dart';

class _MockClient extends http.BaseClient {
  final Future<http.Response> Function(http.BaseRequest request) handler;

  _MockClient(this.handler);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await handler(request);
    return http.StreamedResponse(
      http.ByteStream(Stream.value(response.bodyBytes)),
      response.statusCode,
      headers: response.headers,
    );
  }
}

void main() {
  group('AiServiceClient models', () {
    test('HealthResponse.fromMap parses correctly', () {
      final map = {
        'status': 'ok',
        'serviceVersion': '0.1.0',
        'modelVersion': 'face_recognition-v1',
        'templatesLoaded': 3,
        'uptimeSeconds': 12.5,
      };
      final result = HealthResponse.fromMap(map);

      expect(result.status, 'ok');
      expect(result.modelVersion, 'face_recognition-v1');
      expect(result.templatesLoaded, 3);
      expect(result.uptimeSeconds, 12.5);
    });

    test('Proposal.fromMap parses correctly', () {
      final map = {
        'studentId': 'e1',
        'bestDistance': 0.45,
        'bestScore': 0.55,
        'hits': 3,
        'framesProcessed': 2,
        'margin': 0.12,
        'accepted': true,
      };
      final result = Proposal.fromMap(map);

      expect(result.studentId, 'e1');
      expect(result.bestDistance, 0.45);
      expect(result.bestScore, 0.55);
      expect(result.hits, 3);
      expect(result.accepted, isTrue);
    });

    test('ScanResponse.fromMap parses proposals and rejections', () {
      final map = {
        'requestId': 'req-1',
        'modelVersion': 'face_recognition-v1',
        'framesReceived': 2,
        'framesProcessed': 2,
        'framesRejected': [
          {'index': 0, 'reason': 'too_dark'},
        ],
        'detections': [
          {
            'frameIndex': 0,
            'box': {'top': 10, 'right': 100, 'bottom': 110, 'left': 20},
            'candidates': [
              {'studentId': 'e1', 'distance': 0.45, 'score': 0.55},
            ],
          },
        ],
        'proposals': [
          {
            'studentId': 'e1',
            'bestDistance': 0.45,
            'bestScore': 0.55,
            'hits': 3,
            'framesProcessed': 2,
            'margin': 0.12,
            'accepted': true,
          },
        ],
      };
      final result = ScanResponse.fromMap(map);

      expect(result.requestId, 'req-1');
      expect(result.framesProcessed, 2);
      expect(result.framesRejected.length, 1);
      expect(result.framesRejected.first.reason, 'too_dark');
      expect(result.detections.length, 1);
      expect(result.detections.first.candidates.length, 1);
      expect(result.proposals.length, 1);
      expect(result.proposals.first.accepted, isTrue);
    });

    test('EnrollResponse.fromMap parses correctly', () {
      final map = {
        'studentId': 'e1',
        'accepted': 2,
        'rejected': 0,
        'templateCount': 2,
        'modelVersion': 'face_recognition-v1',
        'consentVersion': 'v1',
        'items': [
          {'index': 0, 'ok': true, 'reasons': []},
          {'index': 1, 'ok': false, 'reasons': ['too_blurry']},
        ],
      };
      final result = EnrollResponse.fromMap(map);

      expect(result.studentId, 'e1');
      expect(result.accepted, 2);
      expect(result.templateCount, 2);
      expect(result.items.length, 2);
      expect(result.items.first.ok, isTrue);
      expect(result.items.last.ok, isFalse);
      expect(result.items.last.reasons, contains('too_blurry'));
    });

    test('AiServiceClient validates scan frame count (1-8)', () {
      final client = AiServiceClient(baseUrl: 'http://10.0.2.2:8000');

      expect(
        () => client.scan(
          sessionId: 's1',
          classId: 'cl1',
          studentIds: ['e1'],
          frames: [],
        ),
        throwsArgumentError,
      );

      expect(
        () => client.scan(
          sessionId: 's1',
          classId: 'cl1',
          studentIds: ['e1'],
          frames: List.generate(9, (_) => Uint8List.fromList([1])),
        ),
        throwsArgumentError,
      );
    });

    test('AiServiceClient validates empty studentIds', () {
      final client = AiServiceClient(baseUrl: 'http://10.0.2.2:8000');

      expect(
        () => client.scan(
          sessionId: 's1',
          classId: 'cl1',
          studentIds: [],
          frames: [Uint8List.fromList([1])],
        ),
        throwsArgumentError,
      );
    });

    test('AiServiceClient validates enroll image count (1-5)', () {
      final client = AiServiceClient(baseUrl: 'http://10.0.2.2:8000');

      expect(
        () => client.enroll(
          studentId: 'e1',
          consentVersion: 'v1',
          images: [],
        ),
        throwsArgumentError,
      );

      expect(
        () => client.enroll(
          studentId: 'e1',
          consentVersion: 'v1',
          images: List.generate(6, (_) => Uint8List.fromList([1])),
        ),
        throwsArgumentError,
      );
    });

    test('AiServiceClient health sends X-API-Key when configured', () async {
      final client = AiServiceClient(
        baseUrl: 'http://10.0.2.2:8000',
        apiKey: 'demo-key',
        httpClient: _MockClient((request) async {
          expect(request.headers['X-API-Key'], 'demo-key');
          expect(request.url.path, '/health');
          return http.Response(
            jsonEncode({
              'status': 'ok',
              'serviceVersion': '0.1.0',
              'modelVersion': 'face_recognition-v1',
              'templatesLoaded': 0,
              'uptimeSeconds': 0,
            }),
            200,
          );
        }),
      );

      final result = await client.health();
      expect(result.status, 'ok');
    });

    test('AiServiceClient error 400 throws AiServiceException', () async {
      final client = AiServiceClient(
        baseUrl: 'http://10.0.2.2:8000',
        httpClient: _MockClient((request) async {
          return http.Response(
            jsonEncode({
              'detail': 'DUPLICATE_LOCAL_ID',
              'code': 'invalid_argument',
            }),
            400,
          );
        }),
      );

      expect(
        () async => client.faceStatus('e1'),
        throwsA(isA<AiServiceException>()),
      );
    });

    test('AiServiceClient maps network failure to friendly message', () async {
      final client = AiServiceClient(
        baseUrl: 'http://192.168.110.249:8000',
        httpClient: _MockClient((request) async {
          throw http.ClientException('Connection failed', request.url);
        }),
      );

      await expectLater(
        client.health(),
        throwsA(
          isA<AiServiceNetworkException>().having(
            (e) => e.toString(),
            'message',
            contains('Impossible de joindre le service IA'),
          ),
        ),
      );
    });

    test('AiServiceClient times out slow requests with friendly message', () async {
      final client = AiServiceClient(
        baseUrl: 'http://192.168.110.249:8000',
        requestTimeout: const Duration(milliseconds: 50),
        httpClient: _MockClient((request) async {
          await Future<void>.delayed(const Duration(seconds: 2));
          return http.Response('{}', 200);
        }),
      );

      await expectLater(
        client.health(),
        throwsA(
          isA<AiServiceNetworkException>().having(
            (e) => e.toString(),
            'message',
            contains('délai dépassé'),
          ),
        ),
      );
    });

    test('scanVideo sends multipart fields and video file', () async {
      final client = AiServiceClient(
        baseUrl: 'http://192.168.110.249:8000',
        httpClient: _MockClient((request) async {
          expect(request.url.path, '/face/scan-video');
          final multipart = request as http.MultipartRequest;
          expect(multipart.fields['sessionId'], 's1');
          expect(multipart.fields['classId'], 'cl1');
          expect(multipart.fields['studentIds'], '["e1","e2"]');
          expect(multipart.files.length, 1);
          expect(multipart.files.single.field, 'video');
          expect(multipart.files.single.filename, 'classroom.mp4');
          return http.Response(
            jsonEncode({
              'requestId': 'req-video',
              'modelVersion': 'face_recognition-v1',
              'framesReceived': 8,
              'framesProcessed': 8,
              'framesRejected': [],
              'detections': [],
              'proposals': [],
            }),
            200,
          );
        }),
      );

      final result = await client.scanVideo(
        sessionId: 's1',
        classId: 'cl1',
        studentIds: ['e1', 'e2'],
        videoBytes: Uint8List.fromList([1, 2, 3]),
      );

      expect(result.requestId, 'req-video');
      expect(result.framesReceived, 8);
    });

    test('scanVideo rejects empty video and empty roster', () {
      final client = AiServiceClient(baseUrl: 'http://192.168.110.249:8000');
      expect(
        () => client.scanVideo(
          sessionId: 's1',
          classId: 'cl1',
          studentIds: ['e1'],
          videoBytes: Uint8List(0),
        ),
        throwsArgumentError,
      );
      expect(
        () => client.scanVideo(
          sessionId: 's1',
          classId: 'cl1',
          studentIds: [],
          videoBytes: Uint8List.fromList([1]),
        ),
        throwsArgumentError,
      );
    });
  });
}
