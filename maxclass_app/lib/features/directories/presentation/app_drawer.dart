import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/data/auth_repository.dart';
import '../../profile/presentation/profile_screen.dart';
import '../data/directory_providers.dart';
import '../data/directory_repository.dart';
import 'directory_dialogs.dart';
import 'directory_tree_widget.dart';

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);

    return Drawer(
      backgroundColor: AppColors.background,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header: App + User Info ───────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: AppColors.goldGradient,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.school_rounded, color: AppColors.onPrimary, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'MaxClass',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: AppColors.primaryGold,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        profileAsync.whenOrNull(
                          data: (p) => Text(
                            p['full_name'] ?? p['email'] ?? '',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.onSurface),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ) ?? const SizedBox.shrink(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: AppColors.surfaceVariant, height: 24),

            // ── Inicio ─────────────────────────────────────────
            _DrawerItem(
              icon: Icons.home_rounded,
              label: 'Inicio',
              onTap: () {
                ref.read(selectedDirectoryProvider.notifier).state = null;
                Navigator.of(context).pop();
                context.go('/home');
              },
            ),

            // ── Gravar / Anexar Aula ────────────────────────────
            _DrawerItem(
              icon: Icons.mic_rounded,
              label: 'Gravar Aula',
              onTap: () {
                Navigator.of(context).pop();
                context.push('/record');
              },
            ),

            const Divider(color: AppColors.surfaceVariant, height: 16),

            // ── Section: Diretorios ──────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 16, 4),
              child: Row(
                children: [
                  Text(
                    'DIRETORIOS',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.onSurface,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 32,
                    height: 32,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.add_rounded, size: 18, color: AppColors.primaryGold),
                      tooltip: 'Novo diretorio',
                      onPressed: () async {
                        final name = await showCreateDirectoryDialog(context);
                        if (name != null) {
                          final repo = ref.read(directoryRepositoryProvider);
                          await repo.create(name: name);
                          ref.invalidate(directoryTreeProvider);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),

            // ── Directory Tree ──────────────────────────────────
            Expanded(
              child: SingleChildScrollView(
                child: DirectoryTreeWidget(
                  onDirectoryTap: (dirId, dirName) {
                    Navigator.of(context).pop();
                    context.push('/directory/$dirId');
                  },
                ),
              ),
            ),

            const Divider(color: AppColors.surfaceVariant, height: 16),

            // ── Chat Global ────────────────────────────────────
            _DrawerItem(
              icon: Icons.chat_rounded,
              label: 'Chat Global',
              onTap: () {
                Navigator.of(context).pop();
                context.push('/chat');
              },
            ),

            // ── Perfil ─────────────────────────────────────────
            _DrawerItem(
              icon: Icons.person_rounded,
              label: 'Perfil',
              onTap: () {
                Navigator.of(context).pop();
                context.push('/profile');
              },
            ),

            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primaryGold, size: 22),
            const SizedBox(width: 16),
            Text(
              label,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.onBackground,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
