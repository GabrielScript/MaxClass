import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'chat_repository.dart';

/// Modelo de mensagem do chat
class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final List<String>? sources;

  ChatMessage({
    required this.text,
    required this.isUser,
    DateTime? timestamp,
    this.sources,
  }) : timestamp = timestamp ?? DateTime.now();
}

/// Estado do chat (mensagens + loading)
class ChatState {
  final List<ChatMessage> messages;
  final bool isLoading;

  const ChatState({this.messages = const [], this.isLoading = false});

  ChatState copyWith({List<ChatMessage>? messages, bool? isLoading}) {
    return ChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

/// Notifier para gerenciar o estado do chat
class ChatNotifier extends StateNotifier<ChatState> {
  final ChatRepository _repo;
  final String? sessionId;
  final String? directoryId;

  ChatNotifier(this._repo, {this.sessionId, this.directoryId}) : super(const ChatState());

  Future<void> sendMessage(String question) async {
    if (question.trim().isEmpty) return;

    state = state.copyWith(
      messages: [
        ...state.messages,
        ChatMessage(text: question.trim(), isUser: true),
      ],
      isLoading: true,
    );

    try {
      final result = await _repo.ask(
        question.trim(),
        sessionId: sessionId,
        directoryId: directoryId,
      );

      final answer = result['answer'] ?? 'Sem resposta';
      final rawSources = result['sources'] as List? ?? [];
      final sources = rawSources
          .map((s) => s is String ? s : (s is Map ? (s['session_id'] ?? s.toString()) : s.toString()))
          .cast<String>()
          .toList();

      state = state.copyWith(
        messages: [
          ...state.messages,
          ChatMessage(text: answer, isUser: false, sources: sources),
        ],
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        messages: [
          ...state.messages,
          ChatMessage(
            text: 'Erro: ${e.toString().replaceAll("Exception: ", "")}',
            isUser: false,
          ),
        ],
        isLoading: false,
      );
    }
  }

  void clearMessages() {
    state = const ChatState();
  }
}

/// Chat global (todos os diretorios)
final globalChatProvider = StateNotifierProvider.autoDispose<ChatNotifier, ChatState>((ref) {
  final repo = ref.watch(chatRepositoryProvider);
  return ChatNotifier(repo);
});

/// Chat por diretorio
final directoryChatProvider =
    StateNotifierProvider.autoDispose.family<ChatNotifier, ChatState, String>((ref, directoryId) {
  final repo = ref.watch(chatRepositoryProvider);
  return ChatNotifier(repo, directoryId: directoryId);
});

/// Chat por sessao
final sessionChatProvider =
    StateNotifierProvider.autoDispose.family<ChatNotifier, ChatState, String>((ref, sessionId) {
  final repo = ref.watch(chatRepositoryProvider);
  return ChatNotifier(repo, sessionId: sessionId);
});
