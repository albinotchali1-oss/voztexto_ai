import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voztexto_ai/features/converter/services/audio_converter_service.dart';
import 'package:voztexto_ai/features/library/services/media_library_service.dart';
import 'package:voztexto_ai/features/player/models/media_track.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('MediaTrack', () {
    test('serializa e desserializa corretamente com fallback seguro', () {
      const video = MediaTrack(
        uri: 'content://media/video/1',
        title: 'Aula.mp4',
        kind: MediaKind.video,
      );
      final roundTrip = MediaTrack.fromJson(video.toJson());
      expect(roundTrip.uri, video.uri);
      expect(roundTrip.title, video.title);
      expect(roundTrip.kind, MediaKind.video);

      final fallback = MediaTrack.fromJson({
        'uri': 'content://media/audio/2',
        'title': 'Nota.mp3',
        'kind': 'desconhecido',
      });
      expect(fallback.kind, MediaKind.audio);
    });
  });

  group('MediaLibraryService', () {
    test('gere favoritos e playlists de forma persistente', () async {
      final service = MediaLibraryService();

      expect(await service.loadTracks(), isEmpty);
      expect(await service.loadFavorites(), isEmpty);
      expect(await service.loadPlaylists(), isEmpty);

      final added = await service.toggleFavorite('content://audio/1');
      expect(added, contains('content://audio/1'));

      final removed = await service.toggleFavorite('content://audio/1');
      expect(removed, isEmpty);

      await service.savePlaylist('Estudo', [
        'content://audio/1',
        'content://audio/1',
        'content://video/2',
      ]);
      final playlists = await service.loadPlaylists();
      expect(playlists, hasLength(1));
      expect(playlists.first.name, 'Estudo');
      expect(playlists.first.uris, ['content://audio/1', 'content://video/2']);

      await service.deletePlaylist('Estudo');
      expect(await service.loadPlaylists(), isEmpty);
    });
  });

  group('AudioOutputFormat', () {
    test('define codecs, extensões e MIME types corretos', () {
      expect(AudioOutputFormat.mp3.codec, 'libmp3lame');
      expect(AudioOutputFormat.mp3.extension, 'mp3');
      expect(AudioOutputFormat.mp3.mimeType, 'audio/mpeg');

      expect(AudioOutputFormat.ogg.codec, 'libvorbis');
      expect(AudioOutputFormat.ogg.extension, 'ogg');
      expect(AudioOutputFormat.ogg.mimeType, 'audio/ogg');

      expect(AudioOutputFormat.opus.codec, 'libopus');
      expect(AudioOutputFormat.opus.extension, 'opus');
      expect(AudioOutputFormat.opus.mimeType, 'audio/opus');
    });
  });
}
