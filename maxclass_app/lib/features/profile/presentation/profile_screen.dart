import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../shared/widgets/gold_button.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../l10n/app_localizations.dart';

final userProfileProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final repo = ref.watch(authRepositoryProvider);
  return repo.getMe();
});

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.profile_title),
        centerTitle: true,
      ),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryGold)),
        error: (err, _) => Center(child: Text(l10n.common_error(err.toString()))),
        data: (profile) => SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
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
                profile['full_name'] ?? l10n.profile_userFallback,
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
              _buildThemeToggle(context, ref),
              const Divider(height: 1),
              _buildSettingsTile(
                context,
                icon: Icons.workspace_premium_rounded,
                title: l10n.profile_managePlan,
                subtitle: l10n.profile_managePlanSub,
                onTap: () => context.go('/subscription'),
              ),
              _buildSettingsTile(
                context,
                icon: Icons.notifications_rounded,
                title: l10n.profile_notifications,
                subtitle: l10n.profile_notificationsSub,
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(l10n.profile_notificationsComingSoon),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
              _buildSettingsTile(
                context,
                icon: Icons.storage_rounded,
                title: l10n.profile_storage,
                subtitle: l10n.profile_storageSub,
                onTap: () => _showStorageSheet(context),
              ),
              _buildSettingsTile(
                context,
                icon: Icons.help_outline_rounded,
                title: l10n.profile_help,
                subtitle: l10n.profile_helpSub,
                onTap: () => _showHelpSheet(context),
              ),
              _buildSettingsTile(
                context,
                icon: Icons.info_outline_rounded,
                title: l10n.profile_about,
                subtitle: l10n.profile_aboutVersion,
                onTap: () => _showAboutSheet(context),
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
                  label: Text(l10n.profile_logout, style: const TextStyle(color: AppColors.error)),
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

  Widget _buildThemeToggle(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    final l10n = AppLocalizations.of(context)!;

    return ListTile(
      leading: Icon(
        isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
        color: AppColors.primaryGold,
      ),
      title: Text(l10n.profile_appearance),
      subtitle: Text(
        isDark ? l10n.profile_themeDark : l10n.profile_themeLight,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurface,
          fontSize: 12,
        ),
      ),
      trailing: Switch.adaptive(
        value: isDark,
        activeColor: AppColors.primaryGold,
        onChanged: (_) => ref.read(themeModeProvider.notifier).toggle(),
      ),
      contentPadding: EdgeInsets.zero,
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
      subtitle: Text(subtitle, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 12)),
      trailing: Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.onSurface),
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
    );
  }

  void _showStorageSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => const _StorageSheet(),
    );
  }

  void _showHelpSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (_, scrollController) => _HelpSheet(scrollController: scrollController),
      ),
    );
  }

  void _showAboutSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => const _AboutSheet(),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Storage Sheet
// ═══════════════════════════════════════════════════════════════════════════

class _StorageSheet extends StatefulWidget {
  const _StorageSheet();

  @override
  State<_StorageSheet> createState() => _StorageSheetState();
}

class _StorageSheetState extends State<_StorageSheet> {
  int _cacheBytes = 0;
  bool _isCalculating = true;
  bool _isClearing = false;

  @override
  void initState() {
    super.initState();
    _calculateCache();
  }

  Future<void> _calculateCache() async {
    try {
      final tempDir = await getTemporaryDirectory();
      final cacheDir = await _dirSize(tempDir);

      final docsDir = await getApplicationDocumentsDirectory();
      int audioChunksSize = 0;
      if (await docsDir.exists()) {
        await for (final entity in docsDir.list()) {
          if (entity is File && entity.path.contains('maxclass_chunk_')) {
            audioChunksSize += await entity.length();
          }
        }
      }

      if (mounted) {
        setState(() {
          _cacheBytes = cacheDir + audioChunksSize;
          _isCalculating = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isCalculating = false);
    }
  }

  Future<int> _dirSize(Directory dir) async {
    int total = 0;
    try {
      if (await dir.exists()) {
        await for (final entity in dir.list(recursive: true, followLinks: false)) {
          if (entity is File) {
            total += await entity.length();
          }
        }
      }
    } catch (_) {}
    return total;
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  Future<void> _clearCache() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _isClearing = true);
    try {
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        await for (final entity in tempDir.list()) {
          try {
            if (entity is File) {
              await entity.delete();
            } else if (entity is Directory) {
              await entity.delete(recursive: true);
            }
          } catch (_) {}
        }
      }

      final docsDir = await getApplicationDocumentsDirectory();
      if (await docsDir.exists()) {
        await for (final entity in docsDir.list()) {
          if (entity is File && entity.path.contains('maxclass_chunk_')) {
            try {
              await entity.delete();
            } catch (_) {}
          }
        }
      }

      if (mounted) {
        setState(() {
          _cacheBytes = 0;
          _isClearing = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.storage_clearSuccess),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isClearing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.storage_clearError(e.toString())),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32, height: 4,
              decoration: BoxDecoration(color: AppColors.surfaceVariant, borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 20),
            Text(l10n.storage_title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 24),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48, height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.primaryGold.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.folder_rounded, color: AppColors.primaryGold),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.storage_cacheLabel, style: Theme.of(context).textTheme.titleSmall),
                        const SizedBox(height: 4),
                        _isCalculating
                            ? Text(l10n.storage_calculating, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.onSurface))
                            : Text(
                                _formatBytes(_cacheBytes),
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: AppColors.primaryGold,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Text(
              l10n.storage_info,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.onSurface),
            ),
            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: (_isCalculating || _isClearing || _cacheBytes == 0) ? null : _clearCache,
                icon: _isClearing
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.error))
                    : const Icon(Icons.delete_sweep_rounded, color: AppColors.error),
                label: Text(
                  _isClearing ? l10n.storage_clearing : l10n.storage_clearButton,
                  style: TextStyle(color: (_isCalculating || _isClearing || _cacheBytes == 0) ? AppColors.onSurface : AppColors.error),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: (_isCalculating || _isClearing || _cacheBytes == 0) ? AppColors.surfaceVariant : AppColors.error),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Help & Support Sheet
