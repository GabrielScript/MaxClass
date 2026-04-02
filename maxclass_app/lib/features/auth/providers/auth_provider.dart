import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../core/config/app_config.dart';
import '../../../core/services/firebase_service.dart';
import '../data/auth_repository.dart';

final authStateProvider = StateNotifierProvider<AuthNotifier, AsyncValue<void>>((ref) {
  final authRepository = ref.watch(authRepositoryProvider);
  return AuthNotifier(authRepository);
});

class AuthNotifier extends StateNotifier<AsyncValue<void>> {
  final AuthRepository _authRepository;
  GoogleSignIn? _googleSignIn;

  AuthNotifier(this._authRepository) : super(const AsyncData(null));

  GoogleSignIn _getGoogleSignIn() {
    _googleSignIn ??= GoogleSignIn(
      scopes: ['email', 'profile'],
      clientId: AppConfig.googleClientId.isNotEmpty ? AppConfig.googleClientId : null,
    );
    return _googleSignIn!;
  }

  Future<void> login(String username, String password) async {
    state = const AsyncLoading();
    try {
      await _authRepository.login(username, password);
      await FirebaseService.logLogin('email');
      state = const AsyncData(null);
    } catch (e, st) {
      await FirebaseService.recordError(e, st, reason: 'login_failed');
      state = AsyncError(e, st);
    }
  }

  Future<void> register(String email, String fullName, String password) async {
    state = const AsyncLoading();
    try {
      await _authRepository.register(email, fullName, password);
      await FirebaseService.logSignUp('email');
      state = const AsyncData(null);
    } catch (e, st) {
      await FirebaseService.recordError(e, st, reason: 'register_failed');
      state = AsyncError(e, st);
    }
  }

  Future<void> loginWithGoogle() async {
    state = const AsyncLoading();
    try {
      final googleSignIn = _getGoogleSignIn();
      final googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        // User cancelled
        state = const AsyncData(null);
        return;
      }

      final googleAuth = await googleUser.authentication;
      final idToken = googleAuth.idToken;

      if (idToken == null) {
        throw Exception('Falha ao obter token do Google');
      }

      await _authRepository.loginWithGoogle(idToken);
      await FirebaseService.logLogin('google');
      state = const AsyncData(null);
    } catch (e, st) {
      await FirebaseService.recordError(e, st, reason: 'google_login_failed');
      state = AsyncError(e, st);
    }
  }

  Future<void> logout() async {
    state = const AsyncLoading();
    try {
      try {
        await _googleSignIn?.signOut();
      } catch (_) {
        // Google sign out may fail if not signed in with Google
      }
      await _authRepository.logout();
      await FirebaseService.setUserId(null);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}
