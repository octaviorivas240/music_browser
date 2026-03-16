import 'dart:async';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class YtdlpService {
  /// No longer needed, but kept for compatibility.
  static Future<File?> ensureBinary({
    void Function(double progress)? onProgress,
  }) async {
    return File('dummy'); 
  }

  /// Download a track by search query (e.g. "Artist - Title").
  static Future<String?> downloadBySearch({
    required String query,
    required String outputDir,
    void Function(double progress, String? status)? onProgress,
    String format = 'bestaudio/best',
    String ext = 'mp3',
  }) async {
    try {
      final yt = YoutubeExplode();
      
      // Clean query: remove common problematic characters
      String cleanQuery = query.replaceAll(RegExp(r'[^\w\s\-,]'), '').trim();
      
      print('DEBUG: Searching YouTube for: "$cleanQuery"');
      onProgress?.call(0.1, 'Buscando en YouTube...');

      List<String> queryVariations = [
        '$cleanQuery lyrics', // Prioritize lyrics versions explicitly
        cleanQuery,
        if (cleanQuery.contains('-')) cleanQuery.split('-').map((e) => e.trim()).join(' '),
        cleanQuery.replaceAll(RegExp(r'slowed|reverb|edit|version|mix', caseSensitive: false), '').trim(),
      ];

      Video? bestVideo;
      int highestScore = -1;

      for (var variant in queryVariations.toSet()) {
        if (variant.length < 3) continue;
        print('DEBUG: Trying search variant: "$variant"');
        final results = await yt.search.search(variant);
        
        for (final v in results.take(8)) {
          int score = 0;
          final title = v.title.toLowerCase();
          final artist = query.split('-').first.trim().toLowerCase();
          final duration = v.duration;

          // RULE: Softly ignore very long videos (livestreams/compilations)
          if (duration != null && duration.inHours > 1) continue;
          
          score += 10; // Base score for existing
          
          if (duration != null && duration.inSeconds > 25) {
             score += 10; // Bonus for reasonable length
          }

          if (title.contains(artist)) score += 20;
          if (title.contains('lyric') || title.contains('letra')) score += 50; // Massive priority for lyrics
          else if (title.contains('official') || title.contains('audio')) score += 15;
          if (title.contains('full album') || title.contains('compilation')) score -= 50; // Heavily penalize 

          if (score > highestScore) {
            highestScore = score;
            bestVideo = v;
          }
        }
        // If we found a very strong match, stop searching variations
        if (highestScore >= 40) break;
      }

      if (bestVideo == null) {
        print('DEBUG: No suitable video found (all rejected by duration or relevance)');
        yt.close();
        return null;
      }

      final videoId = bestVideo.id.value;
      print('DEBUG: Final Selection: ${bestVideo.title} (${bestVideo.duration}) - Score: $highestScore');
      
      final result = await _downloadVideo(
        yt: yt,
        videoId: videoId,
        outputDir: outputDir,
        onProgress: onProgress,
        fileName: '$query.$ext',
      );
      
      yt.close();
      return result;
    } catch (e) {
      print('DEBUG: downloadBySearch error: $e');
      return null;
    }
  }

  /// Download directly from a URL (YouTube).
  static Future<String?> downloadFromUrl({
    required String url,
    required String outputDir,
    void Function(double progress, String? status)? onProgress,
    String format = 'bestaudio/best',
    String ext = 'mp3',
  }) async {
    try {
      final yt = YoutubeExplode();
      final videoId = VideoId.parseVideoId(url);
      if (videoId == null) return null;

      final result = await _downloadVideo(
        yt: yt,
        videoId: videoId,
        outputDir: outputDir,
        onProgress: onProgress,
        fileName: 'download.$ext',
      );

      yt.close();
      return result;
    } catch (e) {
      print('DEBUG: downloadFromUrl error: $e');
      return null;
    }
  }

  static Future<String?> _downloadVideo({
    required YoutubeExplode yt,
    required String videoId,
    required String outputDir,
    required String fileName,
    void Function(double progress, String? status)? onProgress,
  }) async {
    try {
      onProgress?.call(0.2, 'Obteniendo streams...');
      final manifest = await yt.videos.streamsClient.getManifest(videoId);
      
      if (manifest.audioOnly.isEmpty) {
        print('DEBUG: No audio streams available for $videoId');
        return null;
      }
      
      final streamInfo = manifest.audioOnly.withHighestBitrate();
      
      final dir = Directory(outputDir);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }

      // Sanitize filename
      final safeName = fileName.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
      final file = File('${dir.path}/$safeName');
      
      try {
        if (await file.exists()) {
          final size = await file.length();
          if (size > 1024 * 1024) { // Only skip if > 1MB
            print('DEBUG: File already exists and seems valid: ${file.path}');
            return file.path;
          } else {
            print('DEBUG: Existing file is too small (${(size/1024).toStringAsFixed(1)} KB), overwriting...');
            await file.delete();
          }
        }
      } catch (e) {
        print('DEBUG: Error checking/deleting file: $e');
      }

      print('DEBUG: Making direct HTTP request to video stream URL (Length: ${streamInfo.size.totalBytes})...');
      
      final client = http.Client();
      final request = http.Request('GET', streamInfo.url);
      
      // Sometimes YouTube throttles or requires user-agent
      request.headers['User-Agent'] = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)';
      final response = await client.send(request).timeout(const Duration(seconds: 15));
      
      if (response.statusCode != 200 && response.statusCode != 206) {
        print('DEBUG: HTTP Stream blocked by YouTube (Status ${response.statusCode})');
        return null;
      }
      
      final stream = response.stream;
      final fileStream = file.openWrite();
      
      onProgress?.call(0.3, 'Descargando...');
      print('DEBUG: Started stream for $videoId (Total size: ${streamInfo.size.totalBytes} bytes)');
      
      int downloaded = 0;
      final total = streamInfo.size.totalBytes;
      int lastReportedPercent = -1;
      int chunks = 0;

      try {
        await for (final data in stream.timeout(const Duration(seconds: 15), onTimeout: (sink) {
          print('DEBUG: YouTube Stream connection timed out!');
          sink.addError(TimeoutException('Conection to YouTube stalled.'));
        })) {
          chunks++;
          if (chunks == 1) {
            print('DEBUG: First data chunk received: ${data.length} bytes');
          }
          fileStream.add(data);
          downloaded += data.length;
          
          if (total > 0) {
            // Re-map progress from 0.3 to 1.0 based on percentage
            final double percentDouble = downloaded / total;
            final int currentPercent = (percentDouble * 100).floor();
            
            if (currentPercent > lastReportedPercent || currentPercent == 100) {
              lastReportedPercent = currentPercent;
              // visual progress goes from 0.3 to 1.0
              final visualProgress = 0.3 + (0.7 * percentDouble);
              onProgress?.call(visualProgress, 'Bajando: ${(downloaded / 1024 / 1024).toStringAsFixed(1)} MB');
            }
          } else {
            // Unbounded fallback
            if (chunks % 50 == 0) {
              onProgress?.call(0.5, 'Bajando: ${(downloaded / 1024 / 1024).toStringAsFixed(1)} MB');
            }
          }
        }
      } catch (streamError) {
        print('DEBUG: Stream reading interrupted: $streamError');
        await fileStream.close();
        client.close(); // Added client.close()
        if (await file.exists()) await file.delete();
        return null;
      }

      await fileStream.close();
      client.close(); // Added client.close()
      print('DEBUG: Download complete: ${file.path}'); // Changed message
      return file.path;
    } catch (e) {
      print('DEBUG: Error during internal download logic: $e'); // Changed message
      return null;
    } finally {
      yt.close(); // Added finally block
    }
  }

  /// No longer needed.
  static Future<bool> isBinaryReady() async {
    return true;
  }
}
