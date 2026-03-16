import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../models/song_model.dart';
import '../models/playlist_model.dart';
import '../providers/playlist_provider.dart';

class M3uService {
  /// Export a playlist to an .m3u file. Returns the file path on success.
  static Future<String?> exportPlaylist(
    PlaylistModel playlist,
    PlaylistProvider playlistProvider,
    List<SongModel> allSongs,
  ) async {
    try {
      final dir = await getExternalStorageDirectory() ??
          await getApplicationDocumentsDirectory();
      final file =
          File('${dir.path}/${playlist.name.replaceAll(' ', '_')}.m3u');

      final songs = playlistProvider.getSongsForPlaylist(
        playlist,
        allSongs: allSongs,
      );
      final buffer = StringBuffer('#EXTM3U\n');
      for (final song in songs) {
        final durationSec = (song.duration / 1000).round();
        buffer.writeln('#EXTINF:$durationSec,${song.artist} - ${song.title}');
        buffer.writeln(song.filePath);
      }

      await file.writeAsString(buffer.toString());
      return file.path;
    } catch (e) {
      return null;
    }
  }

  /// Import songs from a .m3u file.
  static Future<List<SongModel>> importM3u() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['m3u', 'm3u8'],
      );
      if (result == null || result.files.isEmpty) return [];

      final file = File(result.files.first.path!);
      final lines = await file.readAsLines();

      final songs = <SongModel>[];
      String? pendingTitle;
      String? pendingArtist;

      for (final line in lines) {
        if (line.startsWith('#EXTINF:')) {
          final info = line.substring(line.indexOf(',') + 1);
          final parts = info.split(' - ');
          pendingArtist =
              parts.length > 1 ? parts[0].trim() : '<unknown>';
          pendingTitle =
              parts.length > 1 ? parts[1].trim() : info.trim();
        } else if (line.isNotEmpty && !line.startsWith('#')) {
          final f = File(line.trim());
          if (await f.exists()) {
            songs.add(SongModel(
              id: line.trim(),
              title: pendingTitle ?? line.split('/').last,
              artist: pendingArtist ?? '<unknown>',
              album: '<unknown>',
              filePath: line.trim(),
              duration: 0,
            ));
          }
          pendingTitle = null;
          pendingArtist = null;
        }
      }
      return songs;
    } catch (e) {
      return [];
    }
  }
}
