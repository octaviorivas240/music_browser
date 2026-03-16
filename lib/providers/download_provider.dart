import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';

import '../models/download_task_model.dart';
import '../services/deezer_service.dart';
import '../services/spotify_service.dart';
import '../services/ytdlp_service.dart';

class DownloadProvider extends ChangeNotifier {
  final _uuid = const Uuid();
  final List<DownloadTaskModel> _tasks = [];
  final List<DownloadTaskModel> _queue = [];
  bool _isProcessingQueue = false;
  
  // Stream to notify other providers about finished downloads
  final _downloadFinishedController = StreamController<String>.broadcast();
  Stream<String> get onDownloadFinished => _downloadFinishedController.stream;

  @override
  void dispose() {
    _downloadFinishedController.close();
    super.dispose();
  }
  bool _isBinaryReady = false;
  bool _isInstallingBinary = false;
  double _binaryInstallProgress = 0;

  List<DownloadTaskModel> get tasks => List.unmodifiable(_tasks);
  bool get isBinaryReady => _isBinaryReady;
  bool get isInstallingBinary => _isInstallingBinary;
  double get binaryInstallProgress => _binaryInstallProgress;

  List<DownloadTaskModel> get active =>
      _tasks.where((t) => t.isActive).toList();
  List<DownloadTaskModel> get completed =>
      _tasks.where((t) => t.status == DownloadStatus.completed).toList();
  List<DownloadTaskModel> get failed =>
      _tasks.where((t) => t.status == DownloadStatus.error).toList();

  DownloadProvider() {
    _checkBinary();
  }

  Future<void> _checkBinary() async {
  }

  bool get isDownloading => _tasks.any((t) => t.status == DownloadStatus.downloading || t.status == DownloadStatus.fetchingMeta);

  Future<void> installBinary() async {
    // No longer needed
  }

  /// Returns Spotify credentials from Hive settings box.
  (String, String) _getSpotifyCreds() {
    final box = Hive.box('settings');
    return (
      box.get('spotify_client_id', defaultValue: '') as String,
      box.get('spotify_client_secret', defaultValue: '') as String,
    );
  }

  /// Returns the output directory for downloaded music.
  Future<Directory> _getDownloadDir() async {
    if (Platform.isAndroid) {
      // Try Music directory first but fall back to documents
      final dir = Directory('/storage/emulated/0/Music/Audvex');
      try {
        if (!await dir.exists()) await dir.create(recursive: true);
        return dir;
      } catch (_) {
        debugPrint('Cannot write to /Music/Audvex, falling back to app dir.');
      }
    }
    final dir = await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
    final dlDir = Directory('${dir.path}/Downloads');
    if (!await dlDir.exists()) await dlDir.create(recursive: true);
    return dlDir;
  }

  /// Add a download from any URL (Spotify, YouTube, SoundCloud, etc.)
  Future<void> addDownload(String url) async {
    print('DEBUG: addDownload called with URL: $url');
    
    final task = DownloadTaskModel(
      id: _uuid.v4(),
      inputUrl: url,
      title: 'Validando...',
      status: DownloadStatus.fetchingMeta,
    );
    _tasks.insert(0, task);
    notifyListeners();

    // Basic URL validation
    final supported = ['spotify.com', 'youtube.com', 'youtu.be', 'soundcloud.com', 'bandcamp.com'];
    final isSupported = supported.any((s) => url.contains(s)) || url.contains('spotify:track');

    if (!isSupported) {
      print('DEBUG: Unsupported URL: $url');
      task.status = DownloadStatus.error;
      task.errorMessage = 'Enlace no compatible. Usa Spotify, YT o SoundCloud.';
      notifyListeners();
      return;
    }

    try {
      if (Platform.isAndroid) {
        print('DEBUG: Checking permissions...');
        final status = await Permission.audio.request();
        if (!status.isGranted) {
          final storage = await Permission.storage.request();
          if (!storage.isGranted && !status.isGranted) {
            print('DEBUG: Permissions denied');
            task.status = DownloadStatus.error;
            task.errorMessage = 'Permisos de almacenamiento denegados.';
            notifyListeners();
            return;
          }
        }
      }

      final isSpotifyUrl = url.contains('spotify.com');
      final (clientId, clientSecret) = _getSpotifyCreds();

      if (isSpotifyUrl) {
        print('DEBUG: Processing Spotify URL');
        if (clientId.isEmpty || clientSecret.isEmpty) {
          task.status = DownloadStatus.error;
          task.errorMessage = 'Falta Client ID/Secret de Spotify en Ajustes.';
          notifyListeners();
          return;
        }

        task.title = 'Obteniendo info de Spotify...';
        notifyListeners();

        final spotifyTracks = await SpotifyService.resolve(url, clientId, clientSecret);
        if (spotifyTracks.isEmpty) {
          task.status = DownloadStatus.error;
          task.errorMessage = 'No se encontraron pistas o error de credenciales.';
          notifyListeners();
          return;
        }

        // Remove the placeholder task and add real ones for each track
        _tasks.remove(task);
        notifyListeners();

        for (final track in spotifyTracks) {
          String? artPath;
          try {
            if (track.artworkBytes != null && track.artworkBytes!.isNotEmpty) {
              final dir = await getTemporaryDirectory();
              final artFile = File('${dir.path}/art_${track.id}.jpg');
              if (!artFile.existsSync()) {
                await artFile.writeAsBytes(track.artworkBytes!);
              }
              artPath = artFile.path;
            }
          } catch (e) {
            print('DEBUG: Error saving artwork: $e');
          }

          final trackTask = DownloadTaskModel(
            id: _uuid.v4(),
            inputUrl: url,
            title: track.title,
            artist: track.artist,
            album: track.album,
            coverUrl: track.coverUrl,
            localCoverPath: artPath,
          );
          trackTask.status = DownloadStatus.pending;
          _tasks.insert(0, trackTask);
          
          _queue.add(trackTask);
          notifyListeners();
        }
        
        _processQueue();
      } else {
        print('DEBUG: Processing direct URL');
        final task = DownloadTaskModel(
          id: _uuid.v4(),
          inputUrl: url,
          title: 'Analizando enlace...',
        );
        task.status = DownloadStatus.pending;
        _tasks.insert(0, task);
        
        _queue.add(task);
        notifyListeners();
        
        _processQueue();
      }
    } catch (e) {
      print('DEBUG: FATAL error in addDownload: $e');
      // No single task to update here if it failed before creating one
    }
  }

