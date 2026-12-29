// Client HTTP pour le service IA BeSquare (FastAPI).
//
// Appelle directement le service Python depuis Flutter (Option 1 — Direct HTTP).
// Le client ne gère pas l'authentification Firebase : il se contente de transférer
// les requêtes et de parser les réponses JSON selon le contrat OpenAPI.
//
// Le port du service est fixe ; l'hôte est fourni par AppState.
// La clé `AI_API_KEY`, si définie à la compilation, est envoyée en `X-API-Key`.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'ai_service_models.dart';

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
  final String _apiKey;

  /// Délai maximal pour les requêtes courtes (statut, suppression).
  final Duration requestTimeout;

  /// Délai maximal pour l'analyse d'empreintes et la transcription vocale.
  final Duration scanTimeout;

  /// Crée une instance du client.
  ///
  /// [host] est le nom d'hôte ou l'adresse IP sans schéma ni port.
  /// [apiKey] est optionnel ; si fourni, il est envoyé comme `X-API-Key`.
  /// [httpClient] permet d'injecter un client mocké en test.
  AiServiceClient({
    required String host,
    String apiKey = const String.fromEnvironment('AI_API_KEY'),
    http.Client? httpClient,
    this.requestTimeout = const Duration(seconds: 15),
    this.scanTimeout = const Duration(seconds: 120),
  })  : _httpClient = httpClient ?? http.Client(),
        _apiKey = apiKey,
        _baseUrl = Uri(scheme: 'http', host: host, port: 8000);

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
    if (_apiKey.isNotEmpty) {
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
  }) async {
    if (wavBytes.isEmpty) {
      throw ArgumentError('wavBytes ne peut pas être vide.');
    }
    if (rosterNames.isEmpty) {
      throw ArgumentError('rosterNames ne peut pas être vide.');
    }
    final request = http.MultipartRequest('POST', _url('/voice/transcribe'))
      ..headers.addAll(_headers())
      ..fields['rosterNames'] = jsonEncode(rosterNames)
      ..files.add(
        http.MultipartFile.fromBytes('audio', wavBytes, filename: 'voice.wav'),
      );
    final response = await _guard(
      () async => http.Response.fromStream(await _httpClient.send(request)),
      timeout: scanTimeout,
    );
    _throwOnError(response);
    final map = jsonDecode(response.body) as Map<String, dynamic>;
    return VoiceTranscriptionResponse.fromMap(map);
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
  Future<void> deleteFace(String studentId) async {
    final response = await _guard(
      () => _httpClient.delete(
        _url('/face/$studentId'),
        headers: _headers(),
      ),
      timeout: requestTimeout,
    );
    _throwOnError(response);
  }
}
