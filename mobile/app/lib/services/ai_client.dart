/// Client du service IA de reconnaissance faciale (`ai-service/contract/openapi.yaml`).
///
/// Chaque appel porte le jeton Firebase de l'utilisateur (`Authorization: Bearer`) et,
/// si elle est définie, la clé de démonstration (`X-API-Key`). Le service propose,
/// l'enseignant valide : aucune présence n'est écrite à partir de ses réponses seules.
library;

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Motifs de refus d'une photo d'inscription, tels que les renvoie le service.
const faceReasonLabels = {
  'no_face': 'aucun visage détecté',
  'multiple_faces': 'plusieurs visages',
  'too_small': 'visage trop petit',
  'too_blurry': 'photo floue',
  'too_dark': 'photo trop sombre',
  'too_bright': 'photo trop claire',
  'decode_failed': 'image illisible',
  'embed_failed': 'visage inexploitable',
};

/// Échec d'un appel au service IA : [code] du contrat (ou du réseau), [message] en français.
class AiException implements Exception {
  const AiException(this.code, {this.reasons = const []});

  final String code;

  /// Inscription refusée : motifs de chaque photo, dans l'ordre d'envoi.
  final List<List<String>> reasons;

  String get message => switch (code) {
    'UNAUTHORIZED' => 'Accès au service IA refusé : reconnectez-vous.',
    'FORBIDDEN' => 'Action non autorisée pour votre compte.',
    'CONSENT_REQUIRED' => 'Activez d\'abord le consentement biométrique.',
    'AUTH_UNAVAILABLE' =>
      'Le service IA ne peut pas vérifier votre compte. Réessayez.',
    'INSUFFICIENT_USABLE_IMAGES' =>
      'Moins de deux photos exploitables : reprenez des photos nettes et '
          'bien éclairées.',
    'PAYLOAD_TOO_LARGE' => 'Une photo est trop lourde pour le service IA.',
    'UNSUPPORTED_MEDIA' => 'Format de photo non pris en charge (JPEG ou PNG).',
    'UNREACHABLE' => 'Service IA injoignable. Vérifiez votre connexion.',
    'TIMEOUT' => 'Le service IA ne répond pas. Réessayez.',
    _ => 'Erreur du service IA ($code).',
  };
}

/// Inscription enregistrée : photos retenues et motifs de refus de chacune (vide si retenue).
class EnrollResult {
  EnrollResult.fromJson(Map<String, dynamic> json)
    : accepted = json['accepted'] as int,
      reasons = _reasons(json['items']);

  final int accepted;
  final List<List<String>> reasons;
}

/// Étudiant reconnu sur les photos. [bestScore] (similarité cosinus, 0 à 1) sert à
/// l'affichage ; [accepted] n'est qu'une recommandation.
class FaceProposal {
  FaceProposal.fromJson(Map<String, dynamic> json)
    : studentId = json['studentId'] as String,
      bestScore = (json['bestScore'] as num).toDouble(),
      accepted = json['accepted'] as bool;

  final String studentId;
  final double bestScore;
  final bool accepted;
}

/// Analyse des photos d'une séance.
class ScanResult {
  ScanResult.fromJson(Map<String, dynamic> json)
    : modelVersion = json['modelVersion'] as String,
      faces = (json['detections'] as List).length,
      framesProcessed = json['framesProcessed'] as int,
      proposals = [
        for (final p in json['proposals'] as List)
          FaceProposal.fromJson(p as Map<String, dynamic>),
      ];

  final String modelVersion;

  /// Visages détectés sur l'ensemble des photos (un étudiant compte sur chacune).
  final int faces;
  final int framesProcessed;
  final List<FaceProposal> proposals;
}

/// Appels au service IA. Sans adresse (`--dart-define=AI_BASE_URL`), le client est
/// inactif : les écrans affichent « Service IA non configuré » sans rien appeler.
class AiClient {
  AiClient({
    required String baseUrl,
    required Future<String?> Function() tokenProvider,
    String apiKey = '',
    http.Client? client,
  }) : _baseUrl = baseUrl.endsWith('/')
           ? baseUrl.substring(0, baseUrl.length - 1)
           : baseUrl,
       _tokenProvider = tokenProvider,
       _apiKey = apiKey,
       _client = client ?? http.Client();