// ═══════════════════════════════════════════════════════════════════════════

class _HelpSheet extends StatelessWidget {
  final ScrollController scrollController;
  const _HelpSheet({required this.scrollController});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final faqs = [
      {'q': l10n.faq_q1, 'a': l10n.faq_a1},
      {'q': l10n.faq_q2, 'a': l10n.faq_a2},
      {'q': l10n.faq_q3, 'a': l10n.faq_a3},
      {'q': l10n.faq_q4, 'a': l10n.faq_a4},
      {'q': l10n.faq_q5, 'a': l10n.faq_a5},
      {'q': l10n.faq_q6, 'a': l10n.faq_a6},
    ];

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        Center(
          child: Container(
            width: 32, height: 4,
            decoration: BoxDecoration(color: AppColors.surfaceVariant, borderRadius: BorderRadius.circular(2)),
          ),
        ),
        const SizedBox(height: 20),
        Text(l10n.help_title, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: 24),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primaryGold.withOpacity(0.1), AppColors.primaryGold.withOpacity(0.05)],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primaryGold.withOpacity(0.3)),
          ),
          child: Column(
            children: [
              const Icon(Icons.support_agent_rounded, color: AppColors.primaryGold, size: 32),
              const SizedBox(height: 8),
              Text(l10n.help_needHelp, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(
                l10n.help_contactUs,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.onSurface),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _launchEmail(context),
                      icon: const Icon(Icons.email_rounded, size: 18),
                      label: Text(l10n.help_email, style: const TextStyle(fontSize: 13)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryGold,
                        side: const BorderSide(color: AppColors.primaryGold),
                        minimumSize: const Size(0, 40),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _launchWhatsApp(context),
                      icon: const Icon(Icons.chat_rounded, size: 18),
                      label: Text(l10n.help_whatsapp, style: const TextStyle(fontSize: 13)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.green,
                        side: const BorderSide(color: Colors.green),
                        minimumSize: const Size(0, 40),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        Text(
          l10n.help_faqTitle,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.onSurface,
                letterSpacing: 1.5,
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 12),

        ...faqs.map((faq) => _FaqTile(question: faq['q']!, answer: faq['a']!)),
      ],
    );
  }

  Future<void> _launchEmail(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final uri = Uri(
      scheme: 'mailto',
      path: 'suporte@maxclass.com.br',
      queryParameters: {'subject': 'Alepha App Support'},
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.help_emailError), behavior: SnackBarBehavior.floating),
      );
    }
  }

  Future<void> _launchWhatsApp(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final uri = Uri.parse('https://wa.me/5500000000000?text=Hello,%20I%20need%20help%20with%20Alepha');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.help_whatsappError), behavior: SnackBarBehavior.floating),
      );
    }
  }
}

class _FaqTile extends StatefulWidget {
  final String question;
  final String answer;
  const _FaqTile({required this.question, required this.answer});

  @override
  State<_FaqTile> createState() => _FaqTileState();
}

class _FaqTileState extends State<_FaqTile> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: AppColors.surfaceVariant,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: InkWell(
        onTap: () => setState(() => _expanded = !_expanded),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.question,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(fontSize: 14),
                    ),
                  ),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(Icons.expand_more, color: AppColors.onSurface, size: 20),
                  ),
                ],
              ),
              AnimatedCrossFade(
                firstChild: const SizedBox.shrink(),
                secondChild: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    widget.answer,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.onSurface,
                          height: 1.5,
                        ),
                  ),
                ),
                crossFadeState: _expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 200),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// About Sheet
// ═══════════════════════════════════════════════════════════════════════════

class _AboutSheet extends StatelessWidget {
  const _AboutSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32, height: 4,
              decoration: BoxDecoration(color: AppColors.surfaceVariant, borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 24),

            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                gradient: AppColors.goldGradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.school_rounded, color: AppColors.onPrimary, size: 36),
            ),
            const SizedBox(height: 16),
            Text('Alepha', style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: AppColors.primaryGold)),
            const SizedBox(height: 4),
            Text(l10n.about_version, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.onSurface)),
            const SizedBox(height: 20),

            Text(
              l10n.about_description,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.onSurface, height: 1.5),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            _AboutItem(
              icon: Icons.description_rounded,
              label: l10n.about_terms,
              onTap: () => _launchUrl(context, 'https://maxclass.com.br/termos'),
            ),
            _AboutItem(
              icon: Icons.privacy_tip_rounded,
              label: l10n.about_privacy,
              onTap: () => _launchUrl(context, 'https://maxclass.com.br/privacidade'),
            ),
            _AboutItem(
              icon: Icons.gavel_rounded,
              label: l10n.about_licenses,
              onTap: () => showLicensePage(
                context: context,
                applicationName: 'Alepha',
                applicationVersion: '1.0.0',
                applicationIcon: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Container(
                    width: 48, height: 48,
                    decoration: BoxDecoration(
                      gradient: AppColors.goldGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.school_rounded, color: AppColors.onPrimary, size: 24),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.about_copyright,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.onSurface, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _launchUrl(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

class _AboutItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _AboutItem({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primaryGold, size: 20),
      title: Text(label, style: Theme.of(context).textTheme.bodyMedium),
      trailing: const Icon(Icons.open_in_new, color: AppColors.onSurface, size: 16),
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
      dense: true,
      visualDensity: VisualDensity.compact,
    );
  }
}
