import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hive/hive.dart';

import '../providers/playlist_provider.dart';
import '../providers/audio_provider.dart';
import '../providers/library_provider.dart';
import '../models/playlist_model.dart';
import '../models/song_model.dart';
import '../widgets/song_tile.dart';
import 'now_playing_screen.dart';

class PlaylistsScreen extends StatelessWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;
  const PlaylistsScreen({super.key, required this.scaffoldKey});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: theme.scaffoldBackgroundColor,
          leading: IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => scaffoldKey.currentState?.openDrawer(),
          ),
          title: const Text('Playlists'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Playlists'),
              Tab(text: 'Favorites'),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () => _showCreatePlaylist(context),
            ),
          ],
        ),
        body: TabBarView(
          children: [
            _PlaylistsTab(),
            _FavoritesTab(),
          ],
        ),
      ),
    );
  }

  void _showCreatePlaylist(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Create Playlist'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Playlist name'),
          autofocus: true,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                context.read<PlaylistProvider>().createPlaylist(controller.text);
                Navigator.pop(context);
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

class _PlaylistsTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final playlists = context.watch<PlaylistProvider>().playlists;
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Text(
            'SMART PLAYLISTS',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: theme.colorScheme.primary,
            ),
          ),
        ),
        _SmartPlaylistTile(
          title: 'Recently Played',
          icon: Icons.history,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const _SmartPlaylistScreen(type: 'recent')),
          ),
        ),
        _SmartPlaylistTile(
          title: 'Recently Added',
          icon: Icons.new_releases,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const _SmartPlaylistScreen(type: 'added')),
          ),
        ),
        const Divider(height: 32),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(
            'YOUR PLAYLISTS',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: theme.colorScheme.primary,
            ),
          ),
        ),
        if (playlists.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32.0),
            child: Center(
              child: Text('No playlists yet', style: TextStyle(color: Colors.white38)),
            ),
          )
        else
          ...playlists.map((p) => _PlaylistTile(playlist: p)),
      ],
    );
  }
}

class _SmartPlaylistTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const _SmartPlaylistTile({required this.title, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: theme.colorScheme.surfaceContainerHighest,
        ),
        child: Icon(icon, color: theme.colorScheme.primary),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

class _SmartPlaylistScreen extends StatelessWidget {
  final String type;
  const _SmartPlaylistScreen({required this.type});

  @override
  Widget build(BuildContext context) {
    final audio = context.read<AudioProvider>();
    final library = context.watch<LibraryProvider>();
    
    List<SongModel> songs = [];
    String title = '';
    
    if (type == 'recent') {
      title = 'Recently Played';
      songs = audio.getRecentlyPlayed();
    } else if (type == 'added') {
      title = 'Recently Added';
      songs = List.from(library.allSongs);
      songs.sort((a, b) {
        try {
          final statA = File(a.filePath).statSync();
          final statB = File(b.filePath).statSync();
          return statB.modified.compareTo(statA.modified);
        } catch (_) {
          return 0;
        }
      });
      if (songs.length > 50) songs = songs.sublist(0, 50); // Keep top 50
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (songs.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.play_arrow),
              onPressed: () {
                audio.playSong(songs.first, queue: songs);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NowPlayingScreen()),
                );
              },
            ),
        ],
      ),
      body: songs.isEmpty
          ? const Center(child: Text('No songs found'))
          : ListView.builder(
              itemCount: songs.length,
              itemBuilder: (context, i) => SongTile(
                song: songs[i],
                onTap: () {
                  audio.playSong(songs[i], queue: songs, index: i);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const NowPlayingScreen()),
                  );
                },
              ),
            ),
    );
  }
}

class _PlaylistTile extends StatelessWidget {
  final PlaylistModel playlist;

  const _PlaylistTile({required this.playlist});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      leading: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: LinearGradient(
            colors: [
              theme.colorScheme.primary.withValues(alpha: 0.8),
              theme.colorScheme.secondary.withValues(alpha: 0.8),
            ],
          ),
        ),
        child: const Icon(Icons.playlist_play, color: Colors.white),
      ),
      title: Text(playlist.name,
          style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text('${playlist.songCount} songs'),
      trailing: PopupMenuButton(
        itemBuilder: (_) => [
          const PopupMenuItem(value: 'rename', child: Text('Rename')),
          const PopupMenuItem(
              value: 'delete',
              child:
                  Text('Delete', style: TextStyle(color: Colors.red))),
        ],
        onSelected: (action) {
          if (action == 'delete') {
            context.read<PlaylistProvider>().deletePlaylist(playlist.id);
          } else if (action == 'rename') {
            _showRename(context);
          }
        },
      ),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => PlaylistDetailScreen(playlist: playlist)),
      ),
    );
  }

  void _showRename(BuildContext context) {
    final ctrl = TextEditingController(text: playlist.name);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Rename Playlist'),
        content: TextField(controller: ctrl, autofocus: true),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              context
                  .read<PlaylistProvider>()
                  .renamePlaylist(playlist.id, ctrl.text);
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _FavoritesTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final favorites = Hive.box<SongModel>('favorites').values.toList();
    final audio = context.read<AudioProvider>();

    if (favorites.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.favorite_border, size: 80, color: Colors.white24),
            SizedBox(height: 16),
            Text('No favorites yet',
                style: TextStyle(color: Colors.white38)),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: favorites.length,
      itemBuilder: (context, i) => SongTile(
        song: favorites[i],
        onTap: () {
          audio.playSong(favorites[i], queue: favorites, index: i);
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const NowPlayingScreen()),
          );
        },
      ),
    );
  }
}

class PlaylistDetailScreen extends StatelessWidget {
  final PlaylistModel playlist;

  const PlaylistDetailScreen({super.key, required this.playlist});

  @override
  Widget build(BuildContext context) {
    final library = context.read<LibraryProvider>();
    final audio = context.read<AudioProvider>();
    final songs = playlist.songIds
        .map((id) => library.getSongById(id))
        .whereType<SongModel>()
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(playlist.name),
        actions: [
          if (songs.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.shuffle),
              onPressed: () {
                final shuffled = List<SongModel>.from(songs)..shuffle();
                audio.playSong(shuffled.first, queue: shuffled);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NowPlayingScreen()),
                );
              },
            ),
        ],
      ),
      body: songs.isEmpty
          ? const Center(child: Text('No songs in playlist'))
          : ReorderableListView.builder(
              itemCount: songs.length,
              onReorder: (oldIndex, newIndex) {
                if (newIndex > oldIndex) newIndex--;
                context.read<PlaylistProvider>().reorderPlaylist(
                    playlist.id, oldIndex, newIndex);
              },
              itemBuilder: (context, i) => SongTile(
                key: Key(songs[i].id),
                song: songs[i],
                onTap: () {
                  audio.playSong(songs[i], queue: songs, index: i);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const NowPlayingScreen()),
                  );
                },
                trailing: const Icon(Icons.drag_handle),
              ),
            ),
    );
  }
}
