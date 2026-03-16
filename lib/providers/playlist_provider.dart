import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import '../models/playlist_model.dart';
import '../models/song_model.dart';

class PlaylistProvider extends ChangeNotifier {
  final _uuid = const Uuid();
  late Box<PlaylistModel> _box;
  List<PlaylistModel> _playlists = [];

  List<PlaylistModel> get playlists => _playlists;

  PlaylistProvider() {
    _init();
  }

  void _init() {
    _box = Hive.box<PlaylistModel>('playlists');
    _playlists = _box.values.toList();
    notifyListeners();
  }

  Future<PlaylistModel> createPlaylist(String name, {String? description}) async {
    final playlist = PlaylistModel(
      id: _uuid.v4(),
      name: name,
      description: description,
    );
    await _box.put(playlist.id, playlist);
    _playlists = _box.values.toList();
    notifyListeners();
    return playlist;
  }

  Future<void> deletePlaylist(String id) async {
    await _box.delete(id);
    _playlists = _box.values.toList();
    notifyListeners();
  }

  Future<void> renamePlaylist(String id, String newName) async {
    final playlist = _box.get(id);
    if (playlist != null) {
      final updated = playlist.copyWith(name: newName);
      await _box.put(id, updated);
      _playlists = _box.values.toList();
      notifyListeners();
    }
  }

  Future<void> addSongToPlaylist(String playlistId, SongModel song) async {
    final playlist = _box.get(playlistId);
    if (playlist != null && !playlist.songIds.contains(song.id)) {
      final ids = List<String>.from(playlist.songIds)..add(song.id);
      final updated = playlist.copyWith(songIds: ids);
      await _box.put(playlistId, updated);
      _playlists = _box.values.toList();
      notifyListeners();
    }
  }

  Future<void> removeSongFromPlaylist(String playlistId, String songId) async {
    final playlist = _box.get(playlistId);
    if (playlist != null) {
      final ids = List<String>.from(playlist.songIds)..remove(songId);
      final updated = playlist.copyWith(songIds: ids);
      await _box.put(playlistId, updated);
      _playlists = _box.values.toList();
      notifyListeners();
    }
  }

  Future<void> reorderPlaylist(
      String playlistId, int oldIndex, int newIndex) async {
    final playlist = _box.get(playlistId);
    if (playlist != null) {
      final ids = List<String>.from(playlist.songIds);
      final item = ids.removeAt(oldIndex);
      ids.insert(newIndex, item);
      final updated = playlist.copyWith(songIds: ids);
      await _box.put(playlistId, updated);
      _playlists = _box.values.toList();
      notifyListeners();
    }
  }

  PlaylistModel? getPlaylist(String id) => _box.get(id);

  bool isSongInPlaylist(String playlistId, String songId) {
    final playlist = _box.get(playlistId);
    return playlist?.songIds.contains(songId) ?? false;
  }

  /// Returns resolved SongModels for a playlist given a full song list.
  List<SongModel> getSongsForPlaylist(
    PlaylistModel playlist, {
    required List<SongModel> allSongs,
  }) {
    final songMap = {for (final s in allSongs) s.id: s};
    return playlist.songIds
        .where((id) => songMap.containsKey(id))
        .map((id) => songMap[id]!)
        .toList();
  }
}
