import 'package:audio_service/audio_service.dart';
import 'package:material_ui/material_ui.dart';

import '../screens/player_screen.dart';
import '../services/media_playback_service.dart';

class MiniPlayerBar extends StatelessWidget {
  const MiniPlayerBar({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<MediaPlaybackService?>(
      valueListenable: MediaPlaybackService.handlerNotifier,
      builder: (context, service, _) {
        if (service == null) return const SizedBox.shrink();
        return StreamBuilder<MediaItem?>(
          stream: service.mediaItem,
          builder: (context, mediaSnapshot) {
            final item = mediaSnapshot.data;
            if (item == null) return const SizedBox.shrink();
            return Material(
              color: Theme.of(context).colorScheme.surfaceContainerHigh,
              child: InkWell(
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => PlayerScreen(
                      tracks: service.tracksInQueue,
                      initialIndex: service.currentIndex,
                      resumeCurrent: true,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
                  child: Row(
                    children: [
                      Icon(
                        Icons.graphic_eq_rounded,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                      ),
                      StreamBuilder<PlaybackState>(
                        stream: service.playbackState,
                        builder: (context, snapshot) {
                          final playing = snapshot.data?.playing ?? false;
                          return IconButton(
                            tooltip: playing ? 'Pausar' : 'Reproduzir',
                            onPressed: playing ? service.pause : service.play,
                            icon: Icon(
                              playing
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
