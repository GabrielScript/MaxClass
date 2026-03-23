import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/gold_button.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/providers/auth_provider.dart';

final userProfileProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final repo = ref.watch(authRepositoryProvider);
  return repo.getMe();
});

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil'),
        centerTitle: true,
      ),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryGold)),
        error: (err, _) => Center(child: Text('Erro: $err')),
        data: (profile) => SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              // Avatar
              CircleAvatar(
                radius: 48,
                backgroundColor: AppColors.surfaceVariant,
                backgroundImage: profile['avatar_url'] != null
                    ? NetworkImage(profile['avatar_url'])
                    : null,
                child: profile['avatar_url'] == null
                    ? const Icon(Icons.person, size: 48, color: AppColors.primaryGold)
                    : null,
              ),
              const SizedBox(height: 16),
              Text(
                profile['full_name'] ?? 'Usuario',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                profile['email'] ?? '',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.onSurface,
                    ),
              ),
              const SizedBox(height: 8),
              // Subscription badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: _getPlanColor(profile['subscription_plan'] ?? 'free'),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  (profile['subscription_plan'] ?? 'free').toString().toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.onPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              // Settings items
              _buildSettingsTile(
                context,
                icon: Icons.workspace_premium_rounded,
                title: 'Gerenciar Plano',
                subtitle: 'Veja e altere sua assinatura',
                onTap: () => context.go('/subscription'),
              ),
              _buildSettingsTile(
                context,
                icon: Icons.notifications_rounded,
                title: 'Notificacoes',
                subtitle: 'Configurar alertas e lembretes',
                onTap: () {},
              ),
              _buildSettingsTile(
                context,
                icon: Icons.storage_rounded,
                title: 'Armazenamento',
                subtitle: 'Cache e dados offline',
                onTap: () {},
              ),
              _buildSettingsTile(
                context,
                icon: Icons.help_outline_rounded,
                title: 'Ajuda e Suporte',
                subtitle: 'FAQ, contato e feedback',
                onTap: () {},
              ),
              _buildSettingsTile(
                context,
                icon: Icons.info_outline_rounded,
                title: 'Sobre',
                subtitle: 'MaxClass v1.0.0',
                onTap: () {},
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await ref.read(authStateProvider.notifier).logout();
                    if (context.mounted) context.go('/login');
                  },
                  icon: const Icon(Icons.logout_rounded, color: AppColors.error),
                  label: const Text('Sair', style: TextStyle(color: AppColors.error)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.error),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getPlanColor(String plan) {
    switch (plan) {
      case 'pro':
        return AppColors.primaryGold;
      case 'premium':
        return const Color(0xFFE040FB);
      default:
        return AppColors.surfaceVariant;
    }
  }

  Widget _buildSettingsTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primaryGold),
      title: Text(title),
      subtitle: Text(subtitle, style: TextStyle(color: AppColors.onSurface, fontSize: 12)),
      trailing: const Icon(Icons.chevron_right, color: AppColors.onSurface),
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
    );
  }
}
