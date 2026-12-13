import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart'
    show
        VideoPlayer,
        VideoPlayerController,
        VideoProgressColors,
        VideoProgressIndicator;

import '../../player/models/media_track.dart';
import '../../player/services/media_playback_service.dart';
import '../services/audio_converter_service.dart';
import '../services/audio_storage_service.dart';
import '../services/video_picker_service.dart';

enum _ConverterInputMode { video, audio }

class ConverterScreen extends StatefulWidget {
  const ConverterScreen({super.key});

  @override
  State<ConverterScreen> createState() => _ConverterScreenState();
}

class _ConverterScreenState extends State<ConverterScreen> {
  final _videoPicker = VideoPickerService();
  final _converter = AudioConverterService();
  final _storage = AudioStorageService();

  _ConverterInputMode _inputMode = _ConverterInputMode.video;
  SelectedVideo? _video;
  ({String path, String name, int? sizeBytes})? _audioInput;
  VideoPlayerController? _videoController;
  StoredAudio? _audio;
  MediaPlaybackService? _playback;
  List<VideoAudioTrack> _audioTracks = [];
  double? _progress;
  bool _isConverting = false;
  bool _isLoadingFolder = false;
  String? _errorMessage;
  AudioOutputFormat _outputFormat = AudioOutputFormat.mp3;
  String _bitrate = '192k';

  List<String> get _availableBitrates => switch (_outputFormat) {
    AudioOutputFormat.mp3 => const ['128k', '192k', '320k'],
    AudioOutputFormat.ogg => const ['96k', '128k', '192k'],
    AudioOutputFormat.opus => const ['96k', '128k', '160k'],
  };

  @override
  void dispose() {
    _videoController?.removeListener(_onVideoUpdate);
    _videoController?.dispose();
    super.dispose();
  }

  void _onVideoUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _storage.loadSavedDirectory().then((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _selectVideo() async {
    final source = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Galeria'),
              subtitle: const Text('Escolher um vídeo da galeria'),
              onTap: () => Navigator.pop(context, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.folder_open_outlined),
              title: const Text('Arquivos'),
              subtitle: const Text('Procurar um arquivo MP4 no dispositivo'),
              onTap: () => Navigator.pop(context, 'files'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || source == null) return;

    try {
      final video = source == 'gallery'
          ? await _videoPicker.pickFromGallery()
          : await _videoPicker.pickFromFiles();
      if (!mounted || video == null) return;
      if (!video.name.toLowerCase().endsWith('.mp4')) {
        setState(() => _errorMessage = 'Selecione um vídeo no formato MP4.');
        return;
      }
      setState(() {
        _inputMode = _ConverterInputMode.video;
        _video = video;
        _audioInput = null;
        _audio = null;
        _progress = null;
        _errorMessage = null;
      });
      await _loadVideoPreview(video);
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _errorMessage = 'Não foi possível selecionar o vídeo: $error',
      );
    }
  }

  Future<void> _loadVideoPreview(SelectedVideo video) async {
    final previous = _videoController;
    previous?.removeListener(_onVideoUpdate);
    _videoController = null;
    await previous?.dispose();

    final controller = VideoPlayerController.file(File(video.path));
    _videoController = controller;
    try {
      await controller.initialize();
      if (!mounted || _videoController != controller) return;
      controller.addListener(_onVideoUpdate);
      setState(() => _errorMessage = null);
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _errorMessage = 'Não foi possível reproduzir este vídeo: $error',
      );
    }
  }

