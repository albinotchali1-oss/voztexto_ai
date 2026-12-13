import 'package:audio_service/audio_service.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/models/app_section.dart';
import '../../player/screens/player_screen.dart';
import '../../player/services/media_playback_service.dart';

class HomePage extends StatelessWidget {
  const HomePage({required this.onOpenSection, super.key});

  final ValueChanged<AppSection> onOpenSection;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final padding = constraints.maxWidth > 640 ? 36.0 : 20.0;
          return ListView(
            padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.graphic_eq_rounded, color: colors.primary),
                        const SizedBox(width: 8),
                        Text(
                          'VOZTEXTO AI',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'O seu espaço multimédia.',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Explore os seus ficheiros, converta conteúdos localmente '
                      'ou transcreva áudio online.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () => onOpenSection(AppSection.library),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Abrir biblioteca'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              _buildPlaybackStatusCard(context, colors),
              Text('Módulos', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              for (final section in const [
                AppSection.library,
                AppSection.converter,
                AppSection.transcription,
              ]) ...[
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 8,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: colors.primaryContainer,
                      foregroundColor: colors.primary,
                      child: Icon(section.icon),
                    ),
                    title: Text(section.title),
                    subtitle: Text(section.subtitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => onOpenSection(section),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 8),
              Text(
                'Conversão e reprodução funcionam localmente. A transcrição '
                'necessita de ligação ao serviço online configurado.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPlaybackStatusCard(BuildContext context, ColorScheme colors) {
    return ValueListenableBuilder<MediaPlaybackService?>(
      valueListenable: MediaPlaybackService.handlerNotifier,
      builder: (context, service, _) {
        if (service == null) return const SizedBox.shrink();
        return StreamBuilder<MediaItem?>(
          stream: service.mediaItem,
          builder: (context, snapshot) {
            final item = snapshot.data;
            if (item == null || service.tracksInQueue.isEmpty) {
              return const SizedBox.shrink();
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reprodução atual',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: colors.primaryContainer,
                      foregroundColor: colors.primary,
                      child: const Icon(Icons.graphic_eq_rounded),
                    ),
                    title: Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: const Text('Tocar para abrir o reprodutor'),
                    trailing: const Icon(Icons.open_in_new_rounded),
                    onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => PlayerScreen(
                          tracks: service.tracksInQueue,
                          initialIndex: service.currentIndex,
                          resumeCurrent: true,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            );
          },
        );
      },
    );
  }
}
