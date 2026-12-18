/// Configuration du service IA BeSquare.
///
/// Détermine l'URL de base du service FastAPI selon la plateforme cible.
///
/// Pour l'émulateur Android, utilisez `http://10.0.2.2:8000` (alias de localhost
/// vers la machine hôte). Pour un appareil physique sur le même réseau local,
/// utilisez l'adresse IP de l'ordinateur exécutant le service Python.
///
/// La clé API est optionnelle ; si définie, elle est envoyée comme en-tête
/// `X-API-Key` à chaque requête.
class AiServiceConfig {
  /// URL de base du service IA, sans slash final.
  final String baseUrl;

  /// Clé API optionnelle (en-tête `X-API-Key`).
  final String? apiKey;

  const AiServiceConfig({
    required this.baseUrl,
    this.apiKey,
  });

  /// Configuration pour l'émulateur Android (localhost de la machine hôte).
  factory AiServiceConfig.emulator({String? apiKey}) {
    return AiServiceConfig(
      baseUrl: 'http://10.0.2.2:8000',
      apiKey: apiKey,
    );
  }

  /// Configuration pour un appareil physique sur le réseau local.
  /// Remplacez `[ip]` par l'adresse LAN de l'ordinateur exécutant le service.
  factory AiServiceConfig.lan(String host, {String? apiKey}) {
    return AiServiceConfig(
      baseUrl: 'http://$host:8000',
      apiKey: apiKey,
    );
  }

  /// Configuration pour le débogage desktop/web.
  factory AiServiceConfig.localhost({String? apiKey}) {
    return AiServiceConfig(
      baseUrl: 'http://127.0.0.1:8000',
      apiKey: apiKey,
    );
  }

  @override
  String toString() =>
      'AiServiceConfig(baseUrl: $baseUrl, apiKey: ${apiKey == null ? 'null' : 'set'})';
}
