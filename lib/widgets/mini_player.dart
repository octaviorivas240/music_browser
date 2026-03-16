import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:just_audio/just_audio.dart';
import 'dart:io';

import '../providers/audio_provider.dart';
import '../models/song_model.dart';
import '../screens/now_playing_screen.dart';
import 'audio_visualizer.dart';

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    // Only rebuild the main container when the current song structurally changes
    return Selector<AudioProvider, SongModel?>(
      selector: (context, audio) => audio.currentSong,
      builder: (context, song, child) {
        if (song == null) return const SizedBox.shrink();
        return _MiniPlayerContent(song: song);
      },
    );
  }
}

class _MiniPlayerContent extends StatelessWidget {
  final SongModel song;
  const _MiniPlayerContent({required this.song});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final audio = context.read<AudioProvider>();

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const NowPlayingScreen(),
          transitionsBuilder: (_, anim, __, child) => SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
            child: child,
          ),
        ),
      ),
      child: Container(
        height: 80,
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: theme.colorScheme.surface.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Visualizer at the bottom background
            Positioned(
              bottom: 2,
              left: 0,
              right: 0,
              child: Opacity(
                opacity: 0.4,
                child: AudioVisualizer(
                  barCount: 45,
                  height: 30, // Increased height for better visibility
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            
            Column(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      // Album Art
                      Padding(
                        padding: const EdgeInsets.all(10.0),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            width: 52,
                            height: 52,
                            child: _buildBackgroundImage(song.albumArt),
                          ),
                        ),
                      ),
                      
                      // Title & Artist
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              song.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              song.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.white60,
                              ),
                            ),
                          ],
                        ),
                      ),
                      
                      // Controls
                      StreamBuilder<PlayerState>(
                        stream: audio.playerStateStream,
                        builder: (context, snapshot) {
                          final isPlaying = snapshot.data?.playing ?? false;
                          final isLoading =
                              snapshot.data?.processingState == ProcessingState.loading ||
                              snapshot.data?.processingState == ProcessingState.buffering;

                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isLoading)
                                Padding(
                                  padding: const EdgeInsets.all(12.0),
                                  child: SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                )
                              else
                                IconButton(
                                  icon: Icon(isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                                  color: Colors.white,
                                  iconSize: 32,
                                  onPressed: audio.togglePlayPause,
                                ),
                              IconButton(
                                icon: const Icon(Icons.skip_next_rounded),
                                color: Colors.white,
                                iconSize: 32,
                                onPressed: audio.skipToNext,
                              ),
                              const SizedBox(width: 8),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
                
                // Thin progress line
                StreamBuilder<PositionData>(
                  stream: audio.positionDataStream,
                  builder: (context, snapshot) {
                    final pos = snapshot.data?.position.inMilliseconds.toDouble() ?? 0.0;
                    final durationData = snapshot.data?.duration.inMilliseconds.toDouble() ?? 1.0;
                    final dur = durationData > 0 ? durationData : 1.0;
                    final value = (pos / dur).clamp(0.0, 1.0);
                    
                    return LinearProgressIndicator(
                      value: value,
                      backgroundColor: Colors.transparent,
                      color: theme.colorScheme.primary,
                      minHeight: 2,
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackgroundImage(String? artPath) {
    if (artPath == null) {
      return Container(
        color: const Color(0XFF1e293b), // Fallback dark blue/slate
        child: const Center(
          child: Icon(Icons.music_note, color: Colors.white24, size: 80),
        ),
      );
    }
    
    if (artPath.startsWith('http')) {
      return Image.network(
        artPath,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _buildBackgroundImage(null),
      );
    }

    final file = File(artPath);
    if (file.existsSync()) {
      return Image.file(
        file,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _buildBackgroundImage(null),
      );
    }

    return _buildBackgroundImage(null);
  }
}