  Future<void> _selectVideoFolder() async {
    setState(() {
      _isLoadingFolder = true;
      _errorMessage = null;
    });
    try {
      final tracks = await _videoPicker.pickVideoFolder();
      if (!mounted) return;
      if (tracks == null) {
        setState(() => _isLoadingFolder = false);
        return;
      }
      final playback = await MediaPlaybackService.initialize();
      _playback = playback;
      if (tracks.isNotEmpty) {
        await playback.playTracks(
          tracks
              .map(
                (track) => MediaTrack(
                  uri: track.path.startsWith('content://')
                      ? track.path
                      : Uri.file(track.path).toString(),
                  title: track.name,
                  kind: MediaKind.video,
                ),
              )
              .toList(),
          autoplay: false,
        );
      }
      setState(() {
        _audioTracks = tracks;
        _isLoadingFolder = false;
        if (tracks.isEmpty) {
          _errorMessage = 'Nenhum vídeo compatível foi encontrado na pasta.';
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingFolder = false;
        _errorMessage = 'Não foi possível carregar os vídeos da pasta: $error';
      });
    }
  }

  void _toggleFolderAudio() {
    final player = _playback?.player;
    if (player == null) return;
    if (player.playing) {
      player.pause();
    } else {
      unawaited(player.play());
    }
  }

  void _playTrack(int index) {
    unawaited(_playback?.skipToQueueItem(index) ?? Future<void>.value());
  }

  Future<void> _chooseOutputDirectory() async {
    try {
      final selected = await _storage.chooseOutputDirectory();
      if (!mounted || !selected) return;
      setState(() => _errorMessage = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Destino: ${_storage.directoryName}')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _errorMessage = 'Não foi possível escolher a pasta: $error',
      );
    }
  }

  Future<void> _convertVideo() async {
    final video = _video;
    if (video == null) return;
    await _convertMedia(inputPath: video.path, inputName: video.name);
  }

  Future<void> _pickAudioInput() async {
    try {
      final result = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const [
          'aac',
          'aiff',
          'flac',
          'm4a',
          'mp3',
          'oga',
          'ogg',
          'opus',
          'wav',
          'wma',
        ],
      );
      if (!mounted || result == null) return;
      final path = result.path;
      if (path == null) {
        setState(
          () => _errorMessage = 'Não foi possível aceder ao áudio selecionado.',
        );
        return;
      }
      int? sizeBytes;
      try {
        final file = File(path);
        if (await file.exists()) {
          sizeBytes = await file.length();
        }
      } catch (_) {}

      final previousController = _videoController;
      previousController?.removeListener(_onVideoUpdate);
      _videoController = null;
      await previousController?.dispose();
      if (!mounted) return;

      setState(() {
        _inputMode = _ConverterInputMode.audio;
        _video = null;
        _audioInput = (path: path, name: result.name, sizeBytes: sizeBytes);
        _audio = null;
        _progress = null;
        _errorMessage = null;
      });
    } catch (error) {
      if (mounted) {
        setState(
          () => _errorMessage = 'Não foi possível selecionar o áudio: $error',
        );
      }
    }
  }

  Future<void> _convertAudio() async {
    final input = _audioInput;
    if (input == null) return;
    await _convertMedia(inputPath: input.path, inputName: input.name);
  }

