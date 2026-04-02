import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../data/directory_providers.dart';
import '../data/directory_repository.dart';
import 'directory_dialogs.dart';

/// Tela dedicada de um diretorio: mostra sub-diretorios e sessoes.
class DirectoryScreen extends ConsumerWidget {
  final String directoryId;

  const DirectoryScreen({super.key, required this.directoryId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final treeAsync = ref.watch(directoryTreeProvider);
    final sessionsAsync = ref.watch(directorySessionsProvider(directoryId));

    // Encontra o nó do diretório atual na árvore
    final dirNode = treeAsync.whenOrNull(data: (tree) => _findNode(tree, directoryId));
    final dirName = dirNode?['name'] as String? ?? 'Diretorio';
    final children = (dirNode?['children'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text(dirName),
        actions: [
          // Chat do diretório
          IconButton(
            icon: const Icon(Icons.auto_awesome_rounded),
            tooltip: 'Chat IA deste diretorio',
            onPressed: () => context.push('/directory/$directoryId/chat', extra: dirName),
          ),
          // Menu de ações do diretório
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            color: AppColors.surface,
            onSelected: (action) => _onMenuAction(context, ref, action, dirName),
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'add_sub',
                child: ListTile(
                  leading: Icon(Icons.create_new_folder_rounded, color: AppColors.primaryGold, size: 20),
                  title: Text('Novo sub-diretorio', style: TextStyle(fontSize: 14)),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'rename',
                child: ListTile(
                  leading: Icon(Icons.edit_rounded, color: AppColors.primaryGold, size: 20),
                  title: Text('Renomear', style: TextStyle(fontSize: 14)),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  leading: Icon(Icons.delete_rounded, color: AppColors.error, size: 20),
                  title: Text('Deletar', style: TextStyle(color: AppColors.error, fontSize: 14)),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primaryGold,
        onRefresh: () async {
          ref.invalidate(directoryTreeProvider);
          ref.invalidate(directorySessionsProvider(directoryId));
        },
        child: CustomScrollView(
          slivers: [
            // ── Sub-diretorios ────────────────────────────────────────
            if (children.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    'SUB-DIRETORIOS',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.onSurface,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 200,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1.6,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final child = children[index];
                      return _SubDirectoryCard(
                        node: child,
                        onTap: () {
                          final childId = child['id']?.toString() ?? '';
                          context.push('/directory/$childId');
                        },
                      );
                    },
                    childCount: children.length,
                  ),
                ),
              ),
            ],

            // ── Sessoes (aulas) ──────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                child: Row(
                  children: [
                    Text(
                      'AULAS',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.onSurface,
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const Spacer(),
                    sessionsAsync.whenOrNull(
                      data: (data) {
                        final total = data['total'] ?? 0;
                        return Text(
                          '$total aula${total != 1 ? 's' : ''}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.onSurface),
                        );
                      },
                    ) ?? const SizedBox.shrink(),
                  ],
                ),
              ),
            ),
            sessionsAsync.when(
              loading: () => const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator(color: AppColors.primaryGold)),
              ),
              error: (err, _) => SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.cloud_off, size: 48, color: AppColors.onSurface),
                      const SizedBox(height: 16),
                      Text('Erro ao carregar aulas', style: Theme.of(context).textTheme.bodyLarge),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => ref.invalidate(directorySessionsProvider(directoryId)),
                        child: const Text('Tentar novamente', style: TextStyle(color: AppColors.primaryGold)),
                      ),
                    ],
                  ),
                ),
              ),
              data: (data) {
                final items = (data['items'] as List?) ?? [];

                if (items.isEmpty && children.isEmpty) {
                  return SliverFillRemaining(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.folder_open_rounded,
                              size: 64, color: AppColors.onSurface.withOpacity(0.5)),
                          const SizedBox(height: 16),
                          Text('Diretorio vazio', style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 8),
                          Text(
                            'Grave uma aula ou crie um sub-diretorio',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.onSurface),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (items.isEmpty) {
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          'Nenhuma aula neste diretorio',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.onSurface),
                        ),
                      ),
                    ),
                  );
                }

                return SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final session = items[index] as Map<String, dynamic>;
                        return _SessionTile(session: session);
                      },
                      childCount: items.length,
                    ),
                  ),
                );
              },
            ),

            // Padding inferior
            const SliverToBoxAdapter(child: SizedBox(height: 80)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/record', extra: {
          'directoryId': directoryId,
          'directoryName': dirName,
        }),
        backgroundColor: AppColors.primaryGold,
        foregroundColor: AppColors.onPrimary,
        icon: const Icon(Icons.mic),
        label: const Text('Gravar'),
      ),
    );
  }

  /// Busca recursiva de um nó na árvore
  Map<String, dynamic>? _findNode(List<Map<String, dynamic>> tree, String id) {
    for (final node in tree) {
      if (node['id']?.toString() == id) return node;
      final children = (node['children'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      final found = _findNode(children, id);
      if (found != null) return found;
    }
    return null;
  }

  Future<void> _onMenuAction(BuildContext context, WidgetRef ref, String action, String name) async {
    final repo = ref.read(directoryRepositoryProvider);

    switch (action) {
      case 'add_sub':
        final newName = await showCreateDirectoryDialog(context, parentName: name);
        if (newName != null) {
          await repo.create(name: newName, parentId: directoryId);
          ref.invalidate(directoryTreeProvider);
        }
        break;
      case 'rename':
        final newName = await showRenameDirectoryDialog(context, name);
        if (newName != null) {
          await repo.update(directoryId, name: newName);
          ref.invalidate(directoryTreeProvider);
        }
        break;
      case 'delete':
        final confirmed = await showDeleteDirectoryDialog(context, name);
        if (confirmed && context.mounted) {
          await repo.delete(directoryId);
          ref.invalidate(directoryTreeProvider);
          if (context.mounted) context.pop();
        }
        break;
    }
  }
}

// ── Sub-directory card ───────────────────────────────────────────────────

class _SubDirectoryCard extends StatelessWidget {
  final Map<String, dynamic> node;
  final VoidCallback onTap;

  const _SubDirectoryCard({required this.node, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final name = node['name'] as String? ?? '';
    final sessionCount = node['session_count'] as int? ?? 0;
    final childCount = (node['children'] as List?)?.length ?? 0;

    return Card(
      color: AppColors.surface,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.folder_rounded, color: AppColors.primaryGold, size: 28),
              const SizedBox(height: 8),
              Text(
                name,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(color: AppColors.onBackground),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                '${sessionCount} aula${sessionCount != 1 ? 's' : ''}'
                '${childCount > 0 ? ' · $childCount sub' : ''}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.onSurface,
                      fontSize: 11,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Session tile ─────────────────────────────────────────────────────────

class _SessionTile extends StatelessWidget {
  final Map<String, dynamic> session;

  const _SessionTile({required this.session});

  @override
  Widget build(BuildContext context) {
    final status = session['status'] ?? 'created';
    final title = session['title'] ?? 'Sessao sem titulo';
    final sessionId = session['id']?.toString() ?? '';
    final createdAt = session['created_at'] != null
        ? DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(session['created_at']))
        : '';
    final isCompleted = status == 'completed';
    final isFailed = status == 'failed';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: AppColors.surface,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: _statusColor(status).withOpacity(0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(_statusIcon(status), color: _statusColor(status), size: 22),
        ),
        title: Text(
          title,
          style: Theme.of(context).textTheme.titleSmall,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          isFailed ? (session['error_message'] ?? 'Erro') : createdAt,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: isFailed ? AppColors.error : AppColors.onSurface,
                fontSize: 12,
              ),
        ),
        trailing: isCompleted
            ? const Icon(Icons.chevron_right, color: AppColors.primaryGold)
            : null,
        onTap: isCompleted ? () => context.push('/study/$sessionId') : null,
      ),
    );
  }

  Color _statusColor(String status) {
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

  IconData _statusIcon(String status) {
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
