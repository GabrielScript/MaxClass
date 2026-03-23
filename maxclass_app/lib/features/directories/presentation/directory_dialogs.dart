import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

/// Dialog para criar um novo diretorio
Future<String?> showCreateDirectoryDialog(BuildContext context, {String? parentName}) async {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(
        parentName != null ? 'Novo sub-diretorio em "$parentName"' : 'Novo Diretorio',
        style: const TextStyle(color: AppColors.onBackground),
      ),
      content: TextField(
        controller: controller,
        autofocus: true,
        style: const TextStyle(color: AppColors.onBackground),
        decoration: const InputDecoration(
          hintText: 'Nome do diretorio',
          hintStyle: TextStyle(color: AppColors.onSurface),
        ),
        onSubmitted: (value) {
          if (value.trim().isNotEmpty) Navigator.of(ctx).pop(value.trim());
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancelar', style: TextStyle(color: AppColors.onSurface)),
        ),
        TextButton(
          onPressed: () {
            final name = controller.text.trim();
            if (name.isNotEmpty) Navigator.of(ctx).pop(name);
          },
          child: const Text('Criar', style: TextStyle(color: AppColors.primaryGold)),
        ),
      ],
    ),
  );
}

/// Dialog para renomear um diretorio
Future<String?> showRenameDirectoryDialog(BuildContext context, String currentName) async {
  final controller = TextEditingController(text: currentName);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Renomear Diretorio', style: TextStyle(color: AppColors.onBackground)),
      content: TextField(
        controller: controller,
        autofocus: true,
        style: const TextStyle(color: AppColors.onBackground),
        decoration: const InputDecoration(
          hintText: 'Novo nome',
          hintStyle: TextStyle(color: AppColors.onSurface),
        ),
        onSubmitted: (value) {
          if (value.trim().isNotEmpty) Navigator.of(ctx).pop(value.trim());
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancelar', style: TextStyle(color: AppColors.onSurface)),
        ),
        TextButton(
          onPressed: () {
            final name = controller.text.trim();
            if (name.isNotEmpty) Navigator.of(ctx).pop(name);
          },
          child: const Text('Renomear', style: TextStyle(color: AppColors.primaryGold)),
        ),
      ],
    ),
  );
}

/// Dialog para confirmar exclusao de diretorio
Future<bool> showDeleteDirectoryDialog(BuildContext context, String name) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Deletar Diretorio', style: TextStyle(color: AppColors.onBackground)),
      content: Text(
        'Tem certeza que deseja deletar "$name"?\n\nSub-diretorios serao deletados. Aulas serao mantidas sem diretorio.',
        style: const TextStyle(color: AppColors.onSurface),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancelar', style: TextStyle(color: AppColors.onSurface)),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Deletar', style: TextStyle(color: AppColors.error)),
        ),
      ],
    ),
  );
  return result ?? false;
}
