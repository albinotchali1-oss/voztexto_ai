import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../models/media_track.dart';

class MediaPlaybackService extends BaseAudioHandler
    with QueueHandler, SeekHandler {
  MediaPlaybackService() {
    _player.playerStateStream.listen(_publishState);
    _player.positionStream.listen((position) {
      _position.value = position;
    });
    _player.durationStream.listen((duration) {
      _duration.value = duration ?? Duration.zero;
      _publishCurrentItemDuration(duration);
    });
    _player.currentIndexStream.listen(_publishCurrentItem);
    _player.playbackEventStream.listen(
      (_) => _publishState(_player.playerState),
      onError: (Object error, StackTrace stackTrace) {
        _lastPlaybackError.value = error.toString();
      },
    );
  }

  static MediaPlaybackService? _instance;
  static Future<MediaPlaybackService> initialize() async {
    final existing = _instance;
    if (existing != null) return existing;
    final handler = await AudioService.init(
      builder: MediaPlaybackService.new,
      config: AudioServiceConfig(
        androidNotificationChannelId: 'ai.voztexto.media.playback',
        androidNotificationChannelName: 'Reprodução multimédia',
        androidNotificationOngoing: true,
        androidStopForegroundOnPause: false,
      ),
    );
    final service = handler;
    _instance = service;
    handlerNotifier.value = service;
    return service;
  }

  static MediaPlaybackService? get instance => _instance;
  static final ValueNotifier<MediaPlaybackService?> handlerNotifier =
      ValueNotifier(null);

  final AudioPlayer _player = AudioPlayer(handleInterruptions: true);
  final ValueNotifier<Duration> _position = ValueNotifier(Duration.zero);
  final ValueNotifier<Duration> _duration = ValueNotifier(Duration.zero);
  final ValueNotifier<String?> _lastPlaybackError = ValueNotifier(null);

  AudioPlayer get player => _player;
  ValueListenable<Duration> get position => _position;
  ValueListenable<Duration> get duration => _duration;
  ValueListenable<String?> get lastPlaybackError => _lastPlaybackError;
  MediaTrack? get currentTrack {
    final index = _player.currentIndex;
    final items = queue.value;
    if (index == null || index < 0 || index >= items.length) return null;
    final item = items[index];
    final uri = Uri.tryParse(item.id);
    if (uri == null) return null;
    return MediaTrack(
      uri: item.id,
      title: item.title,
      kind: item.extras?['kind'] == MediaKind.video.name
          ? MediaKind.video
          : MediaKind.audio,
    );
  }

  int get currentIndex => _player.currentIndex ?? 0;
  List<MediaTrack> get tracksInQueue => queue.value
      .map((item) {
        return MediaTrack(
          uri: item.id,
          title: item.title,
          kind: item.extras?['kind'] == MediaKind.video.name
              ? MediaKind.video
              : MediaKind.audio,
        );
      })
      .toList(growable: false);

  Future<void> playTracks(
    List<MediaTrack> tracks, {
    int initialIndex = 0,
    bool autoplay = true,
  }) async {
    if (tracks.isEmpty) return;
    final items = tracks.map(_toMediaItem).toList(growable: false);
    queue.add(items);
    _lastPlaybackError.value = null;
    final sources = tracks
        .map(
          (track) =>
              AudioSource.uri(Uri.parse(track.uri), tag: _toMediaItem(track)),
        )
        .toList(growable: false);
    await _player.setAudioSources(
      sources,
      initialIndex: initialIndex.clamp(0, tracks.length - 1),
    );
    if (autoplay) unawaited(_startPlayback());
  }

  Future<void> _startPlayback() async {
    try {
      await _player.play();
    } catch (error) {
      _lastPlaybackError.value = error.toString();
    }
  }

  Future<void> playTrack(MediaTrack track) => playTracks([track]);

  MediaItem _toMediaItem(MediaTrack track) => MediaItem(
    id: track.uri,
    title: track.title,
    album: 'VozTexto AI',
    extras: {'kind': track.kind.name},
  );

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() async {
    if (_player.hasNext) await _player.seekToNext();
  }

  @override
  Future<void> skipToPrevious() async {
    if (_player.hasPrevious) await _player.seekToPrevious();
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    if (index < 0 || index >= queue.value.length) return;
    await _player.seek(Duration.zero, index: index);
    await _player.play();
  }

  void _publishCurrentItem(int? index) {
    if (index == null || index < 0 || index >= queue.value.length) return;
    mediaItem.add(queue.value[index]);
  }

  void _publishCurrentItemDuration(Duration? duration) {
    final index = _player.currentIndex;
    if (index == null || index < 0 || index >= queue.value.length) return;
    final items = [...queue.value];
    items[index] = items[index].copyWith(duration: duration);
    queue.add(items);
    mediaItem.add(items[index]);
  }

  void _publishState(PlayerState playerState) {
    final index = _player.currentIndex ?? 0;
    final isPlaying = playerState.playing;
    final processingState = switch (playerState.processingState) {
      ProcessingState.idle => AudioProcessingState.idle,
      ProcessingState.loading => AudioProcessingState.loading,
      ProcessingState.buffering => AudioProcessingState.buffering,
      ProcessingState.ready => AudioProcessingState.ready,
      ProcessingState.completed => AudioProcessingState.completed,
    };
    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          if (isPlaying) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
          MediaControl.stop,
        ],
        androidCompactActionIndices: const [0, 1, 2],
        systemActions: const {MediaAction.seek},
        processingState: processingState,
        playing: isPlaying,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
        queueIndex: index,
      ),
    );
  }
}
