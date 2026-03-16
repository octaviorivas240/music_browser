import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';

import '../models/song_model.dart';
import '../providers/audio_provider.dart';

class LyricsWidget extends StatelessWidget {
  final SongModel song;

  const LyricsWidget({super.key, required this.song});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final audio = context.watch<AudioProvider>();
    
    final cache = Hive.box('metadata_cache');
    final songCache = cache.get(song.id);
    
    String? syncedLyrics;
    String? plainLyrics;

    if (songCache != null) {
      syncedLyrics = songCache['lyrics_synced'];
      plainLyrics = songCache['lyrics_plain'];
    }

    if (syncedLyrics != null && syncedLyrics.isNotEmpty) {
      final lines = LrcParser.parse(syncedLyrics);
      if (lines.isNotEmpty) {
        return StreamBuilder<Duration>(
          stream: audio.positionStream,
          builder: (context, snapshot) {
            final position = snapshot.data ?? Duration.zero;
            return SyncedLyricsWidget(lyrics: lines, position: position);
          },
        );
      }
    }

    if (plainLyrics != null && plainLyrics.isNotEmpty) {
      return SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Text(
          plainLyrics,
          style: theme.textTheme.bodyLarge?.copyWith(
            height: 1.8,
            fontSize: 16,
          ),
          textAlign: TextAlign.center,
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lyrics_outlined,
                size: 56, color: theme.colorScheme.primary.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            Text(
              'Lyrics',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Lyrics for "${song.title}" by ${song.artist}',
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              'Tap "Auto-Download Missing Info" in Settings\nto fetch lyrics for your library.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// Synced lyric line model for LRC support
class LyricLine {
  final Duration timestamp;
  final String text;

  const LyricLine({required this.timestamp, required this.text});
}

// LRC parser utility
class LrcParser {
  static List<LyricLine> parse(String lrcContent) {
    final lines = <LyricLine>[];
    final regex = RegExp(r'\[(\d{2}):(\d{2})\.(\d{2,3})\](.*)');

    for (final line in lrcContent.split('\n')) {
      final match = regex.firstMatch(line.trim());
      if (match != null) {
        final minutes = int.parse(match.group(1)!);
        final seconds = int.parse(match.group(2)!);
        final ms = int.parse(match.group(3)!.padRight(3, '0'));
        final text = match.group(4)?.trim() ?? '';

        lines.add(LyricLine(
          timestamp: Duration(
              minutes: minutes, seconds: seconds, milliseconds: ms),
          text: text,
        ));
      }
    }

    lines.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return lines;
  }
}

// Synced lyrics widget (when LRC data is available)
class SyncedLyricsWidget extends StatefulWidget {
  final List<LyricLine> lyrics;
  final Duration position;

  const SyncedLyricsWidget({
    super.key,
    required this.lyrics,
    required this.position,
  });

  @override
  State<SyncedLyricsWidget> createState() => _SyncedLyricsWidgetState();
}

class _SyncedLyricsWidgetState extends State<SyncedLyricsWidget> {
  final ScrollController _scrollController = ScrollController();

  int get _currentLineIndex {
    int idx = 0;
    for (int i = 0; i < widget.lyrics.length; i++) {
      if (widget.lyrics[i].timestamp <= widget.position) idx = i;
    }
    return idx;
  }

  @override
  void didUpdateWidget(covariant SyncedLyricsWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scrollToCurrentLine();
  }

  void _scrollToCurrentLine() {
    final idx = _currentLineIndex;
    const lineHeight = 48.0;
    final offset = (idx * lineHeight) -
        (_scrollController.position.viewportDimension / 2) +
        lineHeight / 2;

    _scrollController.animateTo(
      offset.clamp(0.0, _scrollController.position.maxScrollExtent),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentIdx = _currentLineIndex;

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(vertical: 100, horizontal: 24),
      itemCount: widget.lyrics.length,
      itemBuilder: (context, i) {
        final isCurrent = i == currentIdx;
        return AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 200),
          style: TextStyle(
            fontSize: isCurrent ? 22 : 16,
            fontWeight:
                isCurrent ? FontWeight.bold : FontWeight.normal,
            color: isCurrent
                ? theme.colorScheme.primary
                : theme.textTheme.bodyMedium?.color,
            height: 2.5,
            fontFamily: 'Poppins',
          ),
          child: Text(
            widget.lyrics[i].text,
            textAlign: TextAlign.center,
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
}
