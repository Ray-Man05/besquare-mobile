// Client HTTP pour le service IA BeSquare (FastAPI).
//
// Appelle directement le service Python depuis Flutter (Option 1 — Direct HTTP).
// Le client ne gère pas l'authentification Firebase : il se contente de transférer
// les requêtes et de parser les réponses JSON selon le contrat OpenAPI.
//
// Base URLs suggérées :
//   - Android émulateur : http://10.0.2.2:8000
//   - Appareil physique LAN : http://ip-laptop:8000
//   - Desktop/web debug   : http://127.0.0.1:8000
//
// Si `aiApiKey` est configuré, il est envoyé en tant qu'en-tête `X-API-Key`.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'ai_service_models.dart';

/// Exception levée quand le client est mal configuré.
class AiServiceClientConfigurationException implements Exception {
  final String message;
  const AiServiceClientConfigurationException(this.message);

  @override
  String toString() => 'AiServiceClientConfigurationException: $message';
}

/// Erreur réseau conviviale (service arrêté, mauvaise IP, Wi-Fi différent, délai dépassé).
class AiServiceNetworkException implements Exception {
  final String message;

  const AiServiceNetworkException(this.message);

  @override
  String toString() => message;
}

/// Client du service IA. Peut être injecté via Provider.
class AiServiceClient {
  final http.Client _httpClient;
  final Uri _baseUrl;
  final String? _apiKey;

  /// Délai maximal pour les requêtes courtes (santé, statut, suppression).
  final Duration requestTimeout;

  /// Délai maximal pour un scan (le traitement CPU de 8 frames peut être long).
  final Duration scanTimeout;

  /// Crée une instance du client.
  ///
  /// [baseUrl] doit être une URL sans slash final, ex. `http://10.0.2.2:8000`.
  /// [apiKey] est optionnel ; si fourni, il est envoyé comme `X-API-Key`.
  /// [httpClient] permet d'injecter un client mocké en test.
  AiServiceClient({
    required String baseUrl,
    String? apiKey,
    http.Client? httpClient,
    this.requestTimeout = const Duration(seconds: 15),
    this.scanTimeout = const Duration(seconds: 120),
  })  : _httpClient = httpClient ?? http.Client(),
        _apiKey = apiKey,
        _baseUrl = Uri.parse(baseUrl.endsWith('/')
            ? baseUrl.substring(0, baseUrl.length - 1)
            : baseUrl) {
    if (_baseUrl.host.isEmpty) {
      throw AiServiceClientConfigurationException(
        'baseUrl doit être une URL valide (ex. http://10.0.2.2:8000).',
      );
    }
  }

  /// Exécute une requête HTTP en appliquant un délai maximal et en traduisant
  /// les erreurs réseau en message clair pour l'utilisateur.
  Future<T> _guard<T>(
    Future<T> Function() action, {
    required Duration timeout,
  }) async {
    try {
      return await action().timeout(timeout);
    } on TimeoutException {
      throw const AiServiceNetworkException(
        'Le service IA ne répond pas (délai dépassé). Vérifiez qu\'il est '
        'démarré et que le téléphone est sur le même réseau Wi-Fi.',
      );
    } on SocketException {
      throw AiServiceNetworkException(
        'Impossible de joindre le service IA sur $_baseUrl. Vérifiez qu\'il '
        'est démarré et que le téléphone est sur le même réseau Wi-Fi.',
      );
    } on http.ClientException {
      throw AiServiceNetworkException(
        'Impossible de joindre le service IA sur $_baseUrl. Vérifiez qu\'il '
        'est démarré et que le téléphone est sur le même réseau Wi-Fi.',
      );
    }
  }

  /// Ferme le client HTTP sous-jacent.
  void dispose() {
    _httpClient.close();
  }

  /// En-têtes communs à toutes les requêtes.
  Map<String, String> _headers() {
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (_apiKey != null && _apiKey.isNotEmpty) {
      headers['X-API-Key'] = _apiKey;
    }
    return headers;
  }

  /// Construit l'URL complète pour un chemin donné.
  Uri _url(String path) {
    final p = path.startsWith('/') ? path : '/$path';
    return _baseUrl.resolve(p);
  }

  /// Lève une [AiServiceException] ou [AiServiceHttpException] selon le corps.
  static void _throwOnError(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;

    final body = response.body;
    if (body.isNotEmpty) {
      try {
        final map = jsonDecode(body) as Map<String, dynamic>;
        final detail = map['detail'] as String? ?? body;
        final code = map['code'] as String? ?? 'unknown';
        final requestId = map['requestId'] as String?;
        throw AiServiceException(
          detail: detail,
          code: code,
          requestId: requestId,
        );
      } on FormatException {
        // Corps non JSON : on lève une erreur HTTP générique.
      }
    }
    throw AiServiceHttpException(
      statusCode: response.statusCode,
      message: body.isEmpty
          ? 'Erreur HTTP ${response.statusCode}'
          : body,
    );
  }

