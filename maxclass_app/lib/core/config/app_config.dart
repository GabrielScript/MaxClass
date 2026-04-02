import 'package:flutter/foundation.dart' show kIsWeb, TargetPlatform, defaultTargetPlatform;

// Configuracao por ambiente via --dart-define.
// Uso:
//   flutter run --dart-define=ENV=dev          (default - detecta plataforma automaticamente)
//   flutter run --dart-define=ENV=staging      (staging server)
//   flutter run --dart-define=ENV=prod         (producao)
//
// Ou especifique a URL diretamente:
//   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1

class AppConfig {
  static const String _env = String.fromEnvironment('ENV', defaultValue: 'dev');

  static const String _apiBaseUrlOverride = String.fromEnvironment('API_BASE_URL');

  static String get apiBaseUrl {
    if (_apiBaseUrlOverride.isNotEmpty) return _apiBaseUrlOverride;

    switch (_env) {
      case 'prod':
        return 'https://api.maxclass.app/api/v1';
      case 'staging':
        return 'https://staging-api.maxclass.app/api/v1';
      case 'dev':
      default:
        // Web e Desktop (Windows/macOS/Linux): usa localhost.
        // Android emulator: usa 10.0.2.2 (proxy para localhost do host).
        // Dispositivo fisico: use --dart-define=API_BASE_URL=http://<IP>:8000/api/v1
        if (kIsWeb) return 'http://localhost:8000/api/v1';
        if (defaultTargetPlatform == TargetPlatform.android) {
          return 'http://10.0.2.2:8000/api/v1';
        }
        // Windows, macOS, Linux, iOS simulator
        return 'http://localhost:8000/api/v1';
    }
  }

  static String get environment => _env;
  static bool get isProduction => _env == 'prod';
  static bool get isDevelopment => _env == 'dev';
  static bool get isStaging => _env == 'staging';

  // Stripe publishable key per environment
  static const String stripePublishableKey = String.fromEnvironment(
    'STRIPE_PUBLISHABLE_KEY',
    defaultValue: '',
  );

  // Google Client ID per environment
  static const String googleClientId = String.fromEnvironment(
    'GOOGLE_CLIENT_ID',
    defaultValue: '',
  );
}
