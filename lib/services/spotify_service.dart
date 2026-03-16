import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class SpotifyTrackInfo {
  final String id;
  final String title;
  final String artist;
  final String album;
  final String? coverUrl;
  final int? year;
  final List<int>? artworkBytes;
  final List<SpotifyTrackInfo> tracks; // for albums/playlists

  SpotifyTrackInfo({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    this.coverUrl,
    this.year,
    this.artworkBytes,
    this.tracks = const [],
  });
}

class SpotifyService {
  static String? _accessToken;
  static DateTime? _tokenExpiry;

  static const _authUrl = 'https://accounts.spotify.com/api/token';
  static const _apiBase = 'https://api.spotify.com/v1';

  /// Fetch a new client-credentials access token.
  static Future<bool> authenticate(String clientId, String clientSecret) async {
    try {
      final credentials = base64Encode(utf8.encode('$clientId:$clientSecret'));
      final resp = await http.post(
        Uri.parse(_authUrl),
        headers: {
          'Authorization': 'Basic $credentials',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: 'grant_type=client_credentials',
      );
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        _accessToken = data['access_token'];
        _tokenExpiry = DateTime.now()
            .add(Duration(seconds: (data['expires_in'] as int) - 30));
        return true;
      }
      debugPrint('Spotify AUTH failed: ${resp.statusCode} ${resp.body}');
      return false;
    } catch (e) {
      debugPrint('Spotify AUTH error: $e');
      return false;
    }
  }

  static Future<bool> _ensureToken(
      String clientId, String clientSecret) async {
    if (_accessToken != null &&
        _tokenExpiry != null &&
        DateTime.now().isBefore(_tokenExpiry!)) {
      return true;
    }
    return authenticate(clientId, clientSecret);
  }

  /// Resolve a Spotify URL to its ID and type (track/album/playlist).
  static ({String id, String type})? _parseUrl(String url) {
    if (url.startsWith('spotify:')) {
      final parts = url.split(':');
      if (parts.length >= 3) {
        return (id: parts.last, type: parts[1]);
      }
    }
    
    final uri = Uri.tryParse(url);
    if (uri == null) return null;
    final parts = uri.pathSegments;
    
    if (parts.contains('track')) {
      return (id: parts.last.split('?').first, type: 'track');
    }
    if (parts.contains('album')) {
      return (id: parts.last.split('?').first, type: 'album');
    }
    if (parts.contains('playlist')) {
      return (id: parts.last.split('?').first, type: 'playlist');
    }
    
    return null;
  }

  /// Returns a list of SpotifyTrackInfo for any Spotify URL.
  static Future<List<SpotifyTrackInfo>> resolve(
      String url, String clientId, String clientSecret) async {
    if (clientId.isEmpty || clientSecret.isEmpty) {
      debugPrint('Spotify resolve: Missing credentials');
      return [];
    }

    final authorized = await _ensureToken(clientId, clientSecret);
    if (!authorized) {
      debugPrint('Spotify resolve: Authorization failed');
      return [];
    }

    final parsed = _parseUrl(url);
    if (parsed == null) {
      debugPrint('Spotify resolve: Failed to parse URL: $url');
      return [];
    }

    final headers = {'Authorization': 'Bearer $_accessToken'};

    try {
      if (parsed.type == 'track') {
        final resp = await http.get(
            Uri.parse('$_apiBase/tracks/${parsed.id}'),
            headers: headers);
        if (resp.statusCode != 200) {
          debugPrint('Spotify track API failed: ${resp.statusCode} ${resp.body}');
          return [];
        }
        final d = jsonDecode(resp.body);
        return [_trackFromJson(d)];
      }

      if (parsed.type == 'album') {
        final resp = await http.get(
            Uri.parse('$_apiBase/albums/${parsed.id}'),
            headers: headers);
        if (resp.statusCode != 200) {
          debugPrint('Spotify album API failed: ${resp.statusCode} ${resp.body}');
          return [];
        }
        final d = jsonDecode(resp.body);
        final albumName = d['name'] as String;
        final coverUrl =
            (d['images'] as List?)?.firstOrNull?['url'] as String?;
        final year = int.tryParse(
            ((d['release_date'] as String?) ?? '').split('-').first);
        return (d['tracks']['items'] as List).map((t) {
          final artistName = (t['artists'] as List)
              .map((a) => a['name'])
              .join(', ');
          return SpotifyTrackInfo(
            id: t['id'] ?? '',
            title: t['name'],
            artist: artistName,
            album: albumName,
            coverUrl: coverUrl,
            year: year,
          );
        }).toList();
      }

      if (parsed.type == 'playlist') {
        final tracks = <SpotifyTrackInfo>[];
        String? nextUrl = '$_apiBase/playlists/${parsed.id}/tracks?limit=100';
        while (nextUrl != null) {
          final resp = await http.get(Uri.parse(nextUrl), headers: headers);
          if (resp.statusCode != 200) {
             debugPrint('Spotify playlist API failed: ${resp.statusCode} ${resp.body}');
             break;
          }
          final d = jsonDecode(resp.body);
          for (final item in (d['items'] as List)) {
            final t = item['track'];
            if (t == null || t['id'] == null) continue;
            tracks.add(_trackFromJson(t));
          }
          nextUrl = d['next'] as String?;
        }
        return tracks;
      }
    } catch (e, stack) {
      print('DEBUG: Spotify resolve FATAL error: $e');
      print(stack.toString());
    }
    return [];
  }

  static SpotifyTrackInfo _trackFromJson(Map<String, dynamic> d) {
    final artistName =
        (d['artists'] as List).map((a) => a['name']).join(', ');
    final albumName = d['album']?['name'] ?? '';
    final coverUrl =
        (d['album']?['images'] as List?)?.firstOrNull?['url'] as String?;
    final year = int.tryParse(
        ((d['album']?['release_date'] as String?) ?? '').split('-').first);
    return SpotifyTrackInfo(
      id: d['id'] ?? '',
      title: d['name'],
      artist: artistName,
      album: albumName,
      coverUrl: coverUrl,
      year: year,
    );
  }
}
