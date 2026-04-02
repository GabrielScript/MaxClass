import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Wrapper estático para Firebase Analytics e Crashlytics.
/// Todas as chamadas são no-op se o Firebase não estiver inicializado.
class FirebaseService {
  static FirebaseAnalytics? _analytics;
  static FirebaseCrashlytics? _crashlytics;
  static bool _initialized = false;

  static bool get isInitialized => _initialized;

  /// Chame após Firebase.initializeApp() no main().
  static void init() {
    try {
      _analytics = FirebaseAnalytics.instance;
      _crashlytics = FirebaseCrashlytics.instance;
      _initialized = true;
      debugPrint('[Firebase] Inicializado com sucesso.');
    } catch (e) {
      debugPrint('[Firebase] Falha ao inicializar: $e');
    }
  }

  // ─── Analytics ────────────────────────────────────────────────────────────

  static Future<void> logEvent(
    String name, {
    Map<String, Object>? parameters,
  }) async {
    if (!_initialized) return;
    try {
      await _analytics!.logEvent(name: name, parameters: parameters);
    } catch (e) {
      debugPrint('[Analytics] logEvent error: $e');
    }
  }

  static Future<void> logScreenView(String screenName) async {
    if (!_initialized) return;
    try {
      await _analytics!.logScreenView(screenName: screenName);
    } catch (e) {
      debugPrint('[Analytics] logScreenView error: $e');
    }
  }

  static Future<void> setUserId(String? userId) async {
    if (!_initialized) return;
    try {
      await _analytics!.setUserId(id: userId);
    } catch (e) {
      debugPrint('[Analytics] setUserId error: $e');
    }
  }

  static Future<void> logLogin(String method) async {
    if (!_initialized) return;
    try {
      await _analytics!.logLogin(loginMethod: method);
    } catch (e) {
      debugPrint('[Analytics] logLogin error: $e');
    }
  }

  static Future<void> logSignUp(String method) async {
    if (!_initialized) return;
    try {
      await _analytics!.logSignUp(signUpMethod: method);
    } catch (e) {
      debugPrint('[Analytics] logSignUp error: $e');
    }
  }

  /// Evento customizado: sessão de gravação criada.
  static Future<void> logSessionCreated({
    required String sessionId,
    String language = 'pt',
  }) =>
      logEvent('session_created', parameters: {
        'session_id': sessionId,
        'language': language,
      });

  /// Evento customizado: upload de áudio concluído.
  static Future<void> logUploadFinalized({
    required String sessionId,
    required int totalChunks,
    required int durationMs,
  }) =>
      logEvent('upload_finalized', parameters: {
        'session_id': sessionId,
        'total_chunks': totalChunks,
        'duration_ms': durationMs,
      });

  // ─── Crashlytics ──────────────────────────────────────────────────────────

  static Future<void> recordError(
    dynamic exception,
    StackTrace? stack, {
    bool fatal = false,
    String? reason,
  }) async {
    if (!_initialized) return;
    try {
      await _crashlytics!.recordError(
        exception,
        stack,
        fatal: fatal,
        reason: reason,
      );
    } catch (e) {
      debugPrint('[Crashlytics] recordError failed: $e');
    }
  }

  static Future<void> setUserIdentifier(String userId) async {
    if (!_initialized) return;
    try {
      await _crashlytics!.setUserIdentifier(userId);
    } catch (e) {
      debugPrint('[Crashlytics] setUserIdentifier error: $e');
    }
  }

  static Future<void> log(String message) async {
    if (!_initialized) return;
    try {
      await _crashlytics!.log(message);
    } catch (e) {
      debugPrint('[Crashlytics] log error: $e');
    }
  }
}
