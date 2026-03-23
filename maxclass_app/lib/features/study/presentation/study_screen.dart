import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../data/study_repository.dart';

final studyDataProvider =
    FutureProvider.autoDispose.family<Map<String, dynamic>, String>((ref, sessionId) async {
  final repo = ref.watch(studyRepositoryProvider);
  return repo.getSessionSync(sessionId);
});

class StudyScreen extends ConsumerStatefulWidget {
  final String sessionId;

  const StudyScreen({super.key, required this.sessionId});

  @override
  ConsumerState<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends ConsumerState<StudyScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dataAsync = ref.watch(studyDataProvider(widget.sessionId));

    return Scaffold(
      appBar: AppBar(
        title: dataAsync.whenOrNull(data: (d) => Text(d['title'] ?? 'Material de Estudo')) ??
            const Text('Material de Estudo'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primaryGold,
          labelColor: AppColors.primaryGold,
          unselectedLabelColor: AppColors.onSurface,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Resumo'),
            Tab(text: 'Flashcards'),
            Tab(text: 'Mapa Mental'),
            Tab(text: 'Revisao'),
            Tab(text: 'Chat'),
          ],
        ),
      ),
      body: dataAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primaryGold),
        ),
        error: (err, _) => Center(
          child: Text('Erro: $err'),
        ),
        data: (data) => TabBarView(
          controller: _tabController,
          children: [
            _SummaryTab(markdown: data['report_markdown'] ?? 'Nenhum resumo disponivel.'),
            _FlashcardsTab(structuredData: data['structured_data']),
            _MindMapTab(mermaidSyntax: data['mermaid_syntax']),
            _SpacedRepetitionTab(structuredData: data['structured_data']),
            _ChatTab(sessionId: widget.sessionId),
          ],
        ),
      ),
    );
  }
}

// ── Summary Tab (Markdown) ──────────────────────────────────────────────

class _SummaryTab extends StatelessWidget {
  final String markdown;
  const _SummaryTab({required this.markdown});

  @override
  Widget build(BuildContext context) {
    return Markdown(
      data: markdown,
      padding: const EdgeInsets.all(16),
      styleSheet: MarkdownStyleSheet(
        h1: Theme.of(context).textTheme.headlineMedium?.copyWith(color: AppColors.primaryGold),
        h2: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppColors.primaryGold),
        h3: Theme.of(context).textTheme.titleMedium,
        p: Theme.of(context).textTheme.bodyMedium,
        code: TextStyle(
          backgroundColor: AppColors.surfaceVariant,
          color: AppColors.primaryGold,
          fontSize: 13,
        ),
        blockquoteDecoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(4),
          border: Border(left: BorderSide(color: AppColors.primaryGold, width: 3)),
        ),
      ),
    );
  }
}

// ── Flashcards Tab (Carousel with Flip) ─────────────────────────────────

class _FlashcardsTab extends StatefulWidget {
  final Map<String, dynamic>? structuredData;
  const _FlashcardsTab({required this.structuredData});

  @override
  State<_FlashcardsTab> createState() => _FlashcardsTabState();
}

class _FlashcardsTabState extends State<_FlashcardsTab> {
  int _currentIndex = 0;
  bool _showAnswer = false;

  List<Map<String, dynamic>> get _flashcards {
    final data = widget.structuredData;
    if (data == null) return [];
    final cards = data['flashcards'];
    if (cards is List) return cards.cast<Map<String, dynamic>>();
    return [];
  }