  // -------------------------------------------------------------------------
  // Endpoints
  // -------------------------------------------------------------------------

  /// Vérifie que le service est prêt (GET /health).
  Future<HealthResponse> health() async {
    final response = await _guard(
      () => _httpClient.get(
        _url('/health'),
        headers: _headers(),
      ),
      timeout: requestTimeout,
    );
    _throwOnError(response);
    final map = jsonDecode(response.body) as Map<String, dynamic>;
    return HealthResponse.fromMap(map);
  }

  /// Inscrit un étudiant avec 1 à 5 photos (POST /face/enroll).
  ///
  /// [studentId] est le Firebase uid (jamais un nom ou un email).
  /// [consentVersion] est la version du consentement biométrique.
  /// [images] contient les octets JPEG/PNG de chaque photo (1 à 5).
  Future<EnrollResponse> enroll({
    required String studentId,
    required String consentVersion,
    required List<Uint8List> images,
    List<String>? fileNames,
  }) {
    if (images.isEmpty || images.length > 5) {
      throw ArgumentError('images doit contenir entre 1 et 5 fichiers.');
    }
    return _multipartPost(
      path: '/face/enroll',
      fields: {
        'studentId': studentId,
        'consentVersion': consentVersion,
      },
      fieldName: 'images',
      files: images,
      fileNames: fileNames,
      timeout: scanTimeout,
      parser: (map) => EnrollResponse.fromMap(map),
    );
  }

  /// Scanne des frames de classe (POST /face/scan).
  ///
  /// [sessionId] est l'identifiant de la séance.
  /// [classId] est l'identifiant de la classe.
  /// [studentIds] est la liste des Firebase uids autorisés (roster, max 200).
  /// [frames] contient les octets JPEG de chaque frame (1 à 8).
  Future<ScanResponse> scan({
    required String sessionId,
    required String classId,
    required List<String> studentIds,
    required List<Uint8List> frames,
    List<String>? fileNames,
  }) {
    if (frames.isEmpty || frames.length > 8) {
      throw ArgumentError('frames doit contenir entre 1 et 8 fichiers.');
    }
    if (studentIds.isEmpty) {
      throw ArgumentError('studentIds ne peut pas être vide.');
    }
    return _multipartPost(
      path: '/face/scan',
      fields: {
        'sessionId': sessionId,
        'classId': classId,
        'studentIds': jsonEncode(studentIds),
      },
      fieldName: 'frames',
      files: frames,
      fileNames: fileNames,
      timeout: scanTimeout,
      parser: (map) => ScanResponse.fromMap(map),
    );
  }

  /// Scanne une vidéo de classe (POST /face/scan-video).
  ///
  /// Le service IA extrait jusqu'à 8 cadres de la vidéo puis détecte/matche.
  Future<ScanResponse> scanVideo({
    required String sessionId,
    required String classId,
    required List<String> studentIds,
    required Uint8List videoBytes,
    String fileName = 'classroom.mp4',
  }) {
    if (videoBytes.isEmpty) {
      throw ArgumentError('videoBytes ne peut pas être vide.');
    }
    if (studentIds.isEmpty) {
      throw ArgumentError('studentIds ne peut pas être vide.');
    }
    return _multipartPost(
      path: '/face/scan-video',
      fields: {
        'sessionId': sessionId,
        'classId': classId,
        'studentIds': jsonEncode(studentIds),
      },
      fieldName: 'video',
      files: [videoBytes],
      fileNames: [fileName],
      timeout: scanTimeout,
      parser: (map) => ScanResponse.fromMap(map),
    );
  }

  /// Inscrit un étudiant avec des empreintes calculées sur l'appareil.
  ///
  /// Aucune image n'est envoyée : uniquement les vecteurs 128-D.
  Future<EnrollResponse> enrollEmbeddings({
    required String studentId,
    required String consentVersion,
    required String modelVersion,
    required List<List<double>> embeddings,
  }) async {
    if (embeddings.isEmpty) {
      throw ArgumentError('embeddings ne peut pas être vide.');
    }
    final response = await _guard(
      () => _httpClient.post(
        _url('/face/enroll-embeddings'),
        headers: {..._headers(), 'Content-Type': 'application/json'},
        body: jsonEncode({
          'studentId': studentId,
          'consentVersion': consentVersion,
          'modelVersion': modelVersion,
          'embeddings': embeddings,
        }),
      ),
      timeout: scanTimeout,
    );
    _throwOnError(response);
    final map = jsonDecode(response.body) as Map<String, dynamic>;
    return EnrollResponse.fromMap(map);
  }

