import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/session_repository.dart';

final sessionsProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final repo = ref.watch(sessionRepositoryProvider);
  return repo.listSessions(limit: 50);
});

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionsAsync = ref.watch(sessionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Minhas Aulas'),
        centerTitle: false,
        actions: [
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
                  'Erro ao carregar sessoes',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => ref.invalidate(sessionsProvider),
                  child: const Text('Tentar novamente',
                      style: TextStyle(color: AppColors.primaryGold)),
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
                      'Nenhuma aula gravada ainda',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Toque no botao + para gravar sua primeira aula',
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
                return _SessionCard(session: session);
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
              break; // Already on home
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
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Inicio'),
          BottomNavigationBarItem(icon: Icon(Icons.mic_rounded), label: 'Gravar'),
          BottomNavigationBarItem(icon: Icon(Icons.workspace_premium_rounded), label: 'Planos'),
          BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Perfil'),
        ],
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  final Map<String, dynamic> session;

  const _SessionCard({required this.session});

  @override
  Widget build(BuildContext context) {
    final status = session['status'] ?? 'created';
    final title = session['title'] ?? 'Sessao sem titulo';
    final progress = (session['progress_pct'] ?? 0.0).toDouble();
    final createdAt = session['created_at'] != null
        ? DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(session['created_at']))
        : '';
    final sessionId = session['id']?.toString() ?? '';

    final isProcessing = !['completed', 'failed', 'created'].contains(status);

    return Card(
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
                session['error_message'] ?? 'Erro no processamento',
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
        trailing: status == 'completed'
            ? const Icon(Icons.chevron_right, color: AppColors.primaryGold)
            : null,
        onTap: status == 'completed'
            ? () => context.push('/study/$sessionId')
            : null,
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
