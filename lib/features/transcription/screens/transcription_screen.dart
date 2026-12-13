import 'dart:io';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../services/transcription_service.dart';

class TranscriptionScreen extends StatefulWidget {
  const TranscriptionScreen({this.onTranslate, super.key});

  final ValueChanged<String>? onTranslate;

  @override
  State<TranscriptionScreen> createState() => _TranscriptionScreenState();
}

class _TranscriptionScreenState extends State<TranscriptionScreen> {
  final _transcriptionService = TranscriptionService();
  File? _selectedFile;
  String _language = 'pt';
  String? _transcription;
  String? _errorMessage;
  bool _isTranscribing = false;

  Future<void> _selectFile() async {
    final result = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const [
        'flac',
        'mp3',
        'mp4',
        'mpeg',
        'mpga',
        'm4a',
        'ogg',
        'wav',
        'webm',
      ],
    );
    if (result?.path == null) return;

    setState(() {
      _selectedFile = File(result!.path!);
      _transcription = null;
      _errorMessage = null;
    });
  }

  Future<void> _transcribe() async {
    final file = _selectedFile;
    if (file == null || _isTranscribing) return;

    setState(() {
      _isTranscribing = true;
      _transcription = null;
      _errorMessage = null;
    });

    try {
      final result = await _transcriptionService.transcribe(
        file: file,
        language: _language,
      );
      if (!mounted) return;
      setState(() {
        _transcription = result.transcription;
        _isTranscribing = false;
      });
    } on TranscriptionException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _isTranscribing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Não foi possível concluir a transcrição.';
        _isTranscribing = false;
      });
    }
  }

  String _formatSize(File file) {
    final bytes = file.lengthSync();
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _copyTranscription() async {
    final text = _transcription;
    if (text == null) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Transcrição copiada.')));
  }

  Future<void> _exportTranscription() async {
    final text = _transcription;
    if (text == null) return;
    await SharePlus.instance.share(
      ShareParams(
        title: 'Transcrição VozTexto AI',
        files: [XFile.fromData(utf8.encode(text), mimeType: 'text/plain')],
        fileNameOverrides: const ['transcricao.txt'],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Icon(
                    Icons.graphic_eq_rounded,
                    color: colors.primary,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Transcrever áudio',
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Envie um áudio ao backend para transcrição online pelo Groq.',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'pt', label: Text('Português')),
                    ButtonSegment(value: 'en', label: Text('English')),
                  ],
                  selected: {_language},
                  onSelectionChanged: _isTranscribing
                      ? null
                      : (values) => setState(() {
                          _language = values.first;
                          _transcription = null;
                        }),
                ),
                const SizedBox(height: 14),
                if (_selectedFile case final file?)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.audio_file_rounded, color: colors.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                file.path.split(Platform.pathSeparator).last,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _formatSize(file),
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: _isTranscribing ? null : _selectFile,
                  icon: const Icon(Icons.folder_open_rounded, size: 19),
                  label: Text(
                    _selectedFile == null
                        ? 'Selecionar ficheiro de áudio'
                        : 'Trocar ficheiro',
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: _selectedFile == null || _isTranscribing
                      ? null
                      : _transcribe,
                  icon: const Icon(Icons.transcribe_rounded, size: 19),
                  label: const Text('Transcrever'),
                ),
                if (_isTranscribing) ...[
                  const SizedBox(height: 18),
                  const LinearProgressIndicator(),
                  const SizedBox(height: 8),
                  Text(
                    'A enviar e transcrever o áudio...',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
                if (_errorMessage != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    _errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                if (_transcription != null) ...[
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Transcrição',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SelectableText(
                          _transcription!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _copyTranscription,
                              icon: const Icon(Icons.copy_rounded),
                              label: const Text('Copiar'),
                            ),
                            OutlinedButton.icon(
                              onPressed: _exportTranscription,
                              icon: const Icon(Icons.ios_share_rounded),
                              label: const Text('Exportar'),
                            ),
                            if (widget.onTranslate != null)
                              FilledButton.tonalIcon(
                                onPressed: () =>
                                    widget.onTranslate!(_transcription!),
                                icon: const Icon(Icons.translate_rounded),
                                label: const Text('Traduzir'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
