import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/library_provider.dart';
import '../providers/audio_provider.dart';
import '../widgets/song_tile.dart';
import 'now_playing_screen.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final audio = context.read<AudioProvider>();
    final theme = Theme.of(context);

    final mostPlayed = library.mostPlayed;
    final recentlyAdded = library.recentlyAdded;
    final neverPlayed = library.neverPlayed;

    final listeningTime = library.totalListeningTime;
    final totalSongs = library.totalSongs;
    final totalDuration = library.totalDuration;

    String _formatDuration(Duration d) {
      final h = d.inHours;
      final m = d.inMinutes.remainder(60);
      if (h > 0) return '${h}h ${m}m';
      return '${m}m';
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Listening Stats'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Overview cards
          Row(
            children: [
              _StatCard(
                icon: Icons.library_music,
                value: '$totalSongs',
                label: 'Songs',
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 12),
              _StatCard(
                icon: Icons.access_time,
                value: _formatDuration(totalDuration),
                label: 'Library',
                color: const Color(0xFFD85A30),
              ),
              const SizedBox(width: 12),
              _StatCard(
                icon: Icons.headphones,
                value: _formatDuration(listeningTime),
                label: 'Listened',
                color: Colors.green,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Most played
          if (mostPlayed.isNotEmpty) ...[
            _SectionHeader(title: '🔥 Most Played', count: mostPlayed.length),
            ...mostPlayed.take(10).map((song) => SongTile(
                  song: song,
                  trailing: Text(
                    '${song.playCount}x',
                    style: TextStyle(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.bold),
                  ),
                  onTap: () {
                    audio.playSong(song, queue: mostPlayed);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const NowPlayingScreen()),
                    );
                  },
                )),
            const SizedBox(height: 24),
          ],

          // Recently added
          if (recentlyAdded.isNotEmpty) ...[
            _SectionHeader(
                title: '🕒 Recently Added', count: recentlyAdded.length),
            ...recentlyAdded.take(10).map((song) => SongTile(
                  song: song,
                  onTap: () {
                    audio.playSong(song, queue: recentlyAdded);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const NowPlayingScreen()),
                    );
                  },
                )),
            const SizedBox(height: 24),
          ],

          // Never played
          if (neverPlayed.isNotEmpty) ...[
            _SectionHeader(
                title: '💤 Never Played', count: neverPlayed.length),
            ...neverPlayed.take(10).map((song) => SongTile(
                  song: song,
                  onTap: () {
                    audio.playSong(song, queue: neverPlayed);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const NowPlayingScreen()),
                    );
                  },
                )),
          ],
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(value,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: color)),
            Text(label,
                style: const TextStyle(fontSize: 11, color: Colors.white54)),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;

  const _SectionHeader({required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold)),
          const Spacer(),
          Text('$count songs',
              style: const TextStyle(color: Colors.white38, fontSize: 12)),
        ],
      ),
    );
  }
}
