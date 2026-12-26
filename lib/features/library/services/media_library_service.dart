import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../player/models/media_track.dart';

class MediaPlaylist {
  const MediaPlaylist({required this.name, required this.uris});

  final String name;
  final List<String> uris;
}

enum LibraryViewMode { blocks, list, columns }

class MediaLibraryService {
  static const _channel = MethodChannel(
    'com.example.voztexto_ai/output_directory',
  );
  static const _tracksKey = 'library_tracks_v1';
  static const _favoritesKey = 'library_favorites_v1';
  static const _playlistsKey = 'library_playlists_v1';
  static const _foldersKey = 'library_folders_v1';
  static const _viewModeKey = 'library_view_mode_v1';

  Future<LibraryViewMode> loadViewMode() async {
    final prefs = await SharedPreferences.getInstance();
    final storedMode = prefs.getString(_viewModeKey);
    return LibraryViewMode.values.firstWhere(
      (mode) => mode.name == storedMode,
      orElse: () => LibraryViewMode.list,
    );
  }

  Future<void> saveViewMode(LibraryViewMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_viewModeKey, mode.name);
  }

  Future<List<MediaTrack>> loadTracks() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getString(_tracksKey);
    if (encoded == null) return const [];
    final list = jsonDecode(encoded) as List<dynamic>;
    return list
        .map((item) => MediaTrack.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<List<MediaTrack>> importFolder() async {
    final result = await _channel.invokeMapMethod<String, dynamic>(
      'pickMediaFolder',
    );
    if (result == null) return const [];
    final folderUri = result['folderUri'] as String?;
    final files = result['files'] as List<dynamic>? ?? const [];
    final imported = files
        .map((entry) {
          final item = entry as Map<Object?, Object?>;
          return MediaTrack(
            uri: item['uri']! as String,
            title: item['name']! as String,
            kind: item['kind'] == 'video' ? MediaKind.video : MediaKind.audio,
          );
        })
        .toList(growable: false);

    final prefs = await SharedPreferences.getInstance();
    final current = await loadTracks();
    final merged = <String, MediaTrack>{
      for (final track in current) track.uri: track,
      for (final track in imported) track.uri: track,
    }.values.toList(growable: false);
    await prefs.setString(
      _tracksKey,
      jsonEncode(merged.map((track) => track.toJson()).toList()),
    );
    if (folderUri != null) {
      final folders = prefs.getStringList(_foldersKey) ?? <String>[];
      if (!folders.contains(folderUri)) {
        await prefs.setStringList(_foldersKey, [...folders, folderUri]);
      }
    }
    return merged;
  }

  Future<Set<String>> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_favoritesKey) ?? const []).toSet();
  }

  Future<Set<String>> toggleFavorite(String uri) async {
    final prefs = await SharedPreferences.getInstance();
    final favorites = (prefs.getStringList(_favoritesKey) ?? <String>[])
        .toSet();
    if (!favorites.add(uri)) favorites.remove(uri);
    await prefs.setStringList(_favoritesKey, favorites.toList());
    return favorites;
  }

  Future<List<MediaPlaylist>> loadPlaylists() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_playlistsKey);
    if (raw == null) return const [];
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.entries
        .map(
          (entry) => MediaPlaylist(
            name: entry.key,
            uris: (entry.value as List<dynamic>).cast<String>(),
          ),
        )
        .toList(growable: false);
  }

  Future<void> savePlaylist(String name, List<String> uris) async {
    final prefs = await SharedPreferences.getInstance();
    final playlists = <String, dynamic>{
      if (prefs.getString(_playlistsKey) case final raw?)
        ...jsonDecode(raw) as Map<String, dynamic>,
    };
    playlists[name] = uris.toSet().toList();
    await prefs.setString(_playlistsKey, jsonEncode(playlists));
  }

  Future<void> deletePlaylist(String name) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_playlistsKey);
    if (raw == null) return;
    final playlists = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    playlists.remove(name);
    await prefs.setString(_playlistsKey, jsonEncode(playlists));
  }
}
