import 'package:material_ui/material_ui.dart';

import '../../player/models/media_track.dart';
import '../../player/screens/player_screen.dart';
import '../services/media_library_service.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  final _library = MediaLibraryService();
  List<MediaTrack> _tracks = const [];
  List<MediaPlaylist> _playlists = const [];
  Set<String> _favorites = const {};
  LibraryViewMode _viewMode = LibraryViewMode.list;
  String _tab = 'all';
  bool _loading = true;
  bool _importing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    setState(() => _loading = true);
    try {
      final values = await Future.wait<Object>([
        _library.loadTracks(),
        _library.loadFavorites(),
        _library.loadPlaylists(),
        _library.loadViewMode(),
      ]);
      if (!mounted) return;
      setState(() {
        _tracks = values[0] as List<MediaTrack>;
        _favorites = values[1] as Set<String>;
        _playlists = values[2] as List<MediaPlaylist>;
        _viewMode = values[3] as LibraryViewMode;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Não foi possível carregar a biblioteca: $error';
      });
    }
  }

  Future<void> _importFolder() async {
    setState(() {
      _importing = true;
      _error = null;
    });
    try {
      final tracks = await _library.importFolder();
      if (!mounted) return;
      setState(() {
        _tracks = tracks;
        _importing = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _importing = false;
        _error = 'Não foi possível importar a pasta: $error';
      });
    }
  }

  Future<void> _toggleFavorite(MediaTrack track) async {
    final favorites = await _library.toggleFavorite(track.uri);
    if (mounted) setState(() => _favorites = favorites);
  }

  Future<void> _setViewMode(LibraryViewMode mode) async {
    setState(() => _viewMode = mode);
    await _library.saveViewMode(mode);
  }

  Future<String?> _createPlaylist() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _CreatePlaylistDialog(),
    );
    if (name == null || name.isEmpty) return null;
    await _library.savePlaylist(name, const []);
    await _reload();
    return name;
  }

  Future<void> _addToPlaylist(MediaTrack track) async {
    if (_playlists.isEmpty) {
      final createdName = await _createPlaylist();
      if (createdName == null) return;
      await _library.savePlaylist(createdName, [track.uri]);
      await _reload();
      return;
    }
    final name = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final playlist in _playlists)
              ListTile(
                leading: const Icon(Icons.queue_music_rounded),
                title: Text(playlist.name),
                onTap: () => Navigator.pop(context, playlist.name),
              ),
          ],
        ),
      ),
    );
    if (name == null) return;
    final playlist = _playlists.firstWhere((value) => value.name == name);
    await _library.savePlaylist(name, [...playlist.uris, track.uri]);
    await _reload();
  }

  Future<void> _deletePlaylist(MediaPlaylist playlist) async {
    await _library.deletePlaylist(playlist.name);
    await _reload();
  }

  void _play(List<MediaTrack> tracks, int index) {
    if (tracks.isEmpty) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PlayerScreen(tracks: tracks, initialIndex: index),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _tab == 'favorites'
        ? _tracks.where((track) => _favorites.contains(track.uri)).toList()
        : _tracks;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'all', label: Text('Tudo')),
                    ButtonSegment(value: 'favorites', label: Text('Favoritos')),
                    ButtonSegment(value: 'playlists', label: Text('Playlists')),
                  ],
                  selected: {_tab},
                  onSelectionChanged: (value) =>
                      setState(() => _tab = value.first),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Importar pasta',
                onPressed: _importing ? null : _importFolder,
                icon: _importing
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.create_new_folder_outlined),
              ),
            ],
          ),
        ),
        if (_tab != 'playlists')
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SegmentedButton<LibraryViewMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: LibraryViewMode.blocks,
                  label: Text('Blocos'),
                  icon: Icon(Icons.grid_view_rounded),
                ),
                ButtonSegment(
                  value: LibraryViewMode.list,
                  label: Text('Lista'),
                  icon: Icon(Icons.view_list_rounded),
                ),
                ButtonSegment(
                  value: LibraryViewMode.columns,
                  label: Text('Colunas'),
                  icon: Icon(Icons.view_column_rounded),
                ),
              ],
              selected: {_viewMode},
              onSelectionChanged: (selection) => _setViewMode(selection.first),
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (_loading)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else if (_tab == 'playlists')
          Expanded(child: _buildPlaylists())
        else if (filtered.isEmpty)
          Expanded(child: _buildEmptyState())
        else
          Expanded(child: _buildTrackCollection(filtered)),
      ],
    );
  }

  Widget _buildTrackCollection(List<MediaTrack> tracks) {
    final scrollView = switch (_viewMode) {
      LibraryViewMode.blocks => GridView.builder(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 240,
          mainAxisExtent: 184,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemCount: tracks.length,
        itemBuilder: (context, index) =>
            _buildBlockCard(tracks[index], tracks, index),
      ),
      LibraryViewMode.list => ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
        itemCount: tracks.length,
        itemBuilder: (context, index) =>
            _buildTrackTile(tracks[index], tracks, index),
      ),
      LibraryViewMode.columns => GridView.builder(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 320,
          mainAxisExtent: 92,
          crossAxisSpacing: 8,
          mainAxisSpacing: 4,
        ),
        itemCount: tracks.length,
        itemBuilder: (context, index) =>
            _buildTrackTile(tracks[index], tracks, index),
      ),
    };

    return RefreshIndicator(onRefresh: _reload, child: scrollView);
  }

  Widget _buildBlockCard(MediaTrack track, List<MediaTrack> queue, int index) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _play(queue, index),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(
                    track.kind == MediaKind.video
                        ? Icons.movie_outlined
                        : Icons.audiotrack_rounded,
                    size: 30,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  _buildTrackActions(track),
                ],
              ),
              const Spacer(),
              Text(
                track.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(track.kind == MediaKind.video ? 'Vídeo' : 'Áudio'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrackTile(MediaTrack track, List<MediaTrack> queue, int index) {
    final favorite = _favorites.contains(track.uri);
    return Card(
      child: ListTile(
        leading: Icon(
          track.kind == MediaKind.video
              ? Icons.movie_outlined
              : Icons.audiotrack_rounded,
        ),
        title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(track.kind == MediaKind.video ? 'Vídeo' : 'Áudio'),
        onTap: () => _play(queue, index),
        trailing: _buildTrackActions(track, favorite: favorite),
      ),
    );
  }

  Widget _buildTrackActions(MediaTrack track, {bool? favorite}) {
    final isFavorite = favorite ?? _favorites.contains(track.uri);
    return PopupMenuButton<String>(
      tooltip: 'Ações',
      onSelected: (action) {
        if (action == 'favorite') _toggleFavorite(track);
        if (action == 'playlist') _addToPlaylist(track);
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'favorite',
          child: Text(isFavorite ? 'Remover favorito' : 'Adicionar favorito'),
        ),
        const PopupMenuItem(
          value: 'playlist',
          child: Text('Adicionar a playlist'),
        ),
      ],
    );
  }

  Widget _buildPlaylists() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: _createPlaylist,
            icon: const Icon(Icons.playlist_add_rounded),
            label: const Text('Criar playlist'),
          ),
        ),
        const SizedBox(height: 8),
        if (_playlists.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('As playlists criadas aparecerão aqui.'),
          ),
        for (final playlist in _playlists)
          Card(
            child: ListTile(
              leading: const Icon(Icons.queue_music_rounded),
              title: Text(playlist.name),
              subtitle: Text('${playlist.uris.length} itens'),
              onTap: () {
                final tracks = playlist.uris
                    .map((uri) => _tracks.where((track) => track.uri == uri))
                    .where((matches) => matches.isNotEmpty)
                    .map((matches) => matches.first)
                    .toList();
                _play(tracks, 0);
              },
              trailing: IconButton(
                tooltip: 'Eliminar playlist',
                onPressed: () => _deletePlaylist(playlist),
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildEmptyState() {
    final isFavorites = _tab == 'favorites';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isFavorites
                  ? Icons.favorite_border_rounded
                  : Icons.folder_open_rounded,
              size: 42,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 14),
            Text(
              isFavorites ? 'Ainda sem favoritos' : 'A biblioteca está vazia',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              isFavorites
                  ? 'Marca conteúdos como favoritos para os encontrar aqui.'
                  : 'Escolhe uma pasta para adicionar referências aos teus ficheiros.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (!isFavorites) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _importing ? null : _importFolder,
                icon: const Icon(Icons.folder_open_rounded),
                label: const Text('Escolher pasta'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CreatePlaylistDialog extends StatefulWidget {
  const _CreatePlaylistDialog();

  @override
  State<_CreatePlaylistDialog> createState() => _CreatePlaylistDialogState();
}

class _CreatePlaylistDialogState extends State<_CreatePlaylistDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nova playlist'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 48,
        decoration: const InputDecoration(labelText: 'Nome'),
        onSubmitted: (value) => Navigator.pop(context, value.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Criar'),
        ),
      ],
    );
  }
}
