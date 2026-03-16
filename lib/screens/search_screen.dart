import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/library_provider.dart';
import '../providers/audio_provider.dart';
import '../models/song_model.dart';
import '../widgets/song_tile.dart';
import 'now_playing_screen.dart';

class SearchScreen extends StatefulWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;
  const SearchScreen({super.key, required this.scaffoldKey});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  String _query = '';
  Timer? _debounce;

  @override
  void dispose() {
    _controller.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final library = context.watch<LibraryProvider>();
    final audio = context.read<AudioProvider>();
    final List<SongModel> results = _query.isEmpty ? [] : library.searchSongs(_query);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => widget.scaffoldKey.currentState?.openDrawer(),
        ),
        title: TextField(
          controller: _controller,
          autofocus: false,
          decoration: InputDecoration(
            hintText: 'Search songs, artists, albums...',
            border: InputBorder.none,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _controller.clear();
                      setState(() => _query = '');
                    },
                  )
                : null,
          ),
          onChanged: (v) {
            _debounce?.cancel();
            _debounce = Timer(const Duration(milliseconds: 280), () {
              if (mounted) setState(() => _query = v);
            });
          },
        ),
      ),
      body: _query.isEmpty
          ? _buildRecentSearches(context, audio)
          : results.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.search_off, size: 64,
                          color: Colors.white24),
                      const SizedBox(height: 16),
                      Text('No results for "$_query"',
                          style: theme.textTheme.bodyLarge),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: results.length,
                  itemBuilder: (context, i) => SongTile(
                    song: results[i],
                    onTap: () {
                      audio.playSong(results[i], queue: results, index: i);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const NowPlayingScreen()),
                      );
                    },
                  ),
                ),
    );
  }

  Widget _buildRecentSearches(BuildContext context, AudioProvider audio) {
    final recentSongs = audio.getRecentlyPlayed();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (recentSongs.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('Recently Played',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold)),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: recentSongs.length,
              itemBuilder: (context, i) => SongTile(
                song: recentSongs[i],
                onTap: () {
                  audio.playSong(recentSongs[i]);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const NowPlayingScreen()),
                  );
                },
              ),
            ),
          ),
        ] else
          const Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.search, size: 80, color: Colors.white24),
                  SizedBox(height: 16),
                  Text('Search your music library',
                      style: TextStyle(color: Colors.white38)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