  @override
  Widget build(BuildContext context) {
    if (_flashcards.isEmpty) {
      return const Center(child: Text('Nenhum flashcard disponivel.'));
    }

    final card = _flashcards[_currentIndex];
    final front = card['question'] ?? card['front'] ?? '';
    final back = card['answer'] ?? card['back'] ?? '';

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            '${_currentIndex + 1} / ${_flashcards.length}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.onSurface),
          ),
        ),
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _showAnswer = !_showAnswer),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Container(
                key: ValueKey('$_currentIndex-$_showAnswer'),
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: _showAnswer ? AppColors.primaryGold.withOpacity(0.1) : AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _showAnswer ? AppColors.primaryGold : AppColors.surfaceVariant,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _showAnswer ? 'RESPOSTA' : 'PERGUNTA',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.primaryGold,
                            letterSpacing: 2,
                          ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _showAnswer ? back : front,
                      style: Theme.of(context).textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Toque para ${_showAnswer ? "ver pergunta" : "ver resposta"}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.onSurface,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                onPressed: _currentIndex > 0
                    ? () => setState(() {
                          _currentIndex--;
                          _showAnswer = false;
                        })
                    : null,
                icon: const Icon(Icons.arrow_back_rounded),
                color: AppColors.primaryGold,
              ),
              IconButton(
                onPressed: _currentIndex < _flashcards.length - 1
                    ? () => setState(() {
                          _currentIndex++;
                          _showAnswer = false;
                        })
                    : null,
                icon: const Icon(Icons.arrow_forward_rounded),
                color: AppColors.primaryGold,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Mind Map Tab ────────────────────────────────────────────────────────

class _MindMapTab extends StatelessWidget {
  final String? mermaidSyntax;
  const _MindMapTab({required this.mermaidSyntax});

  @override
  Widget build(BuildContext context) {
    if (mermaidSyntax == null || mermaidSyntax!.isEmpty) {
      return const Center(child: Text('Nenhum mapa mental disponivel.'));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mapa Mental',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppColors.primaryGold),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.surfaceVariant),
            ),
            child: SelectableText(
              mermaidSyntax!,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                color: AppColors.onBackground,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'O mapa mental acima esta em formato Mermaid.js. '
            'Em breve sera renderizado visualmente.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.onSurface),
          ),
        ],
      ),
    );
  }
}

// ── Spaced Repetition Tab (SM-2 Algorithm) ──────────────────────────────

class _SpacedRepetitionTab extends StatefulWidget {
  final Map<String, dynamic>? structuredData;
  const _SpacedRepetitionTab({required this.structuredData});

  @override
  State<_SpacedRepetitionTab> createState() => _SpacedRepetitionTabState();
}

class _SpacedRepetitionTabState extends State<_SpacedRepetitionTab> {
  int _currentIndex = 0;
  bool _showAnswer = false;
  final Map<int, _SM2Card> _cardStates = {};

  List<Map<String, dynamic>> get _flashcards {
    final data = widget.structuredData;
    if (data == null) return [];
    final cards = data['flashcards'];
    if (cards is List) return cards.cast<Map<String, dynamic>>();
    return [];
  }

  _SM2Card _getCardState(int index) {
    return _cardStates.putIfAbsent(index, () => _SM2Card());
  }

  void _review(int quality) {
    final card = _getCardState(_currentIndex);
    card.review(quality);

    setState(() {
      _showAnswer = false;
      if (_currentIndex < _flashcards.length - 1) {
        _currentIndex++;
      } else {
        _currentIndex = 0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_flashcards.isEmpty) {
      return const Center(child: Text('Nenhum flashcard para revisar.'));
    }

    final card = _flashcards[_currentIndex];
    final front = card['question'] ?? card['front'] ?? '';
    final back = card['answer'] ?? card['back'] ?? '';
    final sm2 = _getCardState(_currentIndex);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Card ${_currentIndex + 1}/${_flashcards.length}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                'Intervalo: ${sm2.interval} dia(s) | EF: ${sm2.easeFactor.toStringAsFixed(1)}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.onSurface),
              ),
            ],
          ),
        ),
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _showAnswer = true),
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.surfaceVariant),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(front, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
                  if (_showAnswer) ...[
                    const SizedBox(height: 24),
                    Divider(color: AppColors.surfaceVariant),
                    const SizedBox(height: 24),
                    Text(back, style: Theme.of(context).textTheme.bodyLarge, textAlign: TextAlign.center),
                  ] else ...[
                    const SizedBox(height: 24),
                    Text('Toque para ver resposta',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.onSurface)),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (_showAnswer)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildReviewButton('Errei', Colors.red, 0),
                _buildReviewButton('Dificil', Colors.orange, 3),
                _buildReviewButton('Bom', Colors.green, 4),
                _buildReviewButton('Facil', Colors.blue, 5),
              ],
            ),
          )
        else
          const SizedBox(height: 80),
      ],
    );
  }

  Widget _buildReviewButton(String label, Color color, int quality) {
    return ElevatedButton(
      onPressed: () => _review(quality),
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withOpacity(0.2),
        foregroundColor: color,
        elevation: 0,
        minimumSize: const Size(70, 48),
      ),
      child: Text(label),
    );
  }
}

