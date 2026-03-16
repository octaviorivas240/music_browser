import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

class SettingsProvider extends ChangeNotifier {
  late Box _box;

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

  SettingsProvider() {
    _init();
  }

  void _init() {
    _box = Hive.box('settings');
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
    _spotifyClientId = _box.get('spotify_client_id', defaultValue: '');
    _spotifyClientSecret = _box.get('spotify_client_secret', defaultValue: '');
    _deezerArl = _box.get('deezer_arl', defaultValue: '');
    notifyListeners();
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
    await _box.put('spotify_client_id', id);
    notifyListeners();
  }

  Future<void> setSpotifyClientSecret(String secret) async {
    _spotifyClientSecret = secret;
    await _box.put('spotify_client_secret', secret);
    notifyListeners();
  }

  Future<void> setDeezerArl(String arl) async {
    _deezerArl = arl;
    await _box.put('deezer_arl', arl);
    notifyListeners();
  }
}