  /// Adresse et clé fixées à la compilation (`--dart-define`).
  factory AiClient.fromEnvironment({
    required Future<String?> Function() tokenProvider,
  }) => AiClient(
    baseUrl: const String.fromEnvironment('AI_BASE_URL'),
    apiKey: const String.fromEnvironment('AI_API_KEY'),
    tokenProvider: tokenProvider,
  );

  // Couvre l'envoi des photos et leur analyse par le serveur.
  static const _timeout = Duration(seconds: 60);

  final String _baseUrl;
  final Future<String?> Function() _tokenProvider;
  final String _apiKey;
  final http.Client _client;

  bool get isConfigured => _baseUrl.isNotEmpty;

  /// Inscrit l'étudiant à partir de 1 à 5 photos ; ses empreintes précédentes sont remplacées.
  Future<EnrollResult> enroll(
    String studentId,
    List<String> imagePaths, {
    required String consentVersion,
  }) async => EnrollResult.fromJson(
    await _send(
      await _form(
        'face/enroll',
        {'studentId': studentId, 'consentVersion': consentVersion},
        'images',
        imagePaths,
      ),
    ),
  );

  /// Cherche les étudiants de [studentIds] sur 1 à 8 photos de la salle.
  Future<ScanResult> scan({
    required String sessionId,
    required String classId,
    required List<String> studentIds,
    required List<String> framePaths,
  }) async => ScanResult.fromJson(
    await _send(
      await _form(
        'face/scan',
        {
          'sessionId': sessionId,
          'classId': classId,
          'studentIds': jsonEncode(studentIds),
        },
        'frames',
        framePaths,
      ),
    ),
  );

  /// Vrai si l'étudiant a des empreintes enregistrées.
  Future<bool> status(String studentId) async {
    final request = http.Request(
      'GET',
      _uri('face/${Uri.encodeComponent(studentId)}'),
    );
    return (await _send(request))['enrolled'] as bool;
  }

  /// Efface les empreintes de l'étudiant ; sans effet s'il n'en a pas.
  Future<void> deleteTemplates(String studentId) async {
    await _send(
      http.Request('DELETE', _uri('face/${Uri.encodeComponent(studentId)}')),
    );
  }

  Uri _uri(String path) => Uri.parse('$_baseUrl/$path');

  Future<http.MultipartRequest> _form(
    String path,
    Map<String, String> fields,
    String fileField,
    List<String> filePaths,
  ) async {
    final request = http.MultipartRequest('POST', _uri(path))
      ..fields.addAll(fields);
    for (final filePath in filePaths) {
      request.files.add(await http.MultipartFile.fromPath(fileField, filePath));
    }
    return request;
  }

  Future<Map<String, dynamic>> _send(http.BaseRequest request) async {
    final token = await _tokenProvider();
    request.headers.addAll({
      if (token != null) 'Authorization': 'Bearer $token',
      if (_apiKey.isNotEmpty) 'X-API-Key': _apiKey,
    });
    final http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(_timeout);
    } on TimeoutException {
      throw const AiException('TIMEOUT');
    } on http.ClientException {
      throw const AiException('UNREACHABLE');
    }
    if (response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    final error = _envelope(response.body);
    final code = error['code'] as String? ?? 'HTTP_${response.statusCode}';
    throw AiException(code, reasons: _reasons(error['items']));
  }
}

// Motifs par photo des `items` du contrat (EnrollItem.reasons), dans l'ordre d'envoi.
List<List<String>> _reasons(Object? items) => [
  for (final item in items as List? ?? const [])
    List<String>.from((item as Map)['reasons'] as List? ?? const []),
];

// Enveloppe d'erreur du contrat ({detail, code, items}) ; vide si le corps n'est pas du JSON.
Map<String, dynamic> _envelope(String body) {
  try {
    final json = jsonDecode(body);
    return json is Map<String, dynamic> ? json : const {};
  } on FormatException {
    return const {};
  }
}
