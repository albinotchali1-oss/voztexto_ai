import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/services/online_api_client.dart';
import '../services/translation_service.dart';

class TranslationScreen extends StatefulWidget {
  const TranslationScreen({required this.initialText, super.key});

  final String initialText;

  @override
  State<TranslationScreen> createState() => _TranslationScreenState();
}

class _TranslationScreenState extends State<TranslationScreen> {
  final _controller = TextEditingController();
  final _service = TranslationService();
  String _sourceLanguage = 'pt';
  String _targetLanguage = 'en';
  String? _translation;
  String? _error;
  bool _translating = false;

  @override
  void initState() {
    super.initState();
    _controller.text = widget.initialText;
  }

  @override
  void didUpdateWidget(covariant TranslationScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialText != oldWidget.initialText) {
      _controller.text = widget.initialText;
      _translation = null;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _translate() async {
    if (_translating) return;
    setState(() {
      _translating = true;
      _translation = null;
      _error = null;
    });
    try {
      final result = await _service.translate(
        text: _controller.text,
        sourceLanguage: _sourceLanguage,
        targetLanguage: _targetLanguage,
      );
      if (!mounted) return;
      setState(() {
        _translation = result;
        _translating = false;
      });
    } on OnlineServiceException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _translating = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Não foi possível concluir a tradução: $error';
        _translating = false;
      });
    }
  }

  Future<void> _copyTranslation() async {
    final result = _translation;
    if (result == null) return;
    await Clipboard.setData(ClipboardData(text: result));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Tradução copiada.')));
  }

  Future<void> _exportTranslation() async {
    final result = _translation;
    if (result == null) return;
    await SharePlus.instance.share(
      ShareParams(
        title: 'Tradução VozTexto AI',
        files: [XFile.fromData(utf8.encode(result), mimeType: 'text/plain')],
        fileNameOverrides: const ['traducao.txt'],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        TextField(
          controller: _controller,
          minLines: 5,
          maxLines: 12,
          maxLength: 20000,
          onChanged: (_) => setState(() => _translation = null),
          decoration: const InputDecoration(
            labelText: 'Texto para traduzir',
            alignLabelWithHint: true,
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _sourceLanguage,
                decoration: const InputDecoration(labelText: 'De'),
                items: const [
                  DropdownMenuItem(value: 'pt', child: Text('Português')),
                  DropdownMenuItem(value: 'en', child: Text('English')),
                ],
                onChanged: _translating
                    ? null
                    : (value) => setState(() {
                        if (value == null) return;
                        _sourceLanguage = value;
                        if (_targetLanguage == value) {
                          _targetLanguage = value == 'pt' ? 'en' : 'pt';
                        }
                        _translation = null;
                      }),
              ),
            ),
            IconButton(
              tooltip: 'Inverter idiomas',
              onPressed: _translating
                  ? null
                  : () => setState(() {
                      final previous = _sourceLanguage;
                      _sourceLanguage = _targetLanguage;
                      _targetLanguage = previous;
                      _translation = null;
                    }),
              icon: const Icon(Icons.swap_horiz_rounded),
            ),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _targetLanguage,
                decoration: const InputDecoration(labelText: 'Para'),
                items: const [
                  DropdownMenuItem(value: 'pt', child: Text('Português')),
                  DropdownMenuItem(value: 'en', child: Text('English')),
                ],
                onChanged: _translating
                    ? null
                    : (value) => setState(() {
                        if (value == null) return;
                        _targetLanguage = value;
                        if (_sourceLanguage == value) {
                          _sourceLanguage = value == 'pt' ? 'en' : 'pt';
                        }
                        _translation = null;
                      }),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: _translating ? null : _translate,
          icon: _translating
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.translate_rounded),
          label: Text(_translating ? 'A traduzir…' : 'Traduzir online'),
        ),
        if (_error != null) ...[
          const SizedBox(height: 16),
          Text(_error!, style: TextStyle(color: colors.error)),
        ],
        if (_translation != null) ...[
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Resultado',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  SelectableText(_translation!),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _copyTranslation,
                        icon: const Icon(Icons.copy_rounded),
                        label: const Text('Copiar'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _exportTranslation,
                        icon: const Icon(Icons.ios_share_rounded),
                        label: const Text('Exportar'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
