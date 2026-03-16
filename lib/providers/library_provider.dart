import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_media_metadata/flutter_media_metadata.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import 'package:hive/hive.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:on_audio_query/on_audio_query.dart' as oaq;
import 'package:path_provider/path_provider.dart';
import '../models/song_model.dart';
import '../services/metadata_service.dart';
import 'download_provider.dart';

enum SortBy { title, artist, album, duration, dateAdded }

class AlbumModel {
  final String id;
  final String name;
  final String artist;
  final String? coverArt;
  final List<SongModel> songs;
  final int? year;

  AlbumModel({
    required this.id,
    required this.name,
    required this.artist,
    this.coverArt,
    required this.songs,
    this.year,
  });

  int get songCount => songs.length;
  Duration get totalDuration => songs.fold(
      Duration.zero, (sum, s) => sum + Duration(milliseconds: s.duration));
}

class ArtistModel {
  final String id;
  final String name;
  final List<SongModel> songs;
  final List<AlbumModel> albums;

  ArtistModel({
    required this.id,
    required this.name,
    required this.songs,
    required this.albums,
  });

  int get songCount => songs.length;
  int get albumCount => albums.length;
}

class LibraryProvider extends ChangeNotifier {
  final _uuid = const Uuid();
  final _metadataService = MetadataService();
  final _audioQuery = oaq.OnAudioQuery();

  DownloadProvider? _downloadProvider;
  StreamSubscription? _downloadSubscription;

  @override
  void dispose() {
    _downloadSubscription?.cancel();
    super.dispose();
  }

  void updateDownloadProvider(DownloadProvider provider) {
    if (_downloadProvider == provider) return;
    _downloadProvider = provider;
    _downloadSubscription?.cancel();
    _downloadSubscription = provider.onDownloadFinished.listen((event) {
      debugPrint('LibraryProvider: New download detected: $event. Rescanning...');
      fetchDeviceMusic();
    });
  }

  List<SongModel> _allSongs = [];
  List<AlbumModel> _albums = [];
  List<ArtistModel> _artists = [];
  List<String> _genres = [];
  final Map<String, int> _genreCounts = {};

  bool _isLoading = false;
  bool _hasPermission = false;
  String _searchQuery = '';
  SortBy _sortBy = SortBy.title;
  bool _sortAscending = true;
  List<SongModel>? _cachedSongs;

  bool get isLoading => _isLoading;
  bool get hasPermission => _hasPermission;
  String get searchQuery => _searchQuery;
  SortBy get sortBy => _sortBy;
  bool get sortAscending => _sortAscending;

  List<SongModel> get allSongs {
    if (_cachedSongs != null) return _cachedSongs!;
    _cachedSongs = _filteredAndSorted(_allSongs);
    return _cachedSongs!;
  }
  
  List<AlbumModel> get albums => _albums;
  List<ArtistModel> get artists => _artists;
  List<String> get genres => _genres;

  int getSongsCountByGenre(String genre) => _genreCounts[genre] ?? 0;

  // ── Smart Playlists ──────────────────────────────────────────
  List<SongModel> get mostPlayed {
    final sorted = List<SongModel>.from(_allSongs)
      ..sort((a, b) => b.playCount.compareTo(a.playCount));
    return sorted.where((s) => s.playCount > 0).take(30).toList();
  }

  List<SongModel> get recentlyAdded {
    final sorted = List<SongModel>.from(_allSongs)
      ..sort((a, b) => (b.lastPlayed ?? DateTime(0)).compareTo(a.lastPlayed ?? DateTime(0)));
    return sorted.take(30).toList();
  }

  List<SongModel> get neverPlayed =>
      _allSongs.where((s) => s.playCount == 0).toList();

  Duration get totalListeningTime => _allSongs.fold(
    Duration.zero,
    (sum, s) => sum + Duration(milliseconds: s.duration * s.playCount),
  );

  int get totalSongs => _allSongs.length;
  Duration get totalDuration => _allSongs.fold(
      Duration.zero, (sum, s) => sum + Duration(milliseconds: s.duration));

