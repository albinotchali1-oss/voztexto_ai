import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../models/media_track.dart';
import '../services/media_playback_service.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({
    required this.tracks,
    this.initialIndex = 0,
    this.resumeCurrent = false,
    super.key,
  });

  final List<MediaTrack> tracks;
  final int initialIndex;
  final bool resumeCurrent;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late final Future<MediaPlaybackService> _serviceFuture;
  VideoPlayerController? _videoController;
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<bool>? _playingSubscription;
  StreamSubscription<int?>? _indexSubscription;
  String? _videoUri;
  String? _error;

  @override
  void initState() {
    super.initState();
    _serviceFuture = _preparePlayback();
  }

  Future<MediaPlaybackService> _preparePlayback() async {
    final service = await MediaPlaybackService.initialize();
    final sameQueue =
        service.tracksInQueue.length == widget.tracks.length &&
        service.tracksInQueue.asMap().entries.every(
          (entry) => entry.value.uri == widget.tracks[entry.key].uri,
        );
    if (!widget.resumeCurrent || !sameQueue) {
      await service.playTracks(
        widget.tracks,
        initialIndex: widget.initialIndex,
      );
    }
    _positionSubscription = service.player.positionStream.listen(_syncVideo);
    _playingSubscription = service.player.playingStream.listen((playing) {
      final video = _videoController;
      if (video == null || !video.value.isInitialized) return;
      if (playing) {
        video.play();
      } else {
        video.pause();
      }
    });
    _indexSubscription = service.player.currentIndexStream.listen((_) {
      _loadCurrentVideo(service);
    });
    await _loadCurrentVideo(service);
    return service;
  }

  Future<void> _loadCurrentVideo(MediaPlaybackService service) async {
    final track = service.currentTrack;
    final uri = track?.kind == MediaKind.video ? track!.uri : null;
    if (_videoUri == uri) return;
    _videoUri = uri;
    final old = _videoController;
    _videoController = null;
    await old?.dispose();
    if (!mounted || uri == null) {
      if (mounted) setState(() {});
      return;
    }
    final controller = VideoPlayerController.networkUrl(Uri.parse(uri));
    _videoController = controller;
    try {
      await controller.initialize();
      await controller.setVolume(0);
      if (!mounted || _videoController != controller) return;
      if (service.player.playing) await controller.play();
      setState(() => _error = null);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Não foi possível apresentar este vídeo: $error');
    }
  }

  void _syncVideo(Duration position) {
    final controller = _videoController;
    if (controller == null || !controller.value.isInitialized) return;
    final difference = (controller.value.position - position).inMilliseconds;
    if (difference.abs() > 700) unawaited(controller.seekTo(position));
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _playingSubscription?.cancel();
    _indexSubscription?.cancel();
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reprodutor')),
      body: FutureBuilder<MediaPlaybackService>(
        future: _serviceFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Não foi possível iniciar o reprodutor: ${snapshot.error}',
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final service = snapshot.data!;
          return ValueListenableBuilder<Duration>(
            valueListenable: service.duration,
            builder: (context, duration, _) => ValueListenableBuilder<Duration>(
              valueListenable: service.position,
              builder: (context, position, _) => ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (service.currentTrack?.kind == MediaKind.video)
                    _videoSurface(),
                  const SizedBox(height: 20),
                  StreamBuilder<MediaItem?>(
                    stream: service.mediaItem,
                    builder: (context, itemSnapshot) => Text(
                      itemSnapshot.data?.title ?? 'A carregar…',
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Slider(
                    value: duration.inMilliseconds <= 0
                        ? 0
                        : position.inMilliseconds
                              .clamp(0, duration.inMilliseconds)
                              .toDouble(),
                    max: duration.inMilliseconds > 0
                        ? duration.inMilliseconds.toDouble()
                        : 1,
                    onChanged: duration.inMilliseconds == 0
                        ? null
                        : (value) => service.seek(
                            Duration(milliseconds: value.round()),
                          ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_format(position)),
                      Text(_format(duration)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  StreamBuilder<PlaybackState>(
                    stream: service.playbackState,
                    builder: (context, stateSnapshot) {
                      final playing = stateSnapshot.data?.playing ?? false;
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            tooltip: 'Recuar 10 segundos',
                            onPressed: () => service.seek(
                              position - const Duration(seconds: 10),
                            ),
                            icon: const Icon(Icons.replay_10_rounded),
                            iconSize: 34,
                          ),
                          IconButton.filled(
                            tooltip: playing ? 'Pausar' : 'Reproduzir',
                            onPressed: playing ? service.pause : service.play,
                            icon: Icon(
                              playing
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                            ),
                            iconSize: 38,
                          ),
                          IconButton(
                            tooltip: 'Avançar 10 segundos',
                            onPressed: () => service.seek(
                              position + const Duration(seconds: 10),
                            ),
                            icon: const Icon(Icons.forward_10_rounded),
                            iconSize: 34,
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(Icons.volume_down_rounded),
                      Expanded(
                        child: StreamBuilder<double>(
                          stream: service.player.volumeStream,
                          initialData: service.player.volume,
                          builder: (context, value) => Slider(
                            value: value.data ?? 1,
                            onChanged: service.player.setVolume,
                          ),
                        ),
                      ),
                      const Icon(Icons.volume_up_rounded),
                    ],
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 24),
                  Text('Fila', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  ...service.tracksInQueue.asMap().entries.map((entry) {
                    return ListTile(
                      leading: Icon(
                        entry.value.kind == MediaKind.video
                            ? Icons.movie_outlined
                            : Icons.music_note_rounded,
                      ),
                      title: Text(entry.value.title),
                      selected: entry.key == service.currentIndex,
                      onTap: () => service.skipToQueueItem(entry.key),
                    );
                  }),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _videoSurface() {
    final controller = _videoController;
    if (controller == null || !controller.value.isInitialized) {
      return const AspectRatio(
        aspectRatio: 16 / 9,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: AspectRatio(
        aspectRatio: controller.value.aspectRatio,
        child: VideoPlayer(controller),
      ),
    );
  }

  String _format(Duration value) {
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return value.inHours > 0
        ? '${value.inHours}:$minutes:$seconds'
        : '$minutes:$seconds';
  }
}
