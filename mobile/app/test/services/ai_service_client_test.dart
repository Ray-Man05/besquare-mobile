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
      expect(result.bestScore, 0.55);
      expect(result.accepted, isTrue);
    });

    test('AiServiceClient faceStatus sends X-API-Key when configured', () async {
      final client = AiServiceClient(
        host: '10.0.2.2',
        apiKey: 'demo-key',
        httpClient: _MockClient((request) async {
          expect(request.headers['X-API-Key'], 'demo-key');
          expect(request.url.path, '/face/e1');
          return http.Response(
            jsonEncode({'enrolled': false, 'templateCount': 0}),
            200,
          );
        }),
      );

      final result = await client.faceStatus('e1');
      expect(result.enrolled, isFalse);
    });

    test('AiServiceClient omits an empty X-API-Key', () async {
      final client = AiServiceClient(
        host: '10.0.2.2',
        apiKey: '',
        httpClient: _MockClient((request) async {
          expect(request.headers.containsKey('X-API-Key'), isFalse);
          return http.Response(
            jsonEncode({'enrolled': false, 'templateCount': 0}),
            200,
          );
        }),
      );

      await client.faceStatus('e1');
    });

    test('AiServiceClient error 400 throws AiServiceException', () async {
      final client = AiServiceClient(
        host: '10.0.2.2',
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
        host: '192.168.110.249',
        httpClient: _MockClient((request) async {
          throw http.ClientException('Connection failed', request.url);
        }),
      );

      await expectLater(
        client.faceStatus('e1'),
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
        host: '192.168.110.249',
        requestTimeout: const Duration(milliseconds: 50),
        httpClient: _MockClient((request) async {
          await Future<void>.delayed(const Duration(seconds: 2));
          return http.Response('{}', 200);
        }),
      );

      await expectLater(
        client.faceStatus('e1'),
        throwsA(
          isA<AiServiceNetworkException>().having(
            (e) => e.toString(),
            'message',
            contains('délai dépassé'),
          ),
        ),
      );
    });

    test('enrollEmbeddings sends JSON embeddings without images', () async {
      final client = AiServiceClient(
        host: '192.168.110.249',
        httpClient: _MockClient((request) async {
          expect(request.url.path, '/face/enroll-embeddings');
          final httpRequest = request as http.Request;
          final contentType =
              httpRequest.headers['content-type'] ??
              httpRequest.headers['Content-Type'];
          expect(contentType, contains('application/json'));
          final body = jsonDecode(httpRequest.body) as Map<String, dynamic>;
          expect(body['studentId'], 'e1');
          expect(body['consentVersion'], 'v1');
          expect(body['modelVersion'], 'sface-v1');
          expect(body['embeddings'], [
            [1.0, 0.0, 0.0],
            [0.9, 0.1, 0.0],
          ]);
          expect(body.containsKey('images'), isFalse);
          return http.Response(
            jsonEncode({
              'studentId': 'e1',
              'accepted': 2,
              'rejected': 0,
              'templateCount': 2,
              'modelVersion': 'sface-v1',
              'consentVersion': 'v1',
              'items': [],
            }),
            200,
          );
        }),
      );

      final result = await client.enrollEmbeddings(
        studentId: 'e1',
        consentVersion: 'v1',
        modelVersion: 'sface-v1',
        embeddings: [
          [1.0, 0.0, 0.0],
          [0.9, 0.1, 0.0],
        ],
      );

      expect(result.accepted, 2);
    });

    test('scanEmbeddings sends frames with boxes and embeddings', () async {
      final client = AiServiceClient(
        host: '192.168.110.249',
        httpClient: _MockClient((request) async {
          expect(request.url.path, '/face/scan-embeddings');
          final body =
              jsonDecode((request as http.Request).body)
                  as Map<String, dynamic>;
          expect(body['sessionId'], 's1');
          expect(body['classId'], 'cl1');
          expect(body['studentIds'], ['e1']);
          expect(body['modelVersion'], 'sface-v1');
          final frames = body['frames'] as List;
          expect(frames.length, 1);
          final frame = frames.first as Map<String, dynamic>;
          expect(frame['frameIndex'], 0);
          final face = (frame['faces'] as List).first as Map<String, dynamic>;
          expect(face['box'], {
            'top': 10,
            'right': 90,
            'bottom': 90,
            'left': 10,
          });
          expect(face['embedding'], [1.0, 0.0]);
          return http.Response(
            jsonEncode({
              'requestId': 'req-emb',
              'modelVersion': 'sface-v1',
              'framesReceived': 1,
              'framesProcessed': 1,
              'framesRejected': [],
              'detections': [],
              'proposals': [
                {
                  'studentId': 'e1',
                  'bestDistance': 0.0,
                  'bestScore': 1.0,
                  'hits': 2,
                  'framesProcessed': 1,
                  'margin': 1.0,
                  'accepted': true,
                },
              ],
            }),
            200,
          );
        }),
      );

      final result = await client.scanEmbeddings(
        sessionId: 's1',
        classId: 'cl1',
        studentIds: ['e1'],
        modelVersion: 'sface-v1',
        frames: [
          ScanEmbeddingFrame(
            frameIndex: 0,
            faces: [
              ScanEmbeddingFace(
                box: const Box(top: 10, right: 90, bottom: 90, left: 10),
                embedding: const [1.0, 0.0],
              ),
            ],
          ),
        ],
      );

      expect(result.proposals.first.studentId, 'e1');
      expect(result.proposals.first.accepted, isTrue);
    });

    test('embedding methods validate empty inputs', () {
      final client = AiServiceClient(host: '192.168.110.249');
      expect(
        () => client.enrollEmbeddings(
          studentId: 'e1',
          consentVersion: 'v1',
          modelVersion: 'sface-v1',
          embeddings: [],
        ),
        throwsArgumentError,
      );
      expect(
        () => client.scanEmbeddings(
          sessionId: 's1',
          classId: 'cl1',
          studentIds: ['e1'],
          modelVersion: 'sface-v1',
          frames: [],
        ),
        throwsArgumentError,
      );
      expect(
        () => client.scanEmbeddings(
          sessionId: 's1',
          classId: 'cl1',
          studentIds: [],
          modelVersion: 'sface-v1',
          frames: [
            ScanEmbeddingFrame(frameIndex: 0, faces: []),
          ],
        ),
        throwsArgumentError,
      );
    });

    test('VoiceTranscriptionResponse.fromMap parses correctly', () {
      final result = VoiceTranscriptionResponse.fromMap({
        'transcript': 'Salmane Elouzi présent',
        'model': 'faster-whisper-small',
      });

      expect(result.transcript, 'Salmane Elouzi présent');
      expect(result.model, 'faster-whisper-small');
    });

    test('transcribeVoice sends multipart audio and rosterNames', () async {
      final audio = Uint8List.fromList([1, 2, 3, 4]);
      var called = false;
      final client = AiServiceClient(
        host: '10.0.2.2',
        httpClient: _MockClient((request) async {
          called = true;
          expect(request.url.path, '/voice/transcribe');
          final multipart = request as http.MultipartRequest;
          expect(
            multipart.fields['rosterNames'],
            '["Salmane Elouzi","Walid Idrissi Labkhati"]',
          );
          expect(multipart.files.length, 1);
          expect(multipart.files.single.field, 'audio');
          expect(multipart.files.single.filename, 'voice.wav');
          expect(await multipart.files.single.finalize().toBytes(), audio);
          return http.Response(
            jsonEncode({
              'transcript': 'Salmane Elouzi présent',
              'model': 'faster-whisper-small',
            }),
            200,
          );
        }),
      );

      final result = await client.transcribeVoice(
        wavBytes: audio,
        rosterNames: const ['Salmane Elouzi', 'Walid Idrissi Labkhati'],
      );

      expect(called, isTrue);
      expect(result.transcript, 'Salmane Elouzi présent');
      expect(result.model, 'faster-whisper-small');
    });

    test('transcribeVoice maps 413/503/401 API errors to AiServiceException', () async {
      for (final entry in [
        (413, 'AUDIO_TOO_LONG'),
        (503, 'VOICE_UNAVAILABLE'),
        (401, 'UNAUTHORIZED'),
      ]) {
        final client = AiServiceClient(
          host: '10.0.2.2',
          httpClient: _MockClient(
            (request) async => http.Response(
              jsonEncode({'detail': 'error', 'code': entry.$2}),
              entry.$1,
            ),
          ),
        );

        await expectLater(
          client.transcribeVoice(
            wavBytes: Uint8List.fromList([1, 2]),
            rosterNames: const ['Salmane Elouzi'],
          ),
          throwsA(
            isA<AiServiceException>().having((e) => e.code, 'code', entry.$2),
          ),
        );
      }
    });

    test('transcribeVoice validates empty audio or roster', () {
      final client = AiServiceClient(host: '10.0.2.2');
      expect(
        () => client.transcribeVoice(
          wavBytes: Uint8List(0),
          rosterNames: const ['Salmane Elouzi'],
        ),
        throwsArgumentError,
      );
      expect(
        () => client.transcribeVoice(
          wavBytes: Uint8List.fromList([1, 2]),
          rosterNames: const [],
        ),
        throwsArgumentError,
      );
    });
  });
}
