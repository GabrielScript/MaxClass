import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../data/chat_providers.dart';

/// Tela de chat reutilizavel.
/// - Sem parametros: chat global (RAG em todos os materiais)
/// - Com [directoryId]: chat do diretorio (RAG no diretorio + sub-diretorios)
/// - Com [sessionId]: chat da sessao especifica
class ChatScreen extends ConsumerStatefulWidget {
  final String? directoryId;
  final String? directoryName;
  final String? sessionId;

  const ChatScreen({
    super.key,
    this.directoryId,
    this.directoryName,
    this.sessionId,
  });

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  AutoDisposeStateNotifierProvider<ChatNotifier, ChatState> get _provider {
    if (widget.sessionId != null) {
      return sessionChatProvider(widget.sessionId!);
    } else if (widget.directoryId != null) {
      return directoryChatProvider(widget.directoryId!);
    }
    return globalChatProvider;
  }

  String get _title {
    if (widget.sessionId != null) return 'Chat da Aula';
    if (widget.directoryName != null) return 'Chat - ${widget.directoryName}';
    return 'Chat Global';
  }

  String get _subtitle {
    if (widget.sessionId != null) return 'Pergunte sobre esta aula';
    if (widget.directoryId != null) return 'Pergunte sobre todas as aulas deste diretorio';
    return 'Pergunte sobre todas as suas aulas';
  }

  String get _hintText {
    if (widget.sessionId != null) return 'Pergunte sobre a aula...';
    if (widget.directoryId != null) return 'Pergunte sobre o diretorio...';
    return 'Pergunte sobre todas as aulas...';
  }

  Future<void> _send() async {
    final question = _controller.text.trim();
    if (question.isEmpty) return;

    _controller.clear();
    ref.read(_provider.notifier).sendMessage(question);
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(_provider);

    // Auto-scroll when messages change
    if (chatState.messages.isNotEmpty) {
      _scrollToBottom();
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        actions: [
          if (chatState.messages.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_rounded),
              tooltip: 'Limpar conversa',
              onPressed: () => ref.read(_provider.notifier).clearMessages(),
            ),
        ],
      ),
      body: Column(
        children: [
          // Mensagens
          Expanded(
            child: chatState.messages.isEmpty
                ? _EmptyState(subtitle: _subtitle)
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    itemCount: chatState.messages.length,
                    itemBuilder: (_, i) => _MessageBubble(message: chatState.messages[i]),
                  ),
          ),

          // Loading indicator
          if (chatState.isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: LinearProgressIndicator(
                color: AppColors.primaryGold,
                backgroundColor: AppColors.surfaceVariant,
              ),
            ),

          // Input bar
          _ChatInputBar(
            controller: _controller,
            focusNode: _focusNode,
            hintText: _hintText,
            isLoading: chatState.isLoading,
            onSend: _send,
          ),
        ],
      ),
    );
  }
}

// ── Empty state ──────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final String subtitle;
  const _EmptyState({required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.primaryGold.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                size: 40,
                color: AppColors.primaryGold,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Assistente IA',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.onBackground,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.onSurface,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            // Sugestoes de perguntas
            _SuggestionChip(label: 'Resuma o conteudo principal'),
            const SizedBox(height: 8),
            _SuggestionChip(label: 'Quais sao os pontos-chave?'),
            const SizedBox(height: 8),
            _SuggestionChip(label: 'Explique o topico mais importante'),
          ],
        ),
      ),
    );
  }
}

class _SuggestionChip extends StatelessWidget {
  final String label;
  const _SuggestionChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () {
          // Buscar o ChatScreen pai e enviar a sugestao
          final chatScreenState = context.findAncestorStateOfType<_ChatScreenState>();
          if (chatScreenState != null) {
            chatScreenState._controller.text = label;
            chatScreenState._send();
          }
        },
        icon: const Icon(Icons.lightbulb_outline, size: 16),
        label: Text(label, style: const TextStyle(fontSize: 13)),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.onBackground,
          side: const BorderSide(color: AppColors.surfaceVariant),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          alignment: Alignment.centerLeft,
        ),
      ),
    );
  }
}

// ── Message bubble ───────────────────────────────────────────────────────

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
        decoration: BoxDecoration(
          color: isUser ? AppColors.primaryGold.withOpacity(0.15) : AppColors.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
          border: isUser
              ? Border.all(color: AppColors.primaryGold.withOpacity(0.3))
              : Border.all(color: AppColors.surfaceVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isUser)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.auto_awesome_rounded, size: 14, color: AppColors.primaryGold),
                    const SizedBox(width: 4),
                    Text(
                      'Alepha IA',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.primaryGold,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
              ),
            SelectableText(
              message.text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.onBackground,
                    height: 1.4,
                  ),
            ),
            if (message.sources != null && message.sources!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Fontes: ${message.sources!.join(", ")}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.onSurface,
                      fontSize: 11,
                    ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Input bar ────────────────────────────────────────────────────────────

class _ChatInputBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final bool isLoading;
  final VoidCallback onSend;

  const _ChatInputBar({
    required this.controller,
    required this.focusNode,
    required this.hintText,
    required this.isLoading,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(12, 8, 8, 8 + MediaQuery.of(context).padding.bottom),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.surfaceVariant)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              style: const TextStyle(color: AppColors.onBackground),
              maxLines: 4,
              minLines: 1,
              textInputAction: TextInputAction.send,
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: const TextStyle(color: AppColors.onSurface),
                filled: true,
                fillColor: AppColors.surfaceVariant,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              ),
              onSubmitted: (_) => onSend(),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              color: isLoading ? AppColors.surfaceVariant : AppColors.primaryGold,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              onPressed: isLoading ? null : onSend,
              icon: const Icon(Icons.send_rounded, size: 20),
              color: isLoading ? AppColors.onSurface : AppColors.onPrimary,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            ),
          ),
        ],
      ),
    );
  }
}
