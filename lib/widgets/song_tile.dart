import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song_model.dart';
import '../providers/audio_provider.dart';
import '../providers/playlist_provider.dart';
import 'album_art_widget.dart';

class SongTile extends StatelessWidget {
  final SongModel song;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool isPlaying;

  const SongTile({
    super.key,
    required this.song,
    this.onTap,
    this.trailing,
    this.isPlaying = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Selector<AudioProvider, ({String? id, bool playing})>(
      selector: (_, audio) => (id: audio.currentSong?.id, playing: audio.isPlaying),
      builder: (context, state, _) {
        final isCurrent = isPlaying || state.id == song.id;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: SizedBox(
        width: 52,
        height: 52,
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: AlbumArtWidget(song: song, size: 52),
            ),
            if (isCurrent)
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: Colors.black45,
                ),
                child: Center(
                  child: Icon(
                    state.playing ? Icons.equalizer : Icons.pause,
                    color: theme.colorScheme.primary,
                    size: 24,
                  ),
                ),
              ),
          ],
        ),
      ),
      title: Text(
        song.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontWeight: FontWeight.w500,
          color: isCurrent ? theme.colorScheme.primary : null,
        ),
      ),
      subtitle: Text(
        '${song.artist} • ${song.durationFormatted}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall,
      ),
      trailing: trailing ??
          IconButton(
            icon: const Icon(Icons.more_vert, size: 20),
            onPressed: () => _showContextMenu(context, context.read<AudioProvider>()),
          ),
      onTap: onTap,
    );
      },
    );
  }

  void _showContextMenu(BuildContext context, AudioProvider audio) {
    showModalBottomSheet(
      context: context,
      builder: (_) => _SongContextMenu(song: song, audio: audio),
    );
  }
}

class _SongContextMenu extends StatelessWidget {
  final SongModel song;
  final AudioProvider audio;

  const _SongContextMenu({required this.song, required this.audio});

  @override
  Widget build(BuildContext context) {
    final playlists = context.read<PlaylistProvider>().playlists;
    final isFav = audio.isFavorite(song.id);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Song header
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: AlbumArtWidget(song: song, size: 48),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(song.title,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    Text(song.artist,
                        style: const TextStyle(color: Colors.white54),
                        maxLines: 1),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        ListTile(
          leading: Icon(isFav ? Icons.favorite : Icons.favorite_border,
              color: isFav ? Colors.red : null),
          title: Text(isFav ? 'Remove from Favorites' : 'Add to Favorites'),
          onTap: () {
            audio.toggleFavorite(song);
            Navigator.pop(context);
          },
        ),
        ListTile(
          leading: const Icon(Icons.queue_play_next),
          title: const Text('Play Next'),
          onTap: () {
            audio.addNextInQueue(song);
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Added to play next')),
            );
          },
        ),
        ListTile(
          leading: const Icon(Icons.add_to_queue_outlined),
          title: const Text('Add to Queue'),
          onTap: () {
            audio.addToQueue(song);
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Added to queue')),
            );
          },
        ),
        if (playlists.isNotEmpty)
          ListTile(
            leading: const Icon(Icons.playlist_add),
            title: const Text('Add to Playlist'),
            onTap: () {
              Navigator.pop(context);
              _showPlaylistPicker(context);
            },
          ),
        const SizedBox(height: 8),
      ],
    );
  }

  void _showPlaylistPicker(BuildContext context) {
    final playlistProvider = context.read<PlaylistProvider>();
    showModalBottomSheet(
      context: context,
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Add to Playlist',
                style:
                    TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          ...playlistProvider.playlists.map(
            (p) => ListTile(
              title: Text(p.name),
              subtitle: Text('${p.songCount} songs'),
              onTap: () {
                playlistProvider.addSongToPlaylist(p.id, song);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Added to ${p.name}')),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