  Future<void> _convertMedia({
    required String inputPath,
    required String inputName,
  }) async {
    if (_isConverting) return;

    setState(() {
      _isConverting = true;
      _progress = null;
      _audio = null;
      _errorMessage = null;
    });

    StoredAudio? output;
    try {
      final dotIndex = inputName.lastIndexOf('.');
      final baseName = dotIndex > 0
          ? inputName.substring(0, dotIndex)
          : inputName;
      final safeBaseName = baseName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final outputName = '${safeBaseName}_audio.${_outputFormat.extension}';
      output = await _storage.createOutput(
        outputName,
        mimeType: _outputFormat.mimeType,
      );
      if (output == null) {
        if (mounted) setState(() => _isConverting = false);
        return;
      }

      await _converter.convertToAudio(
        inputPath: inputPath,
        outputPath: output.ffmpegPath,
        format: _outputFormat,
        bitrate: _bitrate,
        onProgress: (progress) {
          if (mounted) setState(() => _progress = progress);
        },
      );

      if (!mounted) return;
      setState(() {
        _audio = output;
        _isConverting = false;
        _progress = 1;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${_outputFormat.label} guardado com sucesso no dispositivo.',
          ),
        ),
      );
    } on ConversionCancelledException {
      if (output != null) {
        try {
          await _storage.deleteOutput(output);
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        _isConverting = false;
        _progress = null;
        _errorMessage = 'Conversão cancelada. O ficheiro parcial foi removido.';
      });
    } catch (error) {
      if (output != null) {
        try {
          await _storage.deleteOutput(output);
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        _isConverting = false;
        _errorMessage = 'Falha na conversão: $error';
      });
    }
  }

  Future<void> _cancelConversion() => _converter.cancel();

  Future<void> _openAudio() async {
    final audio = _audio;
    if (audio == null) return;
    try {
      await _storage.openAudio(audio);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível abrir o ficheiro: $error')),
      );
    }
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hasActiveInput = _inputMode == _ConverterInputMode.video
        ? _video != null
        : _audioInput != null;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(
                    Icons.music_note_rounded,
                    color: colors.primary,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Conversor de áudio e vídeo',
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  'Converta vídeos MP4 ou ficheiros de áudio diretamente no dispositivo.\n'
                  'O ficheiro não é enviado para nenhum servidor.',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                SegmentedButton<_ConverterInputMode>(
                  segments: const [
                    ButtonSegment(
                      value: _ConverterInputMode.video,
                      label: Text('Vídeo MP4'),
                      icon: Icon(Icons.video_file_outlined),
                    ),
                    ButtonSegment(
                      value: _ConverterInputMode.audio,
                      label: Text('Áudio'),
                      icon: Icon(Icons.audio_file_outlined),
                    ),
                  ],
                  selected: {_inputMode},
                  onSelectionChanged: _isConverting
                      ? null
                      : (selection) => setState(() {
                          _inputMode = selection.first;
                          _errorMessage = null;
                        }),
                ),
                const SizedBox(height: 20),
                if (_inputMode == _ConverterInputMode.video) ...[
                  if (_video case final video?) ...[
                    _buildSelectedFileCard(
                      colors: colors,
                      icon: Icons.video_file_rounded,
                      name: video.name,
                      subtitle: _formatSize(video.sizeBytes),
                    ),
                    const SizedBox(height: 14),
                    _buildVideoPreview(video),
                    const SizedBox(height: 14),
                  ],
                ] else if (_audioInput case final audioInput?) ...[
                  _buildSelectedFileCard(
                    colors: colors,
                    icon: Icons.audio_file_rounded,
                    name: audioInput.name,
                    subtitle: audioInput.sizeBytes != null
                        ? _formatSize(audioInput.sizeBytes!)
                        : 'Ficheiro de áudio selecionado',
                  ),
                  const SizedBox(height: 14),
                ],
                OutlinedButton.icon(
                  onPressed: _isConverting ? null : _chooseOutputDirectory,
                  icon: const Icon(Icons.folder_open_rounded, size: 19),
                  label: Text(
                    _storage.directoryName == null
                        ? 'Escolher pasta de destino'
                        : 'Destino: ${_storage.directoryName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 10),
                if (_inputMode == _ConverterInputMode.video)
                  FilledButton.tonalIcon(
                    onPressed: _isConverting ? null : _selectVideo,
                    icon: const Icon(Icons.video_library_outlined, size: 19),
                    label: Text(
                      _video == null ? 'Selecionar vídeo MP4' : 'Trocar vídeo',
                    ),
                  )
                else
                  FilledButton.tonalIcon(
                    onPressed: _isConverting ? null : _pickAudioInput,
                    icon: const Icon(Icons.audiotrack_outlined, size: 19),
                    label: Text(
                      _audioInput == null
                          ? 'Selecionar ficheiro de áudio'
                          : 'Trocar ficheiro de áudio',
                    ),
                  ),
                if (hasActiveInput) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<AudioOutputFormat>(
                    initialValue: _outputFormat,
                    decoration: const InputDecoration(
                      labelText: 'Formato de saída',
                    ),
                    items: AudioOutputFormat.values
                        .map(
                          (format) => DropdownMenuItem(
                            value: format,
                            child: Text(format.label),
                          ),
                        )
                        .toList(),
                    onChanged: _isConverting
                        ? null
                        : (format) {
                            if (format == null) return;
                            setState(() {
                              _outputFormat = format;
                              if (!_availableBitrates.contains(_bitrate)) {
                                _bitrate = _availableBitrates.first;
                              }
                            });
                          },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _bitrate,
                    decoration: const InputDecoration(
                      labelText: 'Qualidade do áudio',
                    ),
                    items: _availableBitrates
                        .map(
                          (bitrate) => DropdownMenuItem(
                            value: bitrate,
                            child: Text(bitrate),
                          ),
                        )
                        .toList(),
                    onChanged: _isConverting
                        ? null
                        : (bitrate) {
                            if (bitrate != null) {
                              setState(() => _bitrate = bitrate);
                            }
                          },
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _isConverting
                        ? null
                        : (_inputMode == _ConverterInputMode.video
                              ? _convertVideo
                              : _convertAudio),
                    icon: const Icon(Icons.autorenew_rounded, size: 19),
                    label: Text('Converter para ${_outputFormat.label}'),
                  ),
                ],
                if (_isConverting) ...[
                  const SizedBox(height: 18),
                  LinearProgressIndicator(
                    value: _progress,
                    color: colors.primary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _progress == null
                        ? 'A converter ficheiro...'
                        : 'A converter... ${(_progress! * 100).round()}%',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _cancelConversion,
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('Cancelar operação'),
                    ),
                  ),
                ],
                if (_errorMessage != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    _errorMessage!,
                    style: TextStyle(color: colors.error, fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                ],
                if (_audio case final audio?) ...[
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Conversão concluída',
                          style: TextStyle(
                            color: colors.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(audio.fileName),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _openAudio,
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('Abrir ficheiro'),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                _buildFolderAudioPlayer(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedFileCard({
    required ColorScheme colors,
    required IconData icon,
    required String name,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(icon, color: colors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoPreview(SelectedVideo video) {
    final colors = Theme.of(context).colorScheme;
    final controller = _videoController;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: AspectRatio(
              aspectRatio: controller?.value.isInitialized == true
                  ? controller!.value.aspectRatio
                  : 16 / 9,
              child: ColoredBox(
                color: Colors.black,
                child: controller?.value.isInitialized == true
                    ? Semantics(
                        label: 'Prévia do vídeo ${video.name}',
                        child: VideoPlayer(controller!),
                      )
                    : Center(
                        child: CircularProgressIndicator(color: colors.primary),
                      ),
              ),
            ),
          ),
          if (controller?.value.isInitialized == true) ...[
            VideoProgressIndicator(
              controller!,
              allowScrubbing: true,
              colors: VideoProgressColors(
                playedColor: colors.primary,
                bufferedColor: Colors.white54,
                backgroundColor: Colors.black26,
              ),
            ),
            Row(
              children: [
                IconButton(
                  tooltip: controller.value.isPlaying
                      ? 'Pausar vídeo'
                      : 'Reproduzir vídeo',
                  onPressed: () => controller.value.isPlaying
                      ? controller.pause()
                      : controller.play(),
                  icon: Icon(
                    controller.value.isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                  ),
                ),
                Text(
                  'Prévia do vídeo',
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
                const Spacer(),
                Tooltip(
                  message: 'Converter este vídeo para áudio',
                  child: Icon(Icons.audiotrack_rounded, color: colors.primary),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFolderAudioPlayer() {
    final colors = Theme.of(context).colorScheme;
    final player = _playback?.player;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Áudio de vídeos sem converter',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Escolha uma pasta e ouça a faixa de áudio dos vídeos diretamente, sem criar arquivos MP3.',
            style: TextStyle(color: colors.onSurfaceVariant, height: 1.4),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _isLoadingFolder ? null : _selectVideoFolder,
            icon: _isLoadingFolder
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.folder_open_rounded),
            label: Text(
              _isLoadingFolder ? 'Lendo pasta...' : 'Escolher pasta de vídeos',
            ),
          ),
          if (_audioTracks.isNotEmpty && player != null) ...[
            const Divider(height: 24),
            StreamBuilder<bool>(
              stream: player.playingStream,
              initialData: player.playing,
              builder: (context, snapshot) {
                final playing = snapshot.data ?? false;
                return Row(
                  children: [
                    IconButton.filled(
                      tooltip: playing ? 'Pausar áudio' : 'Reproduzir áudio',
                      onPressed: _toggleFolderAudio,
                      icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: StreamBuilder<int?>(
                        stream: player.currentIndexStream,
                        initialData: player.currentIndex,
                        builder: (context, indexSnapshot) {
                          final index = indexSnapshot.data ?? 0;
                          return Text(
                            _audioTracks[index.clamp(
                                  0,
                                  _audioTracks.length - 1,
                                )]
                                .name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colors.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          );
                        },
                      ),
                    ),
                    IconButton(
                      tooltip: 'Vídeo anterior',
                      onPressed: player.hasPrevious
                          ? () => _playback?.skipToPrevious()
                          : null,
                      icon: const Icon(Icons.skip_previous_rounded),
                    ),
                    IconButton(
                      tooltip: 'Próximo vídeo',
                      onPressed: player.hasNext
                          ? () => _playback?.skipToNext()
                          : null,
                      icon: const Icon(Icons.skip_next_rounded),
                    ),
                  ],
                );
              },
            ),
            StreamBuilder<Duration?>(
              stream: player.durationStream,
              builder: (context, durationSnapshot) {
                final duration = durationSnapshot.data ?? Duration.zero;
                return StreamBuilder<Duration>(
                  stream: player.positionStream,
                  builder: (context, positionSnapshot) {
                    final position = positionSnapshot.data ?? Duration.zero;
                    final max = duration.inMilliseconds;
                    return Column(
                      children: [
                        Slider(
                          semanticFormatterCallback: (value) =>
                              'Posição ${Duration(milliseconds: value.round()).inSeconds} segundos',
                          value: max == 0
                              ? 0
                              : position.inMilliseconds
                                    .clamp(0, max)
                                    .toDouble(),
                          max: max > 0 ? max.toDouble() : 1,
                          onChanged: max == 0
                              ? null
                              : (value) => player.seek(
                                  Duration(milliseconds: value.round()),
                                ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            '${_formatDuration(position)} / ${_formatDuration(duration)}',
                            style: TextStyle(
                              color: colors.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 8),
            ..._audioTracks.asMap().entries.map((entry) {
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.video_file_outlined, color: colors.primary),
                title: Text(
                  entry.value.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.play_arrow_rounded),
                onTap: () => _playTrack(entry.key),
              );
            }),
          ],
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    final hours = duration.inHours;
    return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }
}
