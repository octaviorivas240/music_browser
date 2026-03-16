import 'dart:convert';
import 'package:http/http.dart' as http;

class MetadataService {
  static const _itunesApi = 'https://itunes.apple.com/search';
  static const _lrclibApi = 'https://lrclib.net/api/search';

  /// Fetch missing metadata (cover art, year, corrected names) from iTunes
  Future<Map<String, dynamic>?> fetchTrackInfo(String title, String artist) async {
    try {
      final query = Uri.encodeComponent('$title $artist');
      final uri = Uri.parse('$_itunesApi?term=$query&media=music&entity=song&limit=1');
      
      final response = await http.get(uri);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['resultCount'] > 0) {
          final result = data['results'][0];
          
          // iTunes provides up to 100x100 art. We can hack it to get 600x600.
          final artUrl = (result['artworkUrl100'] as String?)
              ?.replaceAll('100x100bb', '600x600bb');

          return {
            'title': result['trackName'],
            'artist': result['artistName'],
            'album': result['collectionName'],
            'coverArtUrl': artUrl,
            'year': result['releaseDate'] != null 
                ? DateTime.parse(result['releaseDate']).year 
                : null,
            'genre': result['primaryGenreName'],
          };
        }
      }
    } catch (e) {
      // Ignore errors to not interrupt the flow
    }
    return null;
  }

  /// Fetch lyrics from LRCLIB
  Future<Map<String, String>?> fetchLyrics(String title, String artist, String album, int durationMs) async {
    try {
      final uri = Uri.parse(_lrclibApi).replace(queryParameters: {
        'track_name': title,
        'artist_name': artist,
        'album_name': album,
        'duration': (durationMs / 1000).round().toString(),
      });

      final response = await http.get(uri);
      
      if (response.statusCode == 200) {
        final List<dynamic> results = jsonDecode(response.body);
        if (results.isNotEmpty) {
          final bestMatch = results.first;
          
          return {
            'synced': bestMatch['syncedLyrics'] as String? ?? '',
            'plain': bestMatch['plainLyrics'] as String? ?? '',
          };
        }
      }
    } catch (e) {
      // Ignore
    }
    return null;
  }
}