  Future<void> _processQueue() async {
    if (_isProcessingQueue) return;
    _isProcessingQueue = true;

    while (_queue.isNotEmpty) {
      final task = _queue.removeAt(0);

      try {
        if (task.inputUrl.contains('spotify.com')) {
          // Re-fetch track info if it was queued (optional) but we already have basic details.
          // Wait, _downloadSpotifyTrack expects a SpotifyTrackInfo. Oh wait, we didn't store info in the task.
          // Let's create a proxy SpotifyTrackInfo based on task properties.
          final proxyInfo = SpotifyTrackInfo(
            id: '',
            title: task.title,
            artist: task.artist,
            album: task.album,
            coverUrl: task.coverUrl,
          );
          await _downloadSpotifyTrack(task, proxyInfo);
        } else {
          await _downloadDirectUrl(task, task.inputUrl);
        }
      } catch (e) {
        print('DEBUG: Queue processing error for task ${task.title}: $e');
        task.status = DownloadStatus.error;
        task.errorMessage = 'Error en la cola: $e';
        notifyListeners();
      }

      // Small delay between downloads to cool down network
      await Future.delayed(const Duration(seconds: 2));
    }

    _isProcessingQueue = false;
  }

  Future<void> _downloadSpotifyTrack(
      DownloadTaskModel task, SpotifyTrackInfo info) async {
    task.status = DownloadStatus.downloading;
    notifyListeners();

    final outputDir = await _getDownloadDir();
    final query = '${task.artist} - ${task.title}';
    String? result;
    
    // 1. Try Deezer HQ Download if ARL is provided
    final arl = Hive.box('settings').get('deezer_arl', defaultValue: '') as String;
    if (arl.isNotEmpty) {
      print('DEBUG: Deezer ARL found, attempting HQ download...');
      final deezerTrack = await DeezerService.searchTrack(query);
      if (deezerTrack != null) {
        final trackId = deezerTrack['id'].toString();
        final deezerInfo = await DeezerService.getTrackInfo(trackId, arl);
        if (deezerInfo != null && deezerInfo['MD5_ORIGIN'] != null) {
          print('DEBUG: Track found on Deezer Private API, starting decryption...');
          result = await DeezerService.downloadAndDecrypt(
            trackInfo: deezerInfo,
            outputDir: outputDir.path,
            onProgress: (p) {
              task.progress = p;
              notifyListeners();
            },
          );
        }
      }
    }

    // 2. Fallback to YouTube if Deezer failed or no ARL
    if (result == null) {
      print('DEBUG: Falling back to YouTube conversion...');
      result = await YtdlpService.downloadBySearch(
        query: query,
        outputDir: outputDir.path,
        onProgress: (p, status) {
          task.progress = p;
          notifyListeners();
        },
      );
    }

    if (result != null) {
      task.filePath = result;
      task.status = DownloadStatus.completed;
      task.progress = 1.0;
      
      // Notify other providers
      _downloadFinishedController.add(result);
      
      // Force Android MediaStore scan so it appears in the library
      try {
        if (Platform.isAndroid) {
          await OnAudioQuery().scanMedia(result);
          print('DEBUG: MediaStore scanned for $result');
        }
      } catch (e) {
        print('DEBUG: Error scanning media: $e');
      }
    } else {
      print('DEBUG: Download failed for query: $query');
      task.status = DownloadStatus.error;
      task.errorMessage = 'No se encontró la canción o hubo un error de red.';
    }
    notifyListeners();
  }

  Future<void> _downloadDirectUrl(DownloadTaskModel task, String url) async {
    final outputDir = await _getDownloadDir();

    final filePath = await YtdlpService.downloadFromUrl(
      url: url,
      outputDir: outputDir.path,
      onProgress: (p, status) {
        task.progress = p;
        if (p == 0 && (status?.contains('[youtube]') ?? false)) {
          task.title = status!.split('[youtube]').last.trim();
        }
        notifyListeners();
      },
    );

    if (filePath != null) {
      task.filePath = filePath;
      task.title = _fileNameWithoutExt(filePath);
      task.status = DownloadStatus.completed;
      task.progress = 1.0;
      
      // Notify other providers
      _downloadFinishedController.add(filePath);
      
      // Force Android MediaStore scan so it appears in the library
      try {
        if (Platform.isAndroid) {
          await OnAudioQuery().scanMedia(filePath);
          print('DEBUG: MediaStore scanned for $filePath');
        }
      } catch (e) {
        print('DEBUG: Error scanning media: $e');
      }
    } else {
      task.status = DownloadStatus.error;
      task.errorMessage = 'Descarga fallida';
    }
    notifyListeners();
  }

  String _fileNameWithoutExt(String path) {
    final name = path.split('/').last;
    final dot = name.lastIndexOf('.');
    return dot >= 0 ? name.substring(0, dot) : name;
  }

  void removeTask(String id) {
    _tasks.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  void clearCompleted() {
    _tasks.removeWhere((t) => t.status == DownloadStatus.completed);
    notifyListeners();
  }
}
