import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SettingsProvider extends ChangeNotifier {
  late Box _box;
  final _secureStorage = const FlutterSecureStorage();

  ThemeMode _themeMode = ThemeMode.dark;
  bool _showAlbumArtOnLockScreen = true;
  bool _crossfadeEnabled = false;
  double _crossfadeDuration = 3.0;
  bool _gaplessPlayback = true;
  bool _normalizeVolume = false;
  bool _showLyrics = true;
  String _defaultSort = 'title';
  bool _downloadHighQuality = true;
  bool _showPlaybackNotification = true;
  bool _skipWhatsApp = false;
  String _language = 'en';
  String _spotifyClientId = '';
  String _spotifyClientSecret = '';
  String _deezerArl = '';
  bool _hasSeenOnboarding = false;

  ThemeMode get themeMode => _themeMode;
  bool get showAlbumArtOnLockScreen => _showAlbumArtOnLockScreen;
  bool get crossfadeEnabled => _crossfadeEnabled;
  bool get skipWhatsApp => _skipWhatsApp;
  String get language => _language;
  double get crossfadeDuration => _crossfadeDuration;
  bool get gaplessPlayback => _gaplessPlayback;
  bool get normalizeVolume => _normalizeVolume;
  bool get showLyrics => _showLyrics;
  String get defaultSort => _defaultSort;
  bool get downloadHighQuality => _downloadHighQuality;
  bool get showPlaybackNotification => _showPlaybackNotification;
  String get spotifyClientId => _spotifyClientId;
  String get spotifyClientSecret => _spotifyClientSecret;
  String get deezerArl => _deezerArl;
  bool get hasSeenOnboarding => _hasSeenOnboarding;

  SettingsProvider() {
    _init();
  }

  void _init() async {
    _box = Hive.box('settings');
    
    // Load non-sensitive settings
    _themeMode = ThemeMode.values[_box.get('themeMode', defaultValue: 1)];
    _showAlbumArtOnLockScreen =
        _box.get('showAlbumArtOnLockScreen', defaultValue: true);
    _crossfadeEnabled = _box.get('crossfadeEnabled', defaultValue: false);
    _crossfadeDuration = _box.get('crossfadeDuration', defaultValue: 3.0);
    _gaplessPlayback = _box.get('gaplessPlayback', defaultValue: true);
    _normalizeVolume = _box.get('normalizeVolume', defaultValue: false);
    _showLyrics = _box.get('showLyrics', defaultValue: true);
    _defaultSort = _box.get('defaultSort', defaultValue: 'title');
    _downloadHighQuality = _box.get('downloadHighQuality', defaultValue: true);
    _showPlaybackNotification =
        _box.get('showPlaybackNotification', defaultValue: true);
    _skipWhatsApp = _box.get('skipWhatsApp', defaultValue: false);
    _language = _box.get('language', defaultValue: 'en');
    _deezerArl = await _secureStorage.read(key: 'deezer_arl') ?? '';
    _spotifyClientId = await _secureStorage.read(key: 'spotify_client_id') ?? '';
    _spotifyClientSecret = await _secureStorage.read(key: 'spotify_client_secret') ?? '';

    // Migration from Hive to Secure Storage if needed
    await _migrateSensitiveData();

    _hasSeenOnboarding = _box.get('hasSeenOnboarding', defaultValue: false);
    notifyListeners();
  }

  Future<void> _migrateSensitiveData() async {
    bool migrated = false;

    final oldArl = _box.get('deezer_arl');
    if (oldArl != null && oldArl.toString().isNotEmpty) {
      await _secureStorage.write(key: 'deezer_arl', value: oldArl.toString());
      await _box.delete('deezer_arl');
      _deezerArl = oldArl.toString();
      migrated = true;
    }

    final oldSpotifyId = _box.get('spotify_client_id');
    if (oldSpotifyId != null && oldSpotifyId.toString().isNotEmpty) {
      await _secureStorage.write(key: 'spotify_client_id', value: oldSpotifyId.toString());
      await _box.delete('spotify_client_id');
      _spotifyClientId = oldSpotifyId.toString();
      migrated = true;
    }

    final oldSpotifySecret = _box.get('spotify_client_secret');
    if (oldSpotifySecret != null && oldSpotifySecret.toString().isNotEmpty) {
      await _secureStorage.write(key: 'spotify_client_secret', value: oldSpotifySecret.toString());
      await _box.delete('spotify_client_secret');
      _spotifyClientSecret = oldSpotifySecret.toString();
      migrated = true;
    }

    if (migrated) {
      debugPrint('Sensitive data migrated to Secure Storage successfully.');
    }
  }

  Future<void> setSkipWhatsApp(bool value) async {
    _skipWhatsApp = value;
    await _box.put('skipWhatsApp', value);
    notifyListeners();
  }

  Future<void> setLanguage(String lang) async {
    _language = lang;
    await _box.put('language', lang);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    await _box.put('themeMode', mode.index);
    notifyListeners();
  }

  Future<void> toggleCrossfade(bool value) async {
    _crossfadeEnabled = value;
    await _box.put('crossfadeEnabled', value);
    notifyListeners();
  }

  Future<void> setCrossfadeDuration(double duration) async {
    _crossfadeDuration = duration;
    await _box.put('crossfadeDuration', duration);
    notifyListeners();
  }

  Future<void> toggleGaplessPlayback(bool value) async {
    _gaplessPlayback = value;
    await _box.put('gaplessPlayback', value);
    notifyListeners();
  }

  Future<void> toggleNormalizeVolume(bool value) async {
    _normalizeVolume = value;
    await _box.put('normalizeVolume', value);
    notifyListeners();
  }

  Future<void> toggleShowLyrics(bool value) async {
    _showLyrics = value;
    await _box.put('showLyrics', value);
    notifyListeners();
  }

  Future<void> setDefaultSort(String sort) async {
    _defaultSort = sort;
    await _box.put('defaultSort', sort);
    notifyListeners();
  }

  Future<void> setSpotifyClientId(String id) async {
    _spotifyClientId = id;
    await _secureStorage.write(key: 'spotify_client_id', value: id);
    notifyListeners();
  }

  Future<void> setSpotifyClientSecret(String secret) async {
    _spotifyClientSecret = secret;
    await _secureStorage.write(key: 'spotify_client_secret', value: secret);
    notifyListeners();
  }

  Future<void> setDeezerArl(String arl) async {
    _deezerArl = arl;
    await _secureStorage.write(key: 'deezer_arl', value: arl);
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    _hasSeenOnboarding = true;
    await _box.put('hasSeenOnboarding', true);
    notifyListeners();
  }
}
