import 'dart:async';
import 'dart:io' show File;

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import '../../../core/services/firebase_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../directories/data/directory_providers.dart';
import '../../home/data/session_repository.dart';

class RecordingScreen extends ConsumerStatefulWidget {
  final String? directoryId;
  final String? directoryName;

  const RecordingScreen({super.key, this.directoryId, this.directoryName});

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

  String? _attachedFileName;
  String? _attachedFilePath;
  Uint8List? _attachedFileBytes;
  int _uploadProgress = 0;
  int _uploadTotal = 0;

  String? _selectedDirId;
  String? _selectedDirName;

  @override
  void initState() {
    super.initState();
    _selectedDirId = widget.directoryId;
    _selectedDirName = widget.directoryName;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _chunkTimer?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  Future<bool> _requestPermission() async {
    if (kIsWeb) return true;
    final status = await Permission.microphone.request();
    if (!status.isGranted) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.recording_micPermission),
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
    if (kIsWeb) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.recording_webNotAvailable),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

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
        _attachedFileName = null;
        _attachedFilePath = null;
      });

      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        setState(() => _elapsedSeconds++);
      });

      _chunkTimer = Timer.periodic(
        Duration(seconds: _chunkDurationSeconds),
        (_) => _rotateChunk(),
      );
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.recording_startError(e.toString())),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _rotateChunk() async {
    if (!_isRecording || _isPaused) return;

    final path = await _recorder.stop();
    if (path != null) {
      _chunkPaths.add(path);
    }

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

  Future<void> _pickAudioFile() async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['mp3', 'wav', 'm4a', 'aac', 'ogg', 'flac', 'wma', 'opus'],
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) return;

      final pickedFile = result.files.first;

      final fileSize = pickedFile.size;
      if (fileSize > 500 * 1024 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.recording_fileTooLarge),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }

      if (kIsWeb) {
        if (pickedFile.bytes == null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(l10n.recording_fileReadError),
                backgroundColor: AppColors.error,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          return;
        }
        setState(() {
          _attachedFileName = pickedFile.name;
          _attachedFileBytes = pickedFile.bytes;
          _attachedFilePath = null;
        });
      } else {
        if (pickedFile.path == null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(l10n.recording_fileAccessError),
                backgroundColor: AppColors.error,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          return;
        }
        setState(() {
          _attachedFileName = pickedFile.name;
          _attachedFilePath = pickedFile.path;
          _attachedFileBytes = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.recording_fileError(e.toString())),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _removeAttachedFile() {
    setState(() {
      _attachedFileName = null;
      _attachedFilePath = null;
      _attachedFileBytes = null;
    });
  }

  Future<void> _uploadAttachedFile() async {
    final hasFile = kIsWeb ? _attachedFileBytes != null : _attachedFilePath != null;
    if (!hasFile) return;
    final l10n = AppLocalizations.of(context)!;

    setState(() {
      _isUploading = true;
      _uploadProgress = 0;
      _uploadTotal = 0;
    });

    try {
      final repo = ref.read(sessionRepositoryProvider);
      final fileName = _attachedFileName ?? 'attached_audio';

      final int fileSize;
      if (kIsWeb) {
        fileSize = _attachedFileBytes!.length;
      } else {
        fileSize = await File(_attachedFilePath!).length();
      }

      final title = fileName.replaceAll(RegExp(r'\.[^.]+$'), '');

      final session = await repo.createSession(
        title: title,
        totalDurationMs: 0,
        directoryId: _selectedDirId,
      );
      final sessionId = session['id'].toString();
      await FirebaseService.logSessionCreated(sessionId: sessionId);

      final ext = fileName.split('.').last.toLowerCase();
      final contentTypes = {
        'mp3': 'audio/mpeg',
        'wav': 'audio/wav',
        'm4a': 'audio/m4a',
        'aac': 'audio/aac',
        'ogg': 'audio/ogg',
        'flac': 'audio/flac',
        'wma': 'audio/x-ms-wma',
        'opus': 'audio/opus',
      };
      final contentType = contentTypes[ext] ?? 'audio/mpeg';

      final presigned = await repo.requestPresignedUrl(
        sessionId: sessionId,
        chunkIndex: 0,
        absoluteStartMs: 0,
        absoluteEndMs: 1,
        sizeBytes: fileSize,
        contentType: contentType,
      );

      final uploadUrl = presigned['upload_url'];
      final chunkId = presigned['chunk_id'].toString();

      setState(() => _uploadTotal = fileSize);
      final uploadDio = Dio();

      if (kIsWeb) {
        await uploadDio.put(
          uploadUrl,
          data: Stream.fromIterable([_attachedFileBytes!]),
          options: Options(
            headers: {
              'Content-Type': contentType,
              'Content-Length': fileSize,
            },
          ),
          onSendProgress: (sent, total) {
            if (mounted) setState(() => _uploadProgress = sent);
          },
        );
      } else {
        await uploadDio.put(
          uploadUrl,
          data: File(_attachedFilePath!).openRead(),
          options: Options(
            headers: {
              'Content-Type': contentType,
              'Content-Length': fileSize,
            },
          ),
          onSendProgress: (sent, total) {
            if (mounted) setState(() => _uploadProgress = sent);
          },
        );
      }

      await repo.confirmChunkUpload(sessionId, chunkId);
      await repo.finalizeUpload(
        sessionId: sessionId,
        totalChunks: 1,
        totalDurationMs: 0,
      );

      setState(() {
        _attachedFileName = null;
        _attachedFilePath = null;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.recording_uploadSuccess),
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
            content: Text(l10n.recording_uploadError(e.toString().replaceAll("Exception: ", ""))),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _uploadChunks() async {
    setState(() => _isUploading = true);
    final l10n = AppLocalizations.of(context)!;

    try {
      final repo = ref.read(sessionRepositoryProvider);
      final totalDurationMs = _elapsedSeconds * 1000;

      final session = await repo.createSession(
        title: 'Lecture ${DateTime.now().day}/${DateTime.now().month} ${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}',
        totalDurationMs: totalDurationMs,
        directoryId: _selectedDirId,
      );
      final sessionId = session['id'].toString();
      await FirebaseService.logSessionCreated(sessionId: sessionId);

      final chunkDurationMs = (_chunkDurationSeconds * 1000);
      setState(() {
        _uploadTotal = _chunkPaths.length;
        _uploadProgress = 0;
      });

      for (int i = 0; i < _chunkPaths.length; i++) {
        final file = File(_chunkPaths[i]);
        if (!await file.exists()) continue;

        final fileSize = await file.length();
        final startMs = i * chunkDurationMs;
        final endMs = (i == _chunkPaths.length - 1)
            ? totalDurationMs
            : (i + 1) * chunkDurationMs;

        final presigned = await repo.requestPresignedUrl(
          sessionId: sessionId,
          chunkIndex: i,
          absoluteStartMs: startMs,
          absoluteEndMs: endMs,
          sizeBytes: fileSize,
          contentType: 'audio/m4a',
        );

        final uploadUrl = presigned['upload_url'];
        final chunkId = presigned['chunk_id'].toString();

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

        await repo.confirmChunkUpload(sessionId, chunkId);
        if (mounted) setState(() => _uploadProgress = i + 1);
      }

      await repo.finalizeUpload(
        sessionId: sessionId,
        totalChunks: _chunkPaths.length,
        totalDurationMs: totalDurationMs,
      );

      for (final path in _chunkPaths) {
        final file = File(path);
        if (await file.exists()) await file.delete();
      }
      _chunkPaths.clear();
      _chunkIndex = 0;
      _elapsedSeconds = 0;

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.recording_recordSuccess),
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
            content: Text(l10n.recording_uploadError(e.toString().replaceAll("Exception: ", ""))),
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

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.recording_title),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (!_isRecording && !_isUploading)
            IconButton(
              icon: const Icon(Icons.attach_file_rounded),
              tooltip: l10n.recording_attachAudioShort,
              onPressed: _pickAudioFile,
            ),
        ],
      ),
      body: _isUploading
          ? _buildUploadingState()
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),

                if (_attachedFileName != null && !_isRecording) ...[
                  _buildAttachedFileCard(),
                  const SizedBox(height: 32),
                ] else ...[
                  Text(
                    _formatTime(_elapsedSeconds),
                    style: Theme.of(context).textTheme.displayMedium?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                  const SizedBox(height: 8),
                  if (_isRecording)
                    Text(
                      l10n.recording_chunkInfo(
                        '${_chunkIndex + 1}',
                        '${_chunkPaths.length}',
                      ),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.onSurface,
                          ),
                    ),
                  const SizedBox(height: 24),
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
                              l10n.recording_recordOrAttach,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                    ),
                  ),
                ],

                const Spacer(),

                if (!_isRecording)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: _buildDirectorySelector(),
                  ),

                const SizedBox(height: 24),

                if (_attachedFileName != null && !_isRecording)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 48),
                    child: Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton.icon(
                            onPressed: _uploadAttachedFile,
                            icon: const Icon(Icons.cloud_upload_rounded),
                            label: Text(l10n.recording_submit, style: const TextStyle(fontSize: 16)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryGold,
                              foregroundColor: AppColors.onPrimary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: _removeAttachedFile,
                          child: Text(l10n.recording_removeFile, style: const TextStyle(color: AppColors.onSurface)),
                        ),
                      ],
                    ),
                  )
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isRecording) ...[
                        GestureDetector(
                          onTap: _isPaused ? _resumeRecording : _pauseRecording,
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: const BoxDecoration(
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

                const SizedBox(height: 24),

                if (!_isRecording && _attachedFileName == null)
                  TextButton.icon(
                    onPressed: _pickAudioFile,
                    icon: const Icon(Icons.attach_file_rounded, size: 18),
                    label: Text(l10n.recording_attachAudio),
                    style: TextButton.styleFrom(foregroundColor: AppColors.onSurface),
                  ),

                const SizedBox(height: 40),
              ],
            ),
    );
  }

  Widget _buildDirectorySelector() {
    final l10n = AppLocalizations.of(context)!;

    return InkWell(
      onTap: _showDirectoryPicker,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.surfaceVariant),
        ),
        child: Row(
          children: [
            Icon(
              _selectedDirId != null ? Icons.folder_rounded : Icons.folder_open_rounded,
              color: AppColors.primaryGold,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.recording_saveIn,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.onSurface,
                          fontSize: 11,
                        ),
                  ),
                  Text(
                    _selectedDirName ?? l10n.recording_noDirectory,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.onBackground,
                        ),
                  ),
                ],
              ),
            ),
            if (_selectedDirId != null)
              GestureDetector(
                onTap: () => setState(() {
                  _selectedDirId = null;
                  _selectedDirName = null;
                }),
                child: const Icon(Icons.close_rounded, color: AppColors.onSurface, size: 18),
              )
            else
              const Icon(Icons.chevron_right_rounded, color: AppColors.onSurface, size: 20),
          ],
        ),
      ),
    );
  }

  void _showDirectoryPicker() {
    final l10n = AppLocalizations.of(context)!;
    final dirsAsync = ref.read(directoryListProvider);

    dirsAsync.whenData((dirs) {
      if (dirs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.recording_noDirectories),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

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
                width: 32, height: 4,
                decoration: BoxDecoration(color: AppColors.surfaceVariant, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 16),
              Text(l10n.recording_chooseDirectory, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.public_rounded, color: AppColors.onSurface),
                title: Text(l10n.recording_noDirectory),
                selected: _selectedDirId == null,
                selectedColor: AppColors.primaryGold,
                onTap: () {
                  setState(() {
                    _selectedDirId = null;
                    _selectedDirName = null;
                  });
                  Navigator.of(ctx).pop();
                },
              ),
              const Divider(color: AppColors.surfaceVariant, height: 1),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.4),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: dirs.length,
                  itemBuilder: (_, i) {
                    final dir = dirs[i];
                    final id = dir['id']?.toString() ?? '';
                    final name = dir['name'] as String? ?? '';
                    final isSelected = _selectedDirId == id;
                    return ListTile(
                      leading: Icon(
                        Icons.folder_rounded,
                        color: isSelected ? AppColors.primaryGold : AppColors.onSurface,
                      ),
                      title: Text(name),
                      selected: isSelected,
                      selectedColor: AppColors.primaryGold,
                      trailing: isSelected ? const Icon(Icons.check_rounded, color: AppColors.primaryGold) : null,
                      onTap: () {
                        setState(() {
                          _selectedDirId = id;
                          _selectedDirName = name;
                        });
                        Navigator.of(ctx).pop();
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildAttachedFileCard() {
    final file = kIsWeb ? null : File(_attachedFilePath!);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryGold.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.primaryGold.withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.audio_file_rounded, color: AppColors.primaryGold, size: 32),
          ),
          const SizedBox(height: 16),
          Text(
            _attachedFileName!,
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          FutureBuilder<int>(
            future: kIsWeb
                ? Future.value(_attachedFileBytes?.length ?? 0)
                : file!.length(),
            builder: (_, snapshot) {
              if (!snapshot.hasData) return const SizedBox.shrink();
              return Text(
                _formatBytes(snapshot.data!),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.onSurface),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildUploadingState() {
    final l10n = AppLocalizations.of(context)!;
    final isFileUpload = _attachedFilePath != null;
    final progressText = isFileUpload
        ? (_uploadTotal > 0
            ? '${_formatBytes(_uploadProgress)} / ${_formatBytes(_uploadTotal)}'
            : l10n.recording_preparing)
        : l10n.recording_chunksProgress('$_uploadProgress', '$_uploadTotal');
    final progressValue = isFileUpload
        ? (_uploadTotal > 0 ? _uploadProgress / _uploadTotal : null)
        : (_uploadTotal > 0 ? _uploadProgress / _uploadTotal : null);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: AppColors.primaryGold),
            const SizedBox(height: 32),
            Text(
              isFileUpload ? l10n.recording_uploadingFile : l10n.recording_uploadingRecording,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            if (progressValue != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progressValue,
                  backgroundColor: AppColors.surfaceVariant,
                  valueColor: const AlwaysStoppedAnimation(AppColors.primaryGold),
                  minHeight: 6,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              progressText,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.onSurface),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.recording_doNotClose,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.onSurface,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
