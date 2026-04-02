import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../onboarding/presentation/onboarding_screen.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    // Artificial delay for splash animation
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    // Primeiro verifica se o onboarding já foi concluído
    final onboardingDone = await isOnboardingComplete();
    if (!onboardingDone) {
      context.go('/onboarding');
      return;
    }

    final secureStorage = ref.read(secureStorageProvider);
    final hasToken = await secureStorage.hasValidToken();

    if (hasToken) {
      context.go('/home');
    } else {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.school_rounded,
              size: 80,
              color: AppColors.primaryGold,
            ),
            SizedBox(height: 24),
            Text(
              'Alepha',
              style: TextStyle(
                color: AppColors.primaryGold,
                fontSize: 48,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
            SizedBox(height: 48),
            CircularProgressIndicator(
              color: AppColors.primaryGold,
            ),
          ],
        ),
      ),
    );
  }
}
