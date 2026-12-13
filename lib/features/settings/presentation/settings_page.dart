import 'package:material_ui/material_ui.dart';

import '../../../core/services/api_credential_store.dart';
import '../../../core/services/online_api_client.dart';
import '../../converter/services/audio_storage_service.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    required this.themeMode,
    required this.onThemeModeChanged,
    super.key,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _credentials = ApiCredentialStore();
  final _apiClient = OnlineApiClient();
  final _storage = AudioStorageService();
  final _tokenController = TextEditingController();
  bool _hasSavedToken = false;
  String? _tokenMessage;
  bool _savingToken = false;
  bool _checkingService = false;
  String? _serviceStatusMessage;
  bool? _serviceHealthy;

  @override
  void initState() {
    super.initState();
    _loadTokenState();
    _loadStorageDirectory();
  }

  Future<void> _loadStorageDirectory() async {
    try {
      await _storage.loadSavedDirectory();
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _chooseStorageDirectory() async {
    try {
      final selected = await _storage.chooseOutputDirectory();
      if (!mounted || !selected) return;
      setState(() {});
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível escolher a pasta: $error')),
      );
    }
  }

  Future<void> _checkOnlineService() async {
    if (_checkingService) return;
    setState(() {
      _checkingService = true;
      _serviceStatusMessage = null;
      _serviceHealthy = null;
    });
    try {
      final response = await _apiClient.getJson('/health');
      final healthy = response['status'] == 'ok';
      if (!mounted) return;
      setState(() {
        _checkingService = false;
        _serviceHealthy = healthy;
        _serviceStatusMessage = healthy
            ? 'Serviço online disponível e pronto a responder.'
            : 'Serviço respondeu com estado inesperado.';
      });
    } on OnlineServiceException catch (error) {
      if (!mounted) return;
      setState(() {
        _checkingService = false;
        _serviceHealthy = false;
        _serviceStatusMessage = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _checkingService = false;
        _serviceHealthy = false;
        _serviceStatusMessage = 'Não foi possível contactar o serviço online.';
      });
    }
  }

  Future<void> _loadTokenState() async {
    try {
      final token = await _credentials.readToken();
      if (mounted) setState(() => _hasSavedToken = token?.isNotEmpty == true);
    } catch (_) {
      if (mounted) {
        setState(
          () => _tokenMessage = 'Não foi possível verificar o token guardado.',
        );
      }
    }
  }

  Future<void> _saveToken() async {
    final token = _tokenController.text.trim();
    if (token.isEmpty) {
      setState(() => _tokenMessage = 'Introduza um token de acesso válido.');
      return;
    }
    setState(() {
      _savingToken = true;
      _tokenMessage = null;
    });
    try {
      await _credentials.saveToken(token);
      if (!mounted) return;
      setState(() {
        _savingToken = false;
        _hasSavedToken = true;
        _tokenController.clear();
        _tokenMessage =
            'Token guardado com armazenamento seguro do dispositivo.';
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _savingToken = false;
          _tokenMessage = 'Não foi possível guardar o token: $error';
        });
      }
    }
  }

  Future<void> _clearToken() async {
    await _credentials.clearToken();
    if (!mounted) return;
    setState(() {
      _hasSavedToken = false;
      _tokenMessage = 'Token removido.';
    });
  }

  @override
  void dispose() {
    _tokenController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Definições')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Aparência', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Tema'),
                  const SizedBox(height: 12),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('Sistema'),
                        icon: Icon(Icons.brightness_auto_rounded),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Claro'),
                        icon: Icon(Icons.light_mode_rounded),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('Escuro'),
                        icon: Icon(Icons.dark_mode_rounded),
                      ),
                    ],
                    selected: {widget.themeMode},
                    onSelectionChanged: (selection) {
                      widget.onThemeModeChanged(selection.first);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Serviços online',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _tokenController,
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: const InputDecoration(
                      labelText: 'Token de acesso à API',
                      helperText:
                          'Guardado no armazenamento seguro deste dispositivo.',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      FilledButton.tonal(
                        onPressed: _savingToken ? null : _saveToken,
                        child: Text(
                          _savingToken ? 'A guardar…' : 'Guardar token',
                        ),
                      ),
                      if (_hasSavedToken)
                        TextButton(
                          onPressed: _clearToken,
                          child: const Text('Remover'),
                        ),
                    ],
                  ),
                  Text(
                    _hasSavedToken ? 'Token configurado neste dispositivo.' : 'Sem token guardado. Em desenvolvimento local, a API pode estar configurada sem autenticação.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (_tokenMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(_tokenMessage!),
                  ],
                  const Divider(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Estado do serviço online',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _checkingService
                            ? null
                            : _checkOnlineService,
                        icon: _checkingService
                            ? const SizedBox.square(
                                dimension: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.wifi_find_rounded, size: 18),
                        label: Text(
                          _checkingService ? 'A verificar…' : 'Verificar',
                        ),
                      ),
                    ],
                  ),
                  if (_serviceStatusMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _serviceStatusMessage!,
                      style: TextStyle(
                        color: _serviceHealthy == true
                            ? colors.primary
                            : colors.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Armazenamento', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: Icon(Icons.folder_outlined, color: colors.primary),
              title: const Text('Pasta de destino do conversor'),
              subtitle: Text(
                _storage.directoryName ?? 'Nenhuma pasta configurada',
              ),
              trailing: TextButton(
                onPressed: _chooseStorageDirectory,
                child: const Text('Alterar'),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Privacidade', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: Icon(Icons.lock_outline_rounded, color: colors.primary),
              title: const Text('Processamento local e online'),
              subtitle: const Text(
                'A conversão é feita no dispositivo. O texto ou ficheiro enviado '
                'para o serviço online é processado pelo fornecedor configurado.',
              ),
              isThreeLine: true,
            ),
          ),
          const SizedBox(height: 24),
          Text('Aplicação', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Card(
            child: const ListTile(
              leading: Icon(Icons.graphic_eq_rounded),
              title: Text('VozTexto AI'),
              subtitle: Text('Plataforma multimédia'),
            ),
          ),
        ],
      ),
    );
  }
}
