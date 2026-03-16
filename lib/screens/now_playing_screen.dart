import 'dart:io';
import 'package:flutter/material.dart' hide RepeatMode;
import 'package:provider/provider.dart';
import 'package:just_audio/just_audio.dart';
import 'package:palette_generator/palette_generator.dart';

import '../providers/audio_provider.dart';

import '../widgets/progress_bar_widget.dart';
import '../widgets/lyrics_widget.dart';
import '../widgets/canvas_cover.dart';
import '../widgets/audio_visualizer.dart';
import 'queue_screen.dart';
import 'equalizer_screen.dart';
import 'metadata_editor_screen.dart';

class NowPlayingScreen extends StatefulWidget {
  const NowPlayingScreen({super.key});

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen>
    with SingleTickerProviderStateMixin {
  late TabController _contentController;
  bool _showLyrics = false;
  Color _bgColor1 = const Color(0xFF0D0D1A);
  Color _bgColor2 = const Color(0xFF1A1433);
  String? _lastArtPath;

  @override
  void initState() {
    super.initState();
    _contentController = TabController(length: 2, vsync: this);
    // Schedule palette extraction after the first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final audio = context.read<AudioProvider>();
      _extractPalette(audio.currentSong?.albumArt);
    });
  }

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _extractPalette(String? artPath) async {
    if (artPath == null || artPath == _lastArtPath) return;
    _lastArtPath = artPath;
    try {
      ImageProvider provider;
      if (artPath.startsWith('http')) {
        provider = NetworkImage(artPath);
      } else {
        provider = FileImage(File(artPath));
      }
      final pg = await PaletteGenerator.fromImageProvider(
        provider,
        size: const Size(150, 150),
        maximumColorCount: 8,
      );
      if (mounted) {
        setState(() {
          _bgColor1 = pg.dominantColor?.color ?? const Color(0xFF0D0D1A);
          _bgColor2 = pg.vibrantColor?.color ?? const Color(0xFF1A1433);
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final audio = context.watch<AudioProvider>();
    final song = audio.currentSong;

    if (song == null) {
      return const Scaffold(
        body: Center(child: Text('No song playing')),
      );
    }

    // Trigger palette only when song changes (not on every build/frame).
    if (song.albumArt != _lastArtPath) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _extractPalette(song.albumArt));
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              _bgColor1.withValues(alpha: 0.95),
              _bgColor2.withValues(alpha: 0.85),
              const Color(0xFF0D0D1A),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
        child: Column(
          children: [
            AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.keyboard_arrow_down),
                iconSize: 32,
                onPressed: () => Navigator.pop(context),
              ),
              title: Column(
                children: [
                  Text('NOW PLAYING',
                      style: theme.textTheme.bodySmall?.copyWith(
                        letterSpacing: 2,
                        color: Colors.white70,
                      )),
                ],
              ),
              centerTitle: true,
              actions: [
                IconButton(
                  icon: const Icon(Icons.more_vert),
                  onPressed: () => _showOptionsMenu(context, audio),
                ),
              ],
            ),
            Expanded(
              child: GestureDetector(
                onHorizontalDragEnd: (details) {
                  if (details.primaryVelocity == null) return;
                  if (details.primaryVelocity! < -300) audio.skipToNext();
                  else if (details.primaryVelocity! > 300) audio.skipToPrevious();
                },
                onVerticalDragEnd: (details) {
                  if ((details.primaryVelocity ?? 0) > 400) Navigator.pop(context);
                },
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim, child: child),
                  child: _showLyrics
                      ? LyricsWidget(key: ValueKey('lyrics_${song.id}'), song: song)
                      : CanvasCover(key: ValueKey('cover_${song.id}'), song: song),
                ),
              ),
            ),

          // Song info
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        song.artist,
                        style: theme.textTheme.bodyMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    audio.isFavorite(song.id)
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: audio.isFavorite(song.id)
                        ? theme.colorScheme.secondary
                        : null,
                  ),
                  onPressed: () => audio.toggleFavorite(song),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Progress bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: ProgressBarWidget(audio: audio),
          ),

          const SizedBox(height: 8),
          
          // Audio Visualizer
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: AudioVisualizer(
              barCount: 30, 
              height: 40, 
              color: theme.colorScheme.primary.withValues(alpha: 0.3)
            ),
          ),

          const SizedBox(height: 8),

          // Main controls
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Shuffle
                IconButton(
                  icon: Icon(
                    Icons.shuffle,
                    color: audio.shuffleMode == ShuffleMode.on
                        ? theme.colorScheme.primary
                        : null,
                  ),
                  onPressed: audio.toggleShuffle,
                ),

                // Previous
                IconButton(
                  icon: const Icon(Icons.skip_previous),
                  iconSize: 40,
                  onPressed: audio.skipToPrevious,
                ),

                // Play/Pause
                StreamBuilder<PlayerState>(
                  stream: audio.playerStateStream,
                  builder: (context, snapshot) {
                    final state = snapshot.data;
                    final isLoading =
                        state?.processingState == ProcessingState.loading ||
                            state?.processingState == ProcessingState.buffering;

                    return GestureDetector(
                      onTap: audio.togglePlayPause,
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [
                              theme.colorScheme.primary,
                              theme.colorScheme.secondary,
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: theme.colorScheme.primary.withAlpha((0.4 * 255).round()),
                              blurRadius: 20,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                        child: isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2)
                            : Icon(
                                state?.playing == true
                                    ? Icons.pause
                                    : Icons.play_arrow,
                                color: Colors.white,
                                size: 36,
                              ),
                      ),
                    );
                  },
                ),

                // Next
                IconButton(
                  icon: const Icon(Icons.skip_next),
                  iconSize: 40,
                  onPressed: audio.skipToNext,
                ),

                // Repeat
                IconButton(
                  icon: Icon(
                    audio.repeatMode == RepeatMode.one
                        ? Icons.repeat_one
                        : Icons.repeat,
                    color: audio.repeatMode != RepeatMode.none
                        ? theme.colorScheme.primary
                        : null,
                  ),
                  onPressed: audio.cycleRepeatMode,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
        ],
        ),
        ),
      ),
    );
  }

  void _showOptionsMenu(BuildContext context, AudioProvider audio) {
    final song = audio.currentSong;
    if (song == null) return;
    
    final theme = Theme.of(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          ListTile(
            leading: const Icon(Icons.add_to_photos_outlined),
            title: const Text('Add to Playlist'),
            onTap: () {
              Navigator.pop(context);
              // Show playlist picker
            },
          ),
          ListTile(
            leading: const Icon(Icons.queue_play_next),
            title: const Text('Play Next'),
            onTap: () {
              audio.addNextInQueue(song);
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.add_to_queue_outlined),
            title: const Text('Add to Queue'),
            onTap: () {
              audio.addToQueue(song);
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Song Info'),
            onTap: () {
              Navigator.pop(context);
              _showSongInfo(context, song);
            },
          ),
          ListTile(
            leading: const Icon(Icons.edit_note),
            title: const Text('Edit Metadata'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => MetadataEditorScreen(song: song)),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: Icon(Icons.lyrics_outlined, color: _showLyrics ? theme.colorScheme.primary : null),
            title: const Text('Toggle Lyrics'),
            onTap: () {
              Navigator.pop(context);
              setState(() => _showLyrics = !_showLyrics);
            },
          ),
          ListTile(
            leading: const Icon(Icons.queue_music),
            title: const Text('Playing Queue'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const QueueScreen()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.equalizer),
            title: const Text('Equalizer'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const EqualizerScreen()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.speed),
            title: const Text('Playback Speed'),
            onTap: () {
              Navigator.pop(context);
              _showSpeedDialog(context, audio);
            },
          ),
          ListTile(
            leading: Icon(Icons.timer_outlined, color: audio.sleepTimer != null ? theme.colorScheme.primary : null),
            title: const Text('Sleep Timer'),
            onTap: () {
              Navigator.pop(context);
              _showSleepTimerDialog(context, audio);
            },
          ),
        ],
      ),
    ),
  );
}

  void _showSongInfo(BuildContext context, dynamic song) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Song Info'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _infoRow('Title', song.title),
            _infoRow('Artist', song.artist),
            _infoRow('Album', song.album),
            if (song.year != null) _infoRow('Year', song.year.toString()),
            if (song.genre != null) _infoRow('Genre', song.genre!),
            _infoRow('Duration', song.durationFormatted),
            if (song.bitrate != null)
              _infoRow('Bitrate', '${song.bitrate} kbps'),
            if (song.size != null)
              _infoRow('Size',
                  '${(song.size! / 1048576).toStringAsFixed(1)} MB'),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'))
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
                width: 80,
                child: Text(label,
                    style: const TextStyle(fontWeight: FontWeight.w600))),
            Expanded(child: Text(value)),
          ],
        ),
      );

  void _showSpeedDialog(BuildContext context, AudioProvider audio) {
    showModalBottomSheet(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Playback Speed',
                  style:
                      TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Text('${audio.speed.toStringAsFixed(2)}x',
                  style: const TextStyle(
                      fontSize: 36, fontWeight: FontWeight.bold)),
              Slider(
                value: audio.speed,
                min: 0.25,
                max: 3.0,
                divisions: 23,
                onChanged: (v) {
                  audio.setSpeed(v);
                  setState(() {});
                },
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [0.5, 0.75, 1.0, 1.25, 1.5, 2.0].map((s) {
                  return TextButton(
                    onPressed: () {
                      audio.setSpeed(s);
                      setState(() {});
                    },
                    child: Text('${s}x'),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSleepTimerDialog(BuildContext context, AudioProvider audio) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Sleep Timer',
                style:
                    TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            if (audio.sleepTimer != null) ...[
              ListTile(
                leading: const Icon(Icons.timer_off),
                title: const Text('Cancel Timer'),
                onTap: () {
                  audio.cancelSleepTimer();
                  Navigator.pop(context);
                },
              ),
              const Divider(),
            ],
            ...[5, 10, 15, 20, 30, 45, 60].map(
              (minutes) => ListTile(
                leading: const Icon(Icons.timer),
                title: Text('$minutes minutes'),
                onTap: () {
                  audio.setSleepTimer(Duration(minutes: minutes));
                  Navigator.pop(context);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
