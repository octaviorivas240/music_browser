import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:pointycastle/export.dart';
import 'package:flutter/foundation.dart'; // Added for debugPrint

class DeezerService {
  static const String _apiUrl = 'https://api.deezer.com';
  static const String _privateApiUrl = 'https://www.deezer.com/ajax/gw-light.php';
  // Clave secreta estática (Reverse engineered from Deemix/Deezer Web)
  static const String _blowfishSecret = 'g4el58wc0zvf9na1';

  /// 1. Busca una canción en la API pública por "Artista - Título"
  static Future<Map<String, dynamic>?> searchTrack(String query) async {
    final uri = Uri.parse('$_apiUrl/search?q=${Uri.encodeComponent(query)}&limit=1');
    try {
      final response = await http.get(uri);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['data'] != null && (data['data'] as List).isNotEmpty) {
          return data['data'][0];
        }
      }
    } catch (e) {
      debugPrint('Deezer search error: $e');
    }
    return null;
  }

  /// 2. Obtiene el objeto completo de la pista (con SNG_ID y MD5_ORIGIN) desde la API privada
  static Future<Map<String, dynamic>?> getTrackInfo(String trackId, String arl) async {
    final client = http.Client();
    try {
      // First get a session ID (sid)
      const sessionUrl = '$_privateApiUrl?method=deezer.getUserData&input=3&api_version=1.0&api_token=';
      final sessionResp = await client.post(
        Uri.parse(sessionUrl),
        headers: {'Cookie': 'arl=$arl'},
      );
      
      String apiToken = '';
      String? sid;
      String? licenseToken;
      if (sessionResp.statusCode == 200) {
        final data = jsonDecode(sessionResp.body);
        final results = data['results'];
        apiToken = results['checkForm'] ?? '';
        licenseToken = results['USER']?['OPTIONS']?['license_token'] ?? results['license_token'];
        
        debugPrint('DEBUG: Deezer API Token Generated: $apiToken (ARL valid: ${results['USER']?['USER_ID'] != 0})');
        debugPrint('DEBUG: Deezer License Token found: ${licenseToken != null}');

        // Extract sid from set-cookie header for CSRF validation in subsequent requests
        final rawCookie = sessionResp.headers['set-cookie'] ?? '';
        final match = RegExp(r'sid=([^;,\s]+)').firstMatch(rawCookie);
        if (match != null) {
          sid = match.group(1);
          debugPrint('DEBUG: Deezer SID extracted: $sid');
        } else {
          debugPrint('DEBUG: WARNING - No sid found in set-cookie: $rawCookie');
        }
      } else {
        debugPrint('DEBUG: Failed to get API token, status: ${sessionResp.statusCode}');
      }

      if (apiToken.isEmpty) {
        debugPrint('DEBUG: API Token is empty, aborting Deezer HQ.');
        return null;
      }

      // Now get track details - must send sid + arl to satisfy CSRF check
      final cookieStr = 'arl=$arl${sid != null ? '; sid=$sid' : ''}';
      final trackUrl = '$_privateApiUrl?method=song.getData&input=3&api_version=1.0&api_token=$apiToken';
      final payload = jsonEncode({"sng_id": trackId});
      final trackResp = await client.post(
        Uri.parse(trackUrl),
        headers: {'Cookie': cookieStr, 'Content-Type': 'application/json'},
        body: payload,
      );

      if (trackResp.statusCode == 200) {
        final trackData = jsonDecode(trackResp.body);
        final results = trackData['results'];
        if (results == null || results is! Map) {
           debugPrint('DEBUG: Deezer results is invalid or empty. Raw: ${trackResp.body}');
           return null;
        }

        debugPrint('DEBUG: Deezer results keys: ${results.keys.toList()}');
        if (results.containsKey('MEDIA')) {
           debugPrint('DEBUG: Deezer MEDIA field: ${results['MEDIA']}');
        }
        if (results.containsKey('FALLBACK')) {
           debugPrint('DEBUG: Deezer FALLBACK field: ${results['FALLBACK']}');
        }
        
        final trackDataMap = Map<String, dynamic>.from(results);
        if (licenseToken != null) trackDataMap['license_token'] = licenseToken;
        
        debugPrint('DEBUG: Deezer Track Info MD5: ${results['MD5_ORIGIN']}');
        return trackDataMap;
      } else {
        debugPrint('DEBUG: Failed to get track info, status: ${trackResp.statusCode}');
      }
    } catch (e, st) {
      debugPrint('DEBUG: Deezer track info error: $e\n$st');
    } finally {
      client.close();
    }
    return null;
  }

  /// 2.1 Genera la clave de descifrado AES a partir del ID de la pista
  static Uint8List _getBlowfishKey(String trackId) {
    // La clave se genera de la misma forma que en Deemix/Deezer-web
    final idMd5 = md5.convert(utf8.encode(trackId)).toString();
    final md5Bytes = utf8.encode(idMd5);
    final secretBytes = utf8.encode(_blowfishSecret);
    
    final bfKey = Uint8List(16);
    for (int i = 0; i < 16; i++) {
      bfKey[i] = md5Bytes[i] ^ md5Bytes[i + 16] ^ secretBytes[i];
    }
    return bfKey;
  }

  static Uint8List encString(String text) {
      return Uint8List.fromList(utf8.encode(text));
  }

  /// Desencripta y descarga un track a disco
  static Future<String?> downloadAndDecrypt({
    required Map<String, dynamic> trackInfo,
    required String outputDir,
    required void Function(double) onProgress,
  }) async {
    try {
      final String trackId = trackInfo['SNG_ID'].toString();
      final String trackToken = trackInfo['TRACK_TOKEN'];
      final String? lToken = trackInfo['license_token'];
      
      final client = http.Client();
      
      // Request download URL from media server using TRACK_TOKEN
      const mediaUrl = 'https://media.deezer.com/v1/get_url';
      final payload = jsonEncode({
        "track_tokens": [trackToken],
        "media": [
          {
            "type": "FULL",
            "formats": [
              { "cipher": "BF_CBC_STRIPE", "format": "FLAC" },
              { "cipher": "BF_CBC_STRIPE", "format": "MP3_320" }
            ]
          }
        ],
        "license_token": lToken ?? ""
      });

      debugPrint('DEBUG: Requesting direct media URL (Priority: FLAC, MP3_320) for track $trackId...');
      final responseMedia = await client.post(
        Uri.parse(mediaUrl),
        body: payload,
      );
      debugPrint('DEBUG: Deezer Media Server response (${responseMedia.statusCode}): ${responseMedia.body}');

      String? downloadUrl;
      String actualFormat = "MP3_128"; // Fallback default
      
      if (responseMedia.statusCode == 200) {
        final data = jsonDecode(responseMedia.body);
        if (data['data'] != null && data['data'] is List && (data['data'] as List).isNotEmpty) {
           final mediaData = data['data'][0];
           final mediaList = mediaData['media'];
           if (mediaList != null && mediaList is List && mediaList.isNotEmpty) {
              final selectedMedia = mediaList[0];
              actualFormat = selectedMedia['format'] ?? "MP3_320";
              final sources = selectedMedia['sources'];
              if (sources != null && sources is List && sources.isNotEmpty) {
                downloadUrl = sources[0]['url'];
                debugPrint('DEBUG: Deezer Direct Media URL Obtained ($actualFormat): $downloadUrl');
              }
           }
        }
      }

      if (downloadUrl == null) {
        debugPrint('DEBUG: Hi-Fi/HQ failed, trying 128kbps fallback...');
        actualFormat = "MP3_128";
        final payloadFallback = jsonEncode({
          "track_tokens": [trackToken],
          "media": [
            {
              "type": "FULL",
              "formats": [
                { "cipher": "BF_CBC_STRIPE", "format": "MP3_128" }
              ]
            }
          ],
          "license_token": lToken ?? ""
        });
        final respFallback = await client.post(Uri.parse(mediaUrl), body: payloadFallback);
        debugPrint('DEBUG: Deezer Media Server fallback response (${respFallback.statusCode}): ${respFallback.body}');
        if (respFallback.statusCode == 200) {
           final data = jsonDecode(respFallback.body);
           if (data['data'] != null && data['data'] is List && (data['data'] as List).isNotEmpty) {
              final mediaData = data['data'][0];
              final mediaList = mediaData['media'];
              if (mediaList != null && mediaList is List && mediaList.isNotEmpty) {
                final sources = mediaList[0]['sources'];
                if (sources != null && sources is List && sources.isNotEmpty) {
                  downloadUrl = sources[0]['url'];
                  debugPrint('DEBUG: Deezer Direct Media URL Obtained (128): $downloadUrl');
                }
              }
           }
        }
      }

      if (downloadUrl == null) {
        debugPrint('DEBUG: Could not obtain any download URL for Deezer track.');
        return null;
      }

      final blowfishKey = _getBlowfishKey(trackId);
      final request = http.Request('GET', Uri.parse(downloadUrl));
      final response = await client.send(request);

      if (response.statusCode != 200 && response.statusCode != 206) {
        debugPrint('DEBUG: CDN error (Status ${response.statusCode})');
        return null;
      }
      
      final String extension = actualFormat.toLowerCase().contains('flac') ? 'flac' : 'mp3';
      return await _processStream(response, blowfishKey, trackInfo, outputDir, onProgress, extension);

    } catch (e) {
      debugPrint('Deezer Download Error: $e');
      return null;
    }
  }

  static Future<String> _processStream(
    http.StreamedResponse response, 
    Uint8List key, 
    Map<String, dynamic> trackInfo, 
    String outputDir,
    void Function(double) onProgress,
    String extension,
  ) async {
    final title = trackInfo['SNG_TITLE'].toString().replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
    final artist = trackInfo['ART_NAME'].toString().replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
    final file = File('$outputDir/$artist - $title.$extension');

    final fileStream = file.openWrite();
    int downloaded = 0;
    int chunkIndex = 0;
    final totalBytes = response.contentLength ?? 1;

    // Deezer encryption is applied only to chunks of 2048 bytes, and only 1 chunk every 3 chunks
    List<int> buffer = [];
    bool? shouldDecrypt;
    final iv = Uint8List.fromList([0, 1, 2, 3, 4, 5, 6, 7]);

    await for (final data in response.stream) {
      buffer.addAll(data);
      while (buffer.length >= 2048) {
        final chunk = Uint8List.fromList(buffer.sublist(0, 2048));
        buffer.removeRange(0, 2048);

        // Auto-detect if decryption is needed based on the first chunk
        if (shouldDecrypt == null) {
          final first16 = chunk.sublist(0, 16);
          debugPrint('DEBUG: First 16 bytes of stream: ${first16.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}');
          
          // ID3 tag starts with 0x49 0x44 0x33 ('ID3')
          if (first16[0] == 0x49 && first16[1] == 0x44 && first16[2] == 0x33) {
            debugPrint('DEBUG: ID3 tag detected, file is likely already decrypted. Skipping Blowfish.');
            shouldDecrypt = false;
          } else {
            debugPrint('DEBUG: No ID3 tag found, proceeding with Blowfish CBC decryption.');
            shouldDecrypt = true;
          }
        }

        if (shouldDecrypt && chunkIndex % 3 == 0) {
          // Desencriptar este chunk usando Blowfish CBC con IV fijo
          // Cada bloque encriptado reinicia la cadena CBC
          final cipher = CBCBlockCipher(BlowfishEngine())
            ..init(false, ParametersWithIV(KeyParameter(key), iv));
          
          final outChunk = Uint8List(2048);
          for (int i = 0; i < 2048; i += 8) {
             cipher.processBlock(chunk, i, outChunk, i);
          }
          fileStream.add(outChunk);
        } else {
          // Chunks sin encriptar o descifrado omitido
          fileStream.add(chunk);
        }
        chunkIndex++;
        downloaded += 2048;
        if (chunkIndex % 100 == 0) {
            onProgress(downloaded / totalBytes);
        }
      }
    }
    
    // Remanente
    if (buffer.isNotEmpty) {
       fileStream.add(buffer);
    }
    
    await fileStream.close();
    onProgress(1.0);
    return file.path;
  }
}