  /// Scanne des empreintes calculées sur l'appareil (aucune image envoyée).
  Future<ScanResponse> scanEmbeddings({
    required String sessionId,
    required String classId,
    required List<String> studentIds,
    required String modelVersion,
    required List<ScanEmbeddingFrame> frames,
  }) async {
    if (studentIds.isEmpty) {
      throw ArgumentError('studentIds ne peut pas être vide.');
    }
    if (frames.isEmpty) {
      throw ArgumentError('frames ne peut pas être vide.');
    }
    final response = await _guard(
      () => _httpClient.post(
        _url('/face/scan-embeddings'),
        headers: {..._headers(), 'Content-Type': 'application/json'},
        body: jsonEncode({
          'sessionId': sessionId,
          'classId': classId,
          'studentIds': studentIds,
          'modelVersion': modelVersion,
          'frames': frames.map((frame) => frame.toMap()).toList(),
        }),
      ),
      timeout: scanTimeout,
    );
    _throwOnError(response);
    final map = jsonDecode(response.body) as Map<String, dynamic>;
    return ScanResponse.fromMap(map);
  }

  /// Transcrit un court extrait vocal avec le service local (Whisper).
  ///
  /// [wavBytes] est un WAV PCM16 mono 16 kHz produit en mémoire sur le
  /// téléphone ; [rosterNames] fournit le prompt (noms complets) au serveur.
  /// Aucun audio n'est conservé côté serveur ni dans l'application.
  Future<VoiceTranscriptionResponse> transcribeVoice({
    required Uint8List wavBytes,
    required List<String> rosterNames,
  }) {
    if (wavBytes.isEmpty) {
      throw ArgumentError('wavBytes ne peut pas être vide.');
    }
    if (rosterNames.isEmpty) {
      throw ArgumentError('rosterNames ne peut pas être vide.');
    }
    return _multipartPost(
      path: '/voice/transcribe',
      fields: {'rosterNames': jsonEncode(rosterNames)},
      fieldName: 'audio',
      files: [wavBytes],
      fileNames: const ['voice.wav'],
      timeout: scanTimeout,
      parser: (map) => VoiceTranscriptionResponse.fromMap(map),
    );
  }

  /// Lit le statut d'inscription d'un étudiant (GET /face/{studentId}).
  Future<FaceStatusResponse> faceStatus(String studentId) async {
    final response = await _guard(
      () => _httpClient.get(
        _url('/face/$studentId'),
        headers: _headers(),
      ),
      timeout: requestTimeout,
    );
    _throwOnError(response);
    final map = jsonDecode(response.body) as Map<String, dynamic>;
    return FaceStatusResponse.fromMap(map);
  }

  /// Supprime les templates d'un étudiant (DELETE /face/{studentId}).
  /// Idempotent : utilisé lors du retrait de consentement.
  Future<DeleteResponse> deleteFace(String studentId) async {
    final response = await _guard(
      () => _httpClient.delete(
        _url('/face/$studentId'),
        headers: _headers(),
      ),
      timeout: requestTimeout,
    );
    _throwOnError(response);
    final map = jsonDecode(response.body) as Map<String, dynamic>;
    return DeleteResponse.fromMap(map);
  }

  // -------------------------------------------------------------------------
  // Helpers privés
  // -------------------------------------------------------------------------

  /// Effectue une requête POST multipart/form-data et parse la réponse JSON.
  Future<T> _multipartPost<T>({
    required String path,
    required Map<String, String> fields,
    required String fieldName,
    required List<Uint8List> files,
    List<String>? fileNames,
    Duration? timeout,
    required T Function(Map<String, dynamic>) parser,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      _url(path),
    )
      ..headers.addAll(_headers())
      ..fields.addAll(fields);

    for (var i = 0; i < files.length; i++) {
      final name = (fileNames != null &&
              i < fileNames.length &&
              fileNames[i].isNotEmpty)
          ? fileNames[i]
          : '${fieldName}_$i.jpg';
      request.files.add(
        http.MultipartFile.fromBytes(
          fieldName,
          files[i],
          filename: name,
        ),
      );
    }

    final response = await _guard(
      () async {
        final streamedResponse = await _httpClient.send(request);
        return http.Response.fromStream(streamedResponse);
      },
      timeout: timeout ?? requestTimeout,
    );
    _throwOnError(response);

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return parser(body);
  }
}
