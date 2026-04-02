import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../l10n/app_localizations.dart';
import '../../directories/presentation/app_drawer.dart';
import '../data/session_repository.dart';

final sessionsProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final repo = ref.watch(sessionRepositoryProvider);
  return repo.listSessions(limit: 50);
});

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) ref.invalidate(sessionsProvider);
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _deleteSession(String sessionId, String title) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.home_deleteTitle),
        content: Text(l10n.home_deleteConfirm(title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.home_cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(l10n.home_delete),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final repo = ref.read(sessionRepositoryProvider);
      await repo.deleteSession(sessionId);
      ref.invalidate(sessionsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.home_deleted),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.home_deleteError(e.toString().replaceAll("Exception: ", ""))),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionsAsync = ref.watch(sessionsProvider);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: Text(l10n.home_title),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.chat_rounded),
            tooltip: l10n.home_chatGlobal,
            onPressed: () => context.push('/chat'),
          ),
          IconButton(
            icon: const Icon(Icons.person_outline_rounded),
            onPressed: () => context.push('/profile'),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primaryGold,
        onRefresh: () async {
          ref.invalidate(sessionsProvider);
        },
        child: sessionsAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primaryGold),
          ),
          error: (err, _) => Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.cloud_off, size: 48, color: AppColors.onSurface),
                const SizedBox(height: 16),
                Text(
                  l10n.home_loadError,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => ref.invalidate(sessionsProvider),
                  child: Text(l10n.home_retry,
                      style: const TextStyle(color: AppColors.primaryGold)),
                ),
              ],
            ),
          ),
          data: (data) {
            final items = data['items'] as List? ?? [];

            if (items.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.mic_none_rounded, size: 64, color: AppColors.onSurface.withOpacity(0.5)),
                    const SizedBox(height: 16),
                    Text(
                      l10n.home_empty,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.home_emptyHint,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.onSurface,
                          ),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final session = items[index] as Map<String, dynamic>;
                return _SessionCard(
                  session: session,
                  onDelete: () => _deleteSession(
                    session['id']?.toString() ?? '',
                    session['title'] ?? l10n.home_untitled,
                  ),
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/record'),
        backgroundColor: AppColors.primaryGold,
        foregroundColor: AppColors.onPrimary,
        child: const Icon(Icons.mic),
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.primaryGold,
        unselectedItemColor: AppColors.onSurface,
        currentIndex: 0,
        onTap: (index) {
          switch (index) {
            case 0:
              break;
            case 1:
              context.push('/record');
              break;
            case 2:
              context.push('/subscription');
              break;
            case 3:
              context.push('/profile');
              break;
          }
        },
        items: [
          BottomNavigationBarItem(icon: const Icon(Icons.home_rounded), label: l10n.nav_home),
          BottomNavigationBarItem(icon: const Icon(Icons.mic_rounded), label: l10n.nav_record),
          BottomNavigationBarItem(icon: const Icon(Icons.workspace_premium_rounded), label: l10n.nav_plans),
          BottomNavigationBarItem(icon: const Icon(Icons.person_rounded), label: l10n.nav_profile),
        ],
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  final Map<String, dynamic> session;
  final VoidCallback onDelete;

  const _SessionCard({required this.session, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final status = session['status'] ?? 'created';
    final title = session['title'] ?? l10n.home_untitled;
    final progress = (session['progress_pct'] ?? 0.0).toDouble();
    final createdAt = session['created_at'] != null
        ? DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(session['created_at']))
        : '';
    final sessionId = session['id']?.toString() ?? '';

    final isProcessing = !['completed', 'failed', 'created'].contains(status);

    return Dismissible(
      key: ValueKey(sessionId),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        onDelete();
        return false;
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_rounded, color: Colors.white),
      ),
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: ListTile(
          contentPadding: const EdgeInsets.all(16),
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _getStatusColor(status).withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(_getStatusIcon(status), color: _getStatusColor(status)),
          ),
          title: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(createdAt, style: Theme.of(context).textTheme.bodySmall),
              if (isProcessing) ...[
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: progress / 100,
                  backgroundColor: AppColors.surfaceVariant,
                  valueColor: const AlwaysStoppedAnimation(AppColors.primaryGold),
                ),
                const SizedBox(height: 4),
                Text(
                  '${progress.toInt()}% - ${session['current_step'] ?? status}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.primaryGold,
                        fontSize: 11,
                      ),
                ),
              ],
              if (status == 'failed') ...[
                const SizedBox(height: 4),
                Text(
                  session['error_message'] ?? l10n.home_processingError,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.error,
                        fontSize: 11,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
          trailing: PopupMenuButton<String>(
            icon: Icon(
              Icons.more_vert,
              color: status == 'completed' ? AppColors.primaryGold : AppColors.onSurface,
            ),
            onSelected: (value) {
              if (value == 'open' && status == 'completed') {
                context.push('/study/$sessionId');
              } else if (value == 'delete') {
                onDelete();
              }
            },
            itemBuilder: (_) => [
              if (status == 'completed')
                PopupMenuItem(value: 'open', child: Text(l10n.home_open)),
              PopupMenuItem(
                value: 'delete',
                child: Text(l10n.home_delete, style: const TextStyle(color: AppColors.error)),
              ),
            ],
          ),
          onTap: status == 'completed'
              ? () => context.push('/study/$sessionId')
              : null,
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'completed':
        return Colors.green;
      case 'failed':
        return AppColors.error;
      case 'created':
        return AppColors.onSurface;
      default:
        return AppColors.primaryGold;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'completed':
        return Icons.check_circle_rounded;
      case 'failed':
        return Icons.error_rounded;
      case 'created':
        return Icons.pending_rounded;
      default:
        return Icons.sync_rounded;
    }
  }
}
