import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../data/directory_providers.dart';
import '../data/directory_repository.dart';
import 'directory_dialogs.dart';

class DirectoryTreeWidget extends ConsumerWidget {
  final void Function(String directoryId, String directoryName) onDirectoryTap;

  const DirectoryTreeWidget({super.key, required this.onDirectoryTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final treeAsync = ref.watch(directoryTreeProvider);

    return treeAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator(color: AppColors.primaryGold, strokeWidth: 2)),
      ),
      error: (err, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: Text('Erro ao carregar', style: TextStyle(color: AppColors.error, fontSize: 12)),
      ),
      data: (tree) {
        if (tree.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'Nenhum diretorio criado',
              style: TextStyle(color: AppColors.onSurface, fontSize: 13),
            ),
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: tree.map((node) => _DirectoryNode(
            node: node,
            depth: 0,
            onDirectoryTap: onDirectoryTap,
          )).toList(),
        );
      },
    );
  }
}

class _DirectoryNode extends ConsumerWidget {
  final Map<String, dynamic> node;
  final int depth;
  final void Function(String directoryId, String directoryName) onDirectoryTap;

  const _DirectoryNode({
    required this.node,
    required this.depth,
    required this.onDirectoryTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final children = (node['children'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final name = node['name'] as String? ?? '';
    final id = node['id']?.toString() ?? '';
    final sessionCount = node['session_count'] as int? ?? 0;
    final hasChildren = children.isNotEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: () => onDirectoryTap(id, name),
          onLongPress: () => _showContextMenu(context, ref, id, name),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: EdgeInsets.only(
              left: 16.0 + (depth * 20.0),
              right: 8,
              top: 4,
              bottom: 4,
            ),
            child: Row(
              children: [
                Icon(
                  hasChildren ? Icons.folder_open_rounded : Icons.folder_rounded,
                  size: 20,
                  color: AppColors.primaryGold,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(
                      color: AppColors.onBackground,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (sessionCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$sessionCount',
                      style: TextStyle(color: AppColors.onSurface, fontSize: 11),
                    ),
                  ),
              ],
            ),
          ),
        ),
        ...children.map((child) => _DirectoryNode(
          node: child,
          depth: depth + 1,
          onDirectoryTap: onDirectoryTap,
        )),
      ],
    );
  }

  void _showContextMenu(BuildContext context, WidgetRef ref, String id, String name) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 32,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.create_new_folder_rounded, color: AppColors.primaryGold),
              title: const Text('Novo sub-diretorio'),
              minLeadingWidth: 24,
              onTap: () async {
                Navigator.of(ctx).pop();
                final newName = await showCreateDirectoryDialog(context, parentName: name);
                if (newName != null) {
                  final repo = ref.read(directoryRepositoryProvider);
                  await repo.create(name: newName, parentId: id);
                  ref.invalidate(directoryTreeProvider);
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_rounded, color: AppColors.primaryGold),
              title: const Text('Renomear'),
              minLeadingWidth: 24,
              onTap: () async {
                Navigator.of(ctx).pop();
                final newName = await showRenameDirectoryDialog(context, name);
                if (newName != null) {
                  final repo = ref.read(directoryRepositoryProvider);
                  await repo.update(id, name: newName);
                  ref.invalidate(directoryTreeProvider);
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_rounded, color: AppColors.error),
              title: const Text('Deletar', style: TextStyle(color: AppColors.error)),
              minLeadingWidth: 24,
              onTap: () async {
                Navigator.of(ctx).pop();
                final confirmed = await showDeleteDirectoryDialog(context, name);
                if (confirmed) {
                  final repo = ref.read(directoryRepositoryProvider);
                  await repo.delete(id);
                  ref.invalidate(directoryTreeProvider);
                }
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