/// SM-2 Spaced Repetition Algorithm implementation
class _SM2Card {
  int repetitions = 0;
  double easeFactor = 2.5;
  int interval = 1;

  void review(int quality) {
    if (quality < 3) {
      repetitions = 0;
      interval = 1;
    } else {
      if (repetitions == 0) {
        interval = 1;
      } else if (repetitions == 1) {
        interval = 6;
      } else {
        interval = (interval * easeFactor).round();
      }
      repetitions++;
    }

    easeFactor = easeFactor + (0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02));
    if (easeFactor < 1.3) easeFactor = 1.3;
  }
}

// ── Chat Tab ────────────────────────────────────────────────────────────

class _ChatTab extends ConsumerStatefulWidget {
  final String sessionId;
  const _ChatTab({required this.sessionId});

  @override
  ConsumerState<_ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends ConsumerState<_ChatTab> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];
  bool _isLoading = false;

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final question = _controller.text.trim();
    if (question.isEmpty) return;

    _controller.clear();
    setState(() {
      _messages.add(_ChatMessage(text: question, isUser: true));
      _isLoading = true;
    });
    _scrollToBottom();

    try {
      final repo = ref.read(studyRepositoryProvider);
      final result = await repo.askChatbot(question, sessionId: widget.sessionId);
      setState(() {
        _messages.add(_ChatMessage(text: result['answer'] ?? 'Sem resposta', isUser: false));
      });
    } catch (e) {
      setState(() {
        _messages.add(_ChatMessage(
          text: 'Erro: ${e.toString().replaceAll("Exception: ", "")}',
          isUser: false,
        ));
      });
    } finally {
      setState(() => _isLoading = false);
      _scrollToBottom();
    }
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
    return Column(
      children: [
        Expanded(
          child: _messages.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.chat_bubble_outline, size: 48, color: AppColors.onSurface.withOpacity(0.5)),
                      const SizedBox(height: 16),
                      Text('Pergunte sobre seus materiais',
                          style: Theme.of(context).textTheme.bodyLarge),
                      const SizedBox(height: 4),
                      Text('O chatbot usa IA para responder com base no conteudo da aula',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.onSurface),
                          textAlign: TextAlign.center),
                    ],
                  ),
                )
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: _messages.length,
                  itemBuilder: (_, i) {
                    final msg = _messages[i];
                    return Align(
                      alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                        decoration: BoxDecoration(
                          color: msg.isUser ? AppColors.primaryGold.withOpacity(0.2) : AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(msg.text, style: Theme.of(context).textTheme.bodyMedium),
                      ),
                    );
                  },
                ),
        ),
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.all(8),
            child: LinearProgressIndicator(color: AppColors.primaryGold),
          ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.surfaceVariant)),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  decoration: InputDecoration(
                    hintText: 'Pergunte algo sobre a aula...',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                  onSubmitted: (_) => _send(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _isLoading ? null : _send,
                icon: const Icon(Icons.send_rounded),
                color: AppColors.primaryGold,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChatMessage {
  final String text;
  final bool isUser;
  _ChatMessage({required this.text, required this.isUser});
}
