import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/recording/presentation/recording_screen.dart';
import '../../features/study/presentation/study_screen.dart';
import '../../features/subscription/presentation/subscription_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/directories/presentation/directory_screen.dart';
import '../../features/chat/presentation/chat_screen.dart';
import '../auth/auth_listenable.dart';
import '../storage/secure_storage.dart';

const _publicRoutes = ['/', '/login', '/register', '/onboarding'];

final appRouterProvider = Provider<GoRouter>((ref) {
  final authListenable = ref.read(authListenableProvider);
  final secureStorage = ref.read(secureStorageProvider);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: authListenable,
    redirect: (context, state) async {
      final isLoggedIn = await secureStorage.hasValidToken();
      final onPublicRoute = _publicRoutes.contains(state.matchedLocation);
      if (!isLoggedIn && !onPublicRoute) return '/login';
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/home',
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/record',
        name: 'record',
        builder: (context, state) {
          final extra = state.extra as Map<String, String?>?;
          return RecordingScreen(
            directoryId: extra?['directoryId'],
            directoryName: extra?['directoryName'],
          );
        },
      ),
      GoRoute(
        path: '/study/:sessionId',
        name: 'study',
        builder: (context, state) {
          final sessionId = state.pathParameters['sessionId']!;
          return StudyScreen(sessionId: sessionId);
        },
      ),
      GoRoute(
        path: '/subscription',
        name: 'subscription',
        builder: (context, state) => const SubscriptionScreen(),
      ),
      GoRoute(
        path: '/profile',
        name: 'profile',
        builder: (context, state) => const ProfileScreen(),
      ),

      // ── Diretorio ──────────────────────────────────────────────
      GoRoute(
        path: '/directory/:dirId',
        name: 'directory',
        builder: (context, state) {
          final dirId = state.pathParameters['dirId']!;
          return DirectoryScreen(directoryId: dirId);
        },
        routes: [
          // Chat do diretorio (sub-rota)
          GoRoute(
            path: 'chat',
            name: 'directory-chat',
            builder: (context, state) {
              final dirId = state.pathParameters['dirId']!;
              final dirName = state.extra as String?;
              return ChatScreen(directoryId: dirId, directoryName: dirName);
            },
          ),
        ],
      ),

      // ── Chat Global ────────────────────────────────────────────
      GoRoute(
        path: '/chat',
        name: 'global-chat',
        builder: (context, state) => const ChatScreen(),
      ),
    ],
  );
});
