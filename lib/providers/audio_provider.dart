import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:audio_session/audio_session.dart';
import 'package:rxdart/rxdart.dart';
import 'package:hive/hive.dart';
import 'package:home_widget/home_widget.dart';
import 'dart:io';

import '../models/song_model.dart';
import '../providers/library_provider.dart';
import '../providers/equalizer_provider.dart';

enum RepeatMode { none, one, all }

enum ShuffleMode { off, on }

class PositionData {
  final Duration position;
  final Duration bufferedPosition;
  final Duration duration;

  PositionData(this.position, this.bufferedPosition, this.duration);
}

class AudioProvider extends ChangeNotifier with WidgetsBindingObserver {
  late final AudioPlayer _player;
  late final AndroidEqualizer _equalizer;
  ConcatenatingAudioSource? _playlist;

  List<SongModel> _queue = [];
  List<SongModel> _originalQueue = [];
  int _currentIndex = -1;

  RepeatMode _repeatMode = RepeatMode.none;
  ShuffleMode _shuffleMode = ShuffleMode.off;
  double _volume = 1.0;
  double _speed = 1.0;
  double _pitch = 1.0;
  bool _isInitialized = false;
  SleepTimer? _sleepTimer;

  // Getters
  AudioPlayer get player => _player;
  List<SongModel> get queue => _queue;
  int get currentIndex => _currentIndex;
  RepeatMode get repeatMode => _repeatMode;
  ShuffleMode get shuffleMode => _shuffleMode;
  double get volume => _volume;
  double get speed => _speed;
  double get pitch => _pitch;
  bool get isPlaying => _player.playing;
  SleepTimer? get sleepTimer => _sleepTimer;

  SongModel? get currentSong =>
      _currentIndex >= 0 && _currentIndex < _queue.length
          ? _queue[_currentIndex]
          : null;

  Stream<PlayerState> get playerStateStream => _player.playerStateStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration> get bufferedPositionStream => _player.bufferedPositionStream;

  Stream<PositionData> get positionDataStream =>
      Rx.combineLatest3<Duration, Duration, Duration?, PositionData>(
        _player.positionStream,
        _player.bufferedPositionStream,
        _player.durationStream,
        (position, bufferedPosition, duration) => PositionData(
          position,
          bufferedPosition,
          duration ?? Duration.zero,
        ),
      );

