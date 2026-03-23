import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import '../../../core/theme/app_colors.dart';
import '../../home/data/session_repository.dart';

class RecordingScreen extends ConsumerStatefulWidget {
  const RecordingScreen({super.key});

  @override
  ConsumerState<RecordingScreen> createState() => _RecordingScreenState();
}

class _RecordingScreenState extends ConsumerState<RecordingScreen> {
  final AudioRecorder _recorder = AudioRecorder();
  bool _isRecording = false;
  bool _isPaused = false;
  bool _isUploading = false;
  Timer? _timer;
  int _elapsedSeconds = 0;
  String? _currentFilePath;
  final List<String> _chunkPaths = [];
  int _chunkIndex = 0;
  static const int _chunkDurationSeconds = 30;
  Timer? _chunkTimer;

  @override
  void dispose() {
    _timer?.cancel();
    _chunkTimer?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  Future<bool> _requestPermission() async {
    final status = await Permission.microphone.request();
    if (!status.isGranted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Permissao de microfone necessaria para gravar'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return false;
    }
    return true;
  }

  Future<void> _startRecording() async {
    if (!await _requestPermission()) return;

    final dir = await getApplicationDocumentsDirectory();
    _currentFilePath = '${dir.path}/maxclass_chunk_${_chunkIndex}.m4a';

    try {
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 128000,
          sampleRate: 44100,
        ),
        path: _currentFilePath!,
      );

      setState(() {
        _isRecording = true;
        _isPaused = false;
      });

      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        setState(() => _elapsedSeconds++);
      });

      // Auto-chunk every 30 seconds
      _chunkTimer = Timer.periodic(
        Duration(seconds: _chunkDurationSeconds),
        (_) => _rotateChunk(),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao iniciar gravacao: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _rotateChunk() async {
    if (!_isRecording || _isPaused) return;

    // Stop current recording
    final path = await _recorder.stop();
    if (path != null) {
      _chunkPaths.add(path);
    }

    // Start new chunk
    _chunkIndex++;
    final dir = await getApplicationDocumentsDirectory();
    _currentFilePath = '${dir.path}/maxclass_chunk_${_chunkIndex}.m4a';

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 128000,
        sampleRate: 44100,
      ),
      path: _currentFilePath!,
    );
  }

  Future<void> _pauseRecording() async {
    await _recorder.pause();
    _timer?.cancel();
    _chunkTimer?.cancel();
    setState(() => _isPaused = true);
  }

  Future<void> _resumeRecording() async {
    await _recorder.resume();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _elapsedSeconds++);
    });
    _chunkTimer = Timer.periodic(
      Duration(seconds: _chunkDurationSeconds),
      (_) => _rotateChunk(),
    );
    setState(() => _isPaused = false);
  }

  Future<void> _stopRecording() async {
    _timer?.cancel();
    _chunkTimer?.cancel();

    final path = await _recorder.stop();
    if (path != null) {
      _chunkPaths.add(path);
    }

    setState(() {
      _isRecording = false;
      _isPaused = false;
    });

    if (_chunkPaths.isNotEmpty) {
      await _uploadChunks();
    }
  }

  Future<void> _uploadChunks() async {
    setState(() => _isUploading = true);

    try {
      final repo = ref.read(sessionRepositoryProvider);
      final totalDurationMs = _elapsedSeconds * 1000;

      // 1. Criar sessao
      final session = await repo.createSession(
        title: 'Aula ${DateTime.now().day}/${DateTime.now().month} ${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}',
        totalDurationMs: totalDurationMs,
      );
      final sessionId = session['id'].toString();

      // 2. Upload cada chunk
      final chunkDurationMs = (_chunkDurationSeconds * 1000);
      for (int i = 0; i < _chunkPaths.length; i++) {
        final file = File(_chunkPaths[i]);
        if (!await file.exists()) continue;

        final fileSize = await file.length();
        final startMs = i * chunkDurationMs;
        final endMs = (i == _chunkPaths.length - 1)
            ? totalDurationMs
            : (i + 1) * chunkDurationMs;

        // Obter presigned URL
        final presigned = await repo.requestPresignedUrl(
          sessionId: sessionId,
          chunkIndex: i,
          absoluteStartMs: startMs,
          absoluteEndMs: endMs,
          sizeBytes: fileSize,
        );

        final uploadUrl = presigned['upload_url'];
        final chunkId = presigned['chunk_id'].toString();

        // Upload direto ao GCS via presigned URL
        final uploadDio = Dio();
        await uploadDio.put(
          uploadUrl,
          data: file.openRead(),
          options: Options(
            headers: {
              'Content-Type': 'audio/m4a',
              'Content-Length': fileSize,
            },
          ),
        );

        // Confirmar upload
        await repo.confirmChunkUpload(sessionId, chunkId);
      }

      // 3. Finalizar upload -> dispara pipeline Celery
      await repo.finalizeUpload(
        sessionId: sessionId,
        totalChunks: _chunkPaths.length,
        totalDurationMs: totalDurationMs,
      );

      // Limpar arquivos locais
      for (final path in _chunkPaths) {
        final file = File(path);
        if (await file.exists()) await file.delete();
      }
      _chunkPaths.clear();
      _chunkIndex = 0;
      _elapsedSeconds = 0;

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Aula enviada! Processamento iniciado.'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
        context.go('/home');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro no upload: ${e.toString().replaceAll("Exception: ", "")}'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  String _formatTime(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gravar Aula'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _isUploading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(color: AppColors.primaryGold),
                  const SizedBox(height: 24),
                  Text(
                    'Enviando ${_chunkPaths.length} chunks...',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Nao feche o aplicativo',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.onSurface,
                        ),
                  ),
                ],
              ),
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),
                // Timer
                Text(
                  _formatTime(_elapsedSeconds),
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
                const SizedBox(height: 8),
                if (_isRecording)
                  Text(
                    'Chunk ${_chunkIndex + 1} | ${_chunkPaths.length} enviados',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.onSurface,
                        ),
                  ),
                const SizedBox(height: 24),
                // Waveform placeholder
                Container(
                  height: 80,
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: _isRecording
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(
                              20,
                              (i) => AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                width: 4,
                                height: _isRecording && !_isPaused
                                    ? (10 + (i % 5) * 8).toDouble()
                                    : 4,
                                margin: const EdgeInsets.symmetric(horizontal: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryGold,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                          )
                        : Text(
                            'Toque para iniciar a gravacao',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                  ),
                ),
                const Spacer(),
                // Controls
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_isRecording) ...[
                      // Pause/Resume
                      GestureDetector(
                        onTap: _isPaused ? _resumeRecording : _pauseRecording,
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                            color: AppColors.onBackground,
                            size: 28,
                          ),
                        ),
                      ),
                      const SizedBox(width: 32),
                    ],
                    // Main record/stop button
                    GestureDetector(
                      onTap: _isRecording ? _stopRecording : _startRecording,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        width: _isRecording ? 80 : 96,
                        height: _isRecording ? 80 : 96,
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          shape: _isRecording ? BoxShape.rectangle : BoxShape.circle,
                          borderRadius: _isRecording ? BorderRadius.circular(16) : null,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.error.withOpacity(0.4),
                              blurRadius: 16,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                        child: Icon(
                          _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                          color: Colors.white,
                          size: _isRecording ? 40 : 48,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 64),
              ],
            ),
    );
  }
}
