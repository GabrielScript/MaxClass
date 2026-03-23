import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'directory_repository.dart';

/// Arvore completa de diretorios do usuario
final directoryTreeProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final repo = ref.watch(directoryRepositoryProvider);
  return repo.getTree();
});

/// Lista flat de diretorios (para selecao em modais)
final directoryListProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final repo = ref.watch(directoryRepositoryProvider);
  return repo.listFlat();
});

/// Sessoes de um diretorio especifico
final directorySessionsProvider =
    FutureProvider.autoDispose.family<Map<String, dynamic>, String>((ref, directoryId) async {
  final repo = ref.watch(directoryRepositoryProvider);
  return repo.getSessions(directoryId);
});

/// Diretorio selecionado atualmente (null = todos)
final selectedDirectoryProvider = StateProvider<String?>((ref) => null);
