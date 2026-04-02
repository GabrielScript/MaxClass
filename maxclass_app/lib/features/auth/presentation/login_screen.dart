import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/widgets/gold_button.dart';
import '../../../shared/widgets/gold_text_field.dart';
import '../../../core/theme/app_colors.dart';
import '../providers/auth_provider.dart';
import '../../../l10n/app_localizations.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  void _submit() {
    if (_formKey.currentState!.validate()) {
      ref.read(authStateProvider.notifier).login(
            _emailController.text.trim(),
            _passwordController.text,
          );
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);

    // Listen for auth state changes to navigate or show errors
    ref.listen<AsyncValue<void>>(authStateProvider, (previous, next) {
      next.whenOrNull(
        data: (_) {
          // Só navega se estava em loading (evita navegação no init)
          if (previous is AsyncLoading) {
            context.go('/home');
          }
        },
        error: (error, stack) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(error.toString().replaceAll('Exception: ', '')),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
      );
    });

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 60),
                // Logo Placeholder
                Center(
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primaryGold, width: 2),
                    ),
                    child: const Icon(
                      Icons.school_rounded,
                      size: 40,
                      color: AppColors.primaryGold,
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  AppLocalizations.of(context)!.login_welcome,
                  style: Theme.of(context).textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  AppLocalizations.of(context)!.login_subtitle,
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),
                GoldTextField(
                  label: AppLocalizations.of(context)!.login_email,
                  hint: AppLocalizations.of(context)!.login_emailHint,
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.isEmpty || !value.contains('@')) {
                      return AppLocalizations.of(context)!.login_emailError;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                GoldTextField(
                  label: AppLocalizations.of(context)!.login_password,
                  hint: AppLocalizations.of(context)!.login_passwordHint,
                  controller: _passwordController,
                  isPassword: true,
                  validator: (value) {
                    if (value == null || value.isEmpty || value.length < 6) {
                      return AppLocalizations.of(context)!.login_passwordError;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 48),
                GoldButton(
                  text: AppLocalizations.of(context)!.login_submit,
                  isLoading: authState.isLoading,
                  onPressed: _submit,
                ),
                const SizedBox(height: 24),
                // Divider
                Row(
                  children: [
                    Expanded(child: Divider(color: AppColors.surfaceVariant)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        AppLocalizations.of(context)!.login_orContinueWith,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.onSurface,
                            ),
                      ),
                    ),
                    Expanded(child: Divider(color: AppColors.surfaceVariant)),
                  ],
                ),
                const SizedBox(height: 24),
                // Google Sign-In button (desabilitado no web sem clientId configurado)
                if (!kIsWeb) SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: authState.isLoading
                        ? null
                        : () {
                            ref.read(authStateProvider.notifier).loginWithGoogle();
                          },
                    icon: Image.network(
                      'https://www.gstatic.com/firebasejs/ui/2.0.0/images/auth/google.svg',
                      width: 20,
                      height: 20,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.g_mobiledata_rounded,
                        size: 24,
                        color: Colors.white,
                      ),
                    ),
                    label: Text(AppLocalizations.of(context)!.common_google),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.onBackground,
                      side: const BorderSide(color: AppColors.surfaceVariant),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Center(
                  child: TextButton(
                    onPressed: () => context.go('/register'),
                    child: Text(
                      AppLocalizations.of(context)!.login_noAccount,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: AppColors.primaryGold,
                          ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