  AudioProvider() {
    WidgetsBinding.instance.addObserver(this);
    _equalizer = AndroidEqualizer();
    _player = AudioPlayer(
      audioPipeline: AudioPipeline(androidAudioEffects: [_equalizer]),
    );
    _init();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      // User dismissed the app from recents, stop the service unconditionally.
      stop();
    }
  }

  void updateLibrary(LibraryProvider library) {
    // Called when library updates
  }

  EqualizerProvider? _lastEq;

  void updateEqualizer(EqualizerProvider eq) {
    _lastEq = eq;
    _applyEqualizer(eq);
  }

  Future<void> _applyEqualizer(EqualizerProvider eq) async {
    if (!Platform.isAndroid) return;

    try {
      await _equalizer.setEnabled(eq.enabled);
      if (!eq.enabled) return;

      // Retry up to 3 times waiting for the pipeline to be ready.
      AndroidEqualizerParameters? params;
      for (int attempt = 0; attempt < 3; attempt++) {
        try {
          params = await _equalizer.parameters;
          if (params.bands.isNotEmpty) break;
        } catch (_) {
          await Future.delayed(const Duration(milliseconds: 400));
        }
      }
      if (params == null || params.bands.isEmpty) return;

      final uiBands = eq.bands;
      final deviceBands = params.bands;
      final minDb = params.minDecibels;
      final maxDb = params.maxDecibels;

      for (int i = 0; i < deviceBands.length; i++) {
        // Map device band index to our 10 UI bands.
        final double ratio = deviceBands.length > 1
            ? i / (deviceBands.length - 1)
            : 0.0;
        final int mapped = (ratio * (uiBands.length - 1)).round();
        final double gain = uiBands[mapped].clamp(minDb, maxDb);
        await deviceBands[i].setGain(gain);
      }
    } catch (e) {
      debugPrint('[EQ] apply error: $e');
    }
  }

  Future<void> _init() async {
    if (_isInitialized) return;
    _isInitialized = true;

    // Configure audio session
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());

    // Handle unplugged headphones
    session.becomingNoisyEventStream.listen((_) {
      if (isPlaying) {
        pause();
      }
    });

    // Handle audio focus interruptions
    session.interruptionEventStream.listen((event) {
      if (event.begin) {
        switch (event.type) {
          case AudioInterruptionType.duck:
            if (session.androidAudioAttributes!.usage ==
                AndroidAudioUsage.game) {
              setVolume(volume / 2);
            }
            break;
          case AudioInterruptionType.pause:
          case AudioInterruptionType.unknown:
            if (isPlaying) {
              pause();
            }
            break;
        }
      } else {
        switch (event.type) {
          case AudioInterruptionType.duck:
            setVolume(volume * 2);
            break;
          case AudioInterruptionType.pause:
            // Optionally resume play() here. 
            // Many apps require user to manually resume after call drops.
            break;
          case AudioInterruptionType.unknown:
            break;
        }
      }
    });

    // Sync AudioPlayer sequence index with our queue natively!
    _player.currentIndexStream.listen((index) {
      if (index != null && index != _currentIndex && index < _queue.length) {
        _currentIndex = index;
        _updateRecentlyPlayed();
        _updateWidget();
        notifyListeners();
      }
    });

    _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed ||
          state.playing != _player.playing) {
        _updateWidget();
      }
      notifyListeners();
    });

    _player.volumeStream.listen((v) {
      _volume = v;
      // Do NOT notifyListeners here – volume changes don't need full tree rebuild
    });

    // Listen for shuffle button taps from the native notification
    if (Platform.isAndroid) {
      const EventChannel('audvex/shuffle_channel')
          .receiveBroadcastStream()
          .listen((event) {
        if (event == 'shuffle_toggle') {
          toggleShuffle();
        }
      });
    }
  }

  // ===================== PLAYBACK CONTROL =====================

  Future<void> playSong(SongModel song, {List<SongModel>? queue, int? index}) async {
    try {
      if (queue != null) {
        _originalQueue = List.from(queue);
        _queue = List.from(queue);
        final songIndex = index ?? queue.indexWhere((s) => s.id == song.id);
        _currentIndex = songIndex >= 0 ? songIndex : 0;
      } else if (!_queue.contains(song)) {
        _queue.add(song);
        _currentIndex = _queue.length - 1;
      } else {
        _currentIndex = _queue.indexOf(song);
      }

      await _player.stop();
      _playlist = ConcatenatingAudioSource(
        useLazyPreparation: false, // pre-buffer next track for gapless playback
        children: _queue.map((s) => _buildAudioSource(s)).toList(),
      );

      final normalizedVol = _calculateNormalizedVolume(currentSong!);
      await _player.setVolume(normalizedVol * _volume);
      
      await _player.setAudioSource(_playlist!, initialIndex: _currentIndex, initialPosition: Duration.zero);
      await _player.play();

      // Re-apply EQ after audio source is set (pipeline is now ready).
      if (_lastEq != null) await _applyEqualizer(_lastEq!);

      _updateRecentlyPlayed();
      _updateWidget();
      notifyListeners();
    } catch (e) {
      debugPrint('Error playing song: $e');
    }
  }

  double _calculateNormalizedVolume(SongModel song) {
    return 0.85; // Reserve 15% headroom for normalization flattening
  }

  AudioSource _buildAudioSource(SongModel song) {
    return AudioSource.uri(
      Uri.parse(song.filePath.startsWith('http')
          ? song.filePath
          : 'file://${song.filePath}'),
      tag: MediaItem(
        id: song.id,
        title: song.title,
        artist: song.artist,
        album: song.album,
        artUri: song.albumArt != null 
          ? Uri.parse(song.albumArt!.startsWith('http') ? song.albumArt! : 'file://${song.albumArt!}') 
          : null,
        duration: Duration(milliseconds: song.duration),
      ),
    );
  }

  Future<void> play() async {
    await _player.play();
    notifyListeners();
  }

  Future<void> pause() async {
    await _player.pause();
    notifyListeners();
  }

  Future<void> togglePlayPause() async {
    if (_player.playing) {
      await pause();
    } else {
      await play();
    }
  }

  Future<void> stop() async {
    await _player.stop();
    notifyListeners();
  }

  Future<void> seekTo(Duration position) async {
    await _player.seek(position);
  }

  Future<void> seekToIndex(int index) async {
    if (index >= 0 && index < _queue.length) {
      await _player.seek(Duration.zero, index: index);
      if (!_player.playing) {
        await _player.play();
      }
    }
  }

  Future<void> skipToNext() async {
    await _player.seekToNext();
  }

  Future<void> skipToPrevious() async {
    final position = _player.position;
    if (position.inSeconds > 3) {
      await _player.seek(Duration.zero);
    } else {
      await _player.seekToPrevious();
    }
  }

  // ===================== QUEUE MANAGEMENT =====================

  void addToQueue(SongModel song) {
    _queue.add(song);
    if (_playlist != null) {
      _playlist!.add(_buildAudioSource(song));
    }
    notifyListeners();
  }

  void addNextInQueue(SongModel song) {
    final nextIndex = _currentIndex + 1;
    _queue.insert(nextIndex, song);
    if (_playlist != null) {
      _playlist!.insert(nextIndex, _buildAudioSource(song));
    }
    notifyListeners();
  }

  void removeFromQueue(int index) {
    if (index != _currentIndex) {
      _queue.removeAt(index);
      if (_playlist != null) {
        _playlist!.removeAt(index);
      }
      if (index < _currentIndex) _currentIndex--;
      notifyListeners();
    }
  }

  void reorderQueue(int oldIndex, int newIndex) {
    final song = _queue.removeAt(oldIndex);
    _queue.insert(newIndex, song);
    if (_playlist != null) {
      _playlist!.move(oldIndex, newIndex);
    }
    if (oldIndex == _currentIndex) {
      _currentIndex = newIndex;
    }
    notifyListeners();
  }

  void clearQueue() {
    final current = currentSong;
    _queue.clear();
    if (current != null) {
      _queue.add(current);
      _currentIndex = 0;
      if (_playlist != null) {
        _playlist!.clear();
        _playlist!.add(_buildAudioSource(current));
      }
    }
    _updateWidget();
    notifyListeners();
  }

  // ===================== SHUFFLE & REPEAT =====================

  void toggleShuffle() {
    if (_shuffleMode == ShuffleMode.off) {
      _shuffleMode = ShuffleMode.on;
      _player.setShuffleModeEnabled(true);
      _player.shuffle();
    } else {
      _shuffleMode = ShuffleMode.off;
      _player.setShuffleModeEnabled(false);
    }
    notifyListeners();
  }

  void cycleRepeatMode() {
    switch (_repeatMode) {
      case RepeatMode.none:
        _repeatMode = RepeatMode.all;
        _player.setLoopMode(LoopMode.all);
        break;
      case RepeatMode.all:
        _repeatMode = RepeatMode.one;
        _player.setLoopMode(LoopMode.one);
        break;
      case RepeatMode.one:
        _repeatMode = RepeatMode.none;
        _player.setLoopMode(LoopMode.off);
        break;
    }
    notifyListeners();
  }

  // ===================== VOLUME & SPEED =====================

  Future<void> setVolume(double volume) async {
    _volume = volume.clamp(0.0, 1.0);
    await _player.setVolume(_volume * 0.85); // Account for pseudo-normalization headroom
    notifyListeners();
  }

  Future<void> setSpeed(double speed) async {
    _speed = speed.clamp(0.25, 3.0);
    await _player.setSpeed(_speed);
    notifyListeners();
  }

  Future<void> setPitch(double pitch) async {
    _pitch = pitch.clamp(0.5, 2.0);
    // Note: just_audio doesn't support pitch natively
    notifyListeners();
  }

  // ===================== SLEEP TIMER =====================

  void setSleepTimer(Duration duration) {
    _sleepTimer?.cancel();
    _sleepTimer = SleepTimer(
      duration: duration,
      onExpire: () {
        pause();
        _sleepTimer = null;
        notifyListeners();
      },
    );
    _sleepTimer!.start();
    notifyListeners();
  }

  void cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    notifyListeners();
  }

  // ===================== FAVORITES =====================

  Future<void> toggleFavorite(SongModel song) async {
    final box = Hive.box<SongModel>('favorites');
    if (box.containsKey(song.id)) {
      await box.delete(song.id);
    } else {
      await box.put(song.id, song.copyWith(isFavorite: true));
    }

    // Update in queue
    final idx = _queue.indexWhere((s) => s.id == song.id);
    if (idx != -1) {
      _queue[idx] = song.copyWith(isFavorite: !song.isFavorite);
    }
    notifyListeners();
  }

  bool isFavorite(String songId) {
    return Hive.box<SongModel>('favorites').containsKey(songId);
  }

  // ===================== RECENTLY PLAYED =====================

  void _updateRecentlyPlayed() {
    final song = currentSong;
    if (song == null) return;

    final box = Hive.box<SongModel>('recentlyPlayed');
    final updated = song.copyWith(
      lastPlayed: DateTime.now(),
      playCount: song.playCount + 1,
    );
    box.put(song.id, updated);

    // Keep only last 50
    if (box.length > 50) {
      final keys = box.keys.toList();
      box.delete(keys.first);
    }
  }

  List<SongModel> getRecentlyPlayed() {
    final box = Hive.box<SongModel>('recentlyPlayed');
    final songs = box.values.toList();
    songs.sort((a, b) =>
        (b.lastPlayed ?? DateTime(0)).compareTo(a.lastPlayed ?? DateTime(0)));
    return songs;
  }

  void _updateWidget() {
    HomeWidget.saveWidgetData<String>('title', currentSong?.title ?? 'No Song Playing');
    HomeWidget.saveWidgetData<String>('artist', currentSong?.artist ?? 'Music Browser');
    HomeWidget.saveWidgetData<bool>('isPlaying', isPlaying);
    HomeWidget.updateWidget(androidName: 'MusicWidgetProvider');
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _player.dispose();
    _sleepTimer?.cancel();
    super.dispose();
  }
}

class SleepTimer {
  final Duration duration;
  final VoidCallback onExpire;
  late DateTime _startTime;
  bool _isCancelled = false;

  SleepTimer({required this.duration, required this.onExpire});

  void start() {
    _startTime = DateTime.now();
    Future.delayed(duration, () {
      if (!_isCancelled) onExpire();
    });
  }

  void cancel() {
    _isCancelled = true;
  }

  Duration get remaining {
    final elapsed = DateTime.now().difference(_startTime);
    final r = duration - elapsed;
    return r.isNegative ? Duration.zero : r;
  }
}