  /// Opens a folder picker and scans all audio files inside
  Future<void> requestPermissionAndLoad() async {
    _isLoading = true;
    notifyListeners();

    if (Platform.isAndroid) {
      final audioStatus = await Permission.audio.request();
      if (!audioStatus.isGranted) {
        final storageStatus = await Permission.storage.request();
        if (!storageStatus.isGranted && !audioStatus.isGranted) {
          _isLoading = false;
          _hasPermission = false;
          notifyListeners();
          return;
        }
      }
    } else if (Platform.isIOS) {
      final mediaStatus = await Permission.mediaLibrary.request();
      if (!mediaStatus.isGranted) {
        _isLoading = false;
        _hasPermission = false;
        notifyListeners();
        return;
      }
    }

    _hasPermission = true;
    notifyListeners();
    await fetchDeviceMusic();
  }

  /// Attempt to fetch music directly from the device via MediaStore
  Future<void> fetchDeviceMusic() async {
    _isLoading = true;
    notifyListeners();

    try {
      final hasPermission = await _audioQuery.checkAndRequest(retryRequest: true);
      if (!hasPermission) {
        _isLoading = false;
        _hasPermission = false;
        notifyListeners();
        return;
      }

      final queriedSongs = await _audioQuery.querySongs(
        sortType: null,
        orderType: oaq.OrderType.ASC_OR_SMALLER,
        uriType: oaq.UriType.EXTERNAL,
        ignoreCase: true,
      );

      final settingsBox = Hive.box('settings');
      final skipWhatsApp = settingsBox.get('skipWhatsApp', defaultValue: false);

      final List<SongModel> songs = [];
      const batchSize = 10;
      for (int i = 0; i < queriedSongs.length; i += batchSize) {
        final batch = queriedSongs.skip(i).take(batchSize);
        await Future.wait(batch.map((s) async {
          final path = s.data;
          if (skipWhatsApp && path.contains('WhatsApp')) {
            return; // Skip WhatsApp media
          }
          
          try {
            final cache = Hive.box('metadata_cache');
            final songCache = cache.get(s.id.toString());
            String? artPath = songCache?['localArtPath'];

            if (artPath == null || !File(artPath).existsSync()) {
              final artworkBytes = await _audioQuery.queryArtwork(
                s.id,
                oaq.ArtworkType.AUDIO,
                format: oaq.ArtworkFormat.JPEG,
                size: 150,
              );
              
              if (artworkBytes != null && artworkBytes.isNotEmpty) {
                final dir = await getTemporaryDirectory();
                final artFile = File('${dir.path}/art_${s.id}.jpg');
                await artFile.writeAsBytes(artworkBytes);
                artPath = artFile.path;
                
                final songCache = Map<String, dynamic>.from(cache.get(s.id.toString(), defaultValue: {}));
                songCache['localArtPath'] = artPath;
                await cache.put(s.id.toString(), songCache);
              }
            }

            songs.add(
              SongModel(
                id: s.id.toString(),
                title: s.title,
                artist: s.artist ?? 'Unknown Artist',
                album: s.album ?? 'Unknown Album',
                albumArt: artPath,
                filePath: s.data,
                duration: s.duration ?? 0,
                year: null, 
                genre: s.genre,
                trackNumber: s.track,
                size: s.size,
              ),
            );
          } catch (e) {
            debugPrint('Error mapping song: $e');
          }
        }));
      }

      _allSongs = songs;
      _cachedSongs = null; // Clear cache
      await _applyCacheToSongs();

      // Trigger background Wi-Fi fetch for metadata
      _autoFetchIfWifi();
    } catch (e) {
      debugPrint('Error fetching music: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Add individual audio files via file picker
  Future<void> pickFiles() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      allowMultiple: true,
    );

    if (result != null) {
      _isLoading = true;
      notifyListeners();
      
      final newSongs = <SongModel>[];
      for (final file in result.files) {
        if (file.path != null && !_allSongs.any((s) => s.filePath == file.path)) {
           // We fallback to file picker parsing if they manually add a file
           final song = await _readMetadata(file.path!);
           if (song != null) newSongs.add(song);
        }
      }
      _allSongs = [..._allSongs, ...newSongs];
      _buildIndexes();
      
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Rescan local device
  Future<void> scanLibrary() => fetchDeviceMusic();

  /// Attempt to fetch missing metadata for all songs in the library
  Future<void> autoFetchMissingMetadata({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      notifyListeners();
    }

    final cache = Hive.box('metadata_cache');
    var updated = false;

    for (int i = 0; i < _allSongs.length; i++) {
        final song = _allSongs[i];
        bool changed = false;
        Map<String, dynamic> songCache = 
            Map<String, dynamic>.from(cache.get(song.id, defaultValue: {}));

        // 1. Fetch Track Info/Art if missing
        if (song.albumArt == null || song.year == null) {
           final info = await _metadataService.fetchTrackInfo(song.title, song.artist);
           if (info != null) {
              songCache['coverArtUrl'] = info['coverArtUrl'];
              songCache['year'] = info['year'];
              songCache['title'] = info['title'];
              songCache['album'] = info['album'];
              changed = true;
           }
        }

        // 2. Fetch Lyrics if not cached
        if (!songCache.containsKey('lyrics_synced') && !songCache.containsKey('lyrics_plain')) {
           final lyrics = await _metadataService.fetchLyrics(
               songCache['title'] ?? song.title, 
               song.artist, 
               songCache['album'] ?? song.album, 
               song.duration
           );
           
           if (lyrics != null && (lyrics['synced']!.isNotEmpty || lyrics['plain']!.isNotEmpty)) {
              songCache['lyrics_synced'] = lyrics['synced'];
              songCache['lyrics_plain'] = lyrics['plain'];
              changed = true;
           }
        }

        if (changed) {
           await cache.put(song.id, songCache);
           updated = true;
        }
    }

    if (updated) {
        // Re-read metadata from cache to update the in-memory items
        await _applyCacheToSongs();
    }

    if (!silent) {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Manually override metadata for a specific song
  Future<void> updateLocalMetadata(String songId, {String? title, String? artist, String? album}) async {
    final cache = Hive.box('metadata_cache');
    var songCache = Map<String, dynamic>.from(cache.get(songId, defaultValue: {}));
    
    if (title != null) songCache['title'] = title;
    // Artist is core to SongModel, but we cache album and title usually. 
    // We can just store artist override in cache too.
    if (artist != null) songCache['artist'] = artist;
    if (album != null) songCache['album'] = album;
    
    await cache.put(songId, songCache);
    await _applyCacheToSongs();
    notifyListeners();
  }

  Future<void> _applyCacheToSongs() async {
    final cache = Hive.box('metadata_cache');
    for (int i = 0; i < _allSongs.length; i++) {
        final song = _allSongs[i];
        final songCache = cache.get(song.id);
        if (songCache != null) {
            _allSongs[i] = song.copyWith(
                title: songCache['title'] ?? song.title,
                artist: songCache['artist'] ?? song.artist,
                album: songCache['album'] ?? song.album,
                year: songCache['year'] ?? song.year,
                // Here we just store the URL, so it can be picked up by CachedNetworkImage 
                // in the UI, or locally if it's a path.
                albumArt: songCache['coverArtUrl'] ?? song.albumArt, 
            );
        }
    }
    _buildIndexes();
  }

  // ── Background Operations ────────────────────────────────────

  Future<void> _autoFetchIfWifi() async {
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      
      // Since connectivityResult is a List<ConnectivityResult> in version 7.x
      final hasWifi = connectivityResult.contains(ConnectivityResult.wifi) || 
                      connectivityResult.contains(ConnectivityResult.ethernet);
                      
      if (hasWifi) {
        debugPrint('Wi-Fi connection detected. Starting silent auto-fetch for missing metadata...');
        await autoFetchMissingMetadata(silent: true);
      } else {
        debugPrint('No Wi-Fi detected. Skipping background metadata fetch.');
      }
    } catch (e) {
      debugPrint('Error checking Wi-Fi status: $e');
    }
  }

  // ── Private helpers ──────────────────────────────────────────



  Future<SongModel?> _readMetadata(String filePath) async {
    try {
      final metadata = await MetadataRetriever.fromFile(File(filePath));

      final file = File(filePath);
      final stat = file.statSync();

      // Save embedded album art to a temp file so we can display it
      String? artPath;
      if (metadata.albumArt != null) {
        final tempDir = Directory.systemTemp;
        final artFile = File(
            '${tempDir.path}/art_${filePath.hashCode.abs()}.jpg');
        if (!artFile.existsSync()) {
          await artFile.writeAsBytes(metadata.albumArt!);
        }
        artPath = artFile.path;
      }

      return SongModel(
        id: filePath.hashCode.abs().toString(),
        title: metadata.trackName?.isNotEmpty == true
            ? metadata.trackName!
            : p.basenameWithoutExtension(filePath),
        artist: metadata.trackArtistNames?.join(', ') ?? 'Unknown Artist',
        album: metadata.albumName ?? 'Unknown Album',
        albumArt: artPath,
        filePath: filePath,
        duration: metadata.trackDuration ?? 0,
        year: metadata.year,
        genre: metadata.genre,
        trackNumber: metadata.trackNumber,
        size: stat.size,
      );
    } catch (e) {
      // Fallback: create minimal entry from filename
      try {
        final file = File(filePath);
        final stat = file.statSync();
        return SongModel(
          id: filePath.hashCode.abs().toString(),
          title: p.basenameWithoutExtension(filePath),
          artist: 'Unknown Artist',
          album: 'Unknown Album',
          filePath: filePath,
          duration: 0,
          size: stat.size,
        );
      } catch (_) {
        return null;
      }
    }
  }

  void _buildIndexes() {
    // Albums
    final albumMap = <String, List<SongModel>>{};
    for (final song in _allSongs) {
      albumMap.putIfAbsent(song.album, () => []).add(song);
    }
    _albums = albumMap.entries
        .map((e) => AlbumModel(
              id: _uuid.v4(),
              name: e.key,
              artist: e.value.first.artist,
              coverArt: e.value.first.albumArt,
              songs: e.value,
              year: e.value.first.year,
            ))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    // Artists
    final artistMap = <String, List<SongModel>>{};
    for (final song in _allSongs) {
      artistMap.putIfAbsent(song.artist, () => []).add(song);
    }
    _artists = artistMap.entries
        .map((e) {
          final artistAlbums = _albums.where((a) => a.artist == e.key).toList();
          return ArtistModel(
            id: _uuid.v4(),
            name: e.key,
            songs: e.value,
            albums: artistAlbums,
          );
        })
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    // Genres
    _genreCounts.clear();
    final genreSet = <String>{};
    for (final song in _allSongs) {
      if (song.genre != null && song.genre!.isNotEmpty) {
        genreSet.add(song.genre!);
        _genreCounts[song.genre!] = (_genreCounts[song.genre!] ?? 0) + 1;
      }
    }
    _genres = genreSet.toList()..sort();
  }

  // ── Search & Sort ─────────────────────────────────────────────

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    _cachedSongs = null; // Clear cache
    notifyListeners();
  }

  List<SongModel> searchSongs(String query) {
    if (query.isEmpty) return _allSongs;
    final q = query.toLowerCase();
    return _allSongs
        .where((s) =>
            s.title.toLowerCase().contains(q) ||
            s.artist.toLowerCase().contains(q) ||
            s.album.toLowerCase().contains(q))
        .toList();
  }

  void setSortBy(SortBy sortBy) {
    if (_sortBy == sortBy) {
      _sortAscending = !_sortAscending;
    } else {
      _sortBy = sortBy;
      _sortAscending = true;
    }
    _cachedSongs = null; // Clear cache
    notifyListeners();
  }

  List<SongModel> _filteredAndSorted(List<SongModel> songs) {
    var result = songs;
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      result = result
          .where((s) =>
              s.title.toLowerCase().contains(q) ||
              s.artist.toLowerCase().contains(q) ||
              s.album.toLowerCase().contains(q))
          .toList();
    }
    result = List.from(result);
    switch (_sortBy) {
      case SortBy.title:
        result.sort((a, b) => a.title.compareTo(b.title));
        break;
      case SortBy.artist:
        result.sort((a, b) => a.artist.compareTo(b.artist));
        break;
      case SortBy.album:
        result.sort((a, b) => a.album.compareTo(b.album));
        break;
      case SortBy.duration:
        result.sort((a, b) => a.duration.compareTo(b.duration));
        break;
      case SortBy.dateAdded:
        break;
    }
    if (!_sortAscending) result = result.reversed.toList();
    return result;
  }

  // ── Helpers ───────────────────────────────────────────────────

  List<SongModel> getSongsByAlbum(String albumName) =>
      _allSongs.where((s) => s.album == albumName).toList();

  List<SongModel> getSongsByArtist(String artistName) =>
      _allSongs.where((s) => s.artist == artistName).toList();

  List<SongModel> getSongsByGenre(String genre) =>
      _allSongs.where((s) => s.genre == genre).toList();

  SongModel? getSongById(String id) {
    try {
      return _allSongs.firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
    }
  }
}
