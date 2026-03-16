import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/library_provider.dart';
import '../providers/audio_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/song_tile.dart';
import '../widgets/album_card.dart';
import '../widgets/artist_card.dart';
import 'now_playing_screen.dart';
import '../utils/app_localization.dart';

class LibraryScreen extends StatefulWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;
  const LibraryScreen({super.key, required this.scaffoldKey});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lang = context.watch<SettingsProvider>().language;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        onRefresh: () => context.read<LibraryProvider>().requestPermissionAndLoad(),
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverAppBar(
              floating: true,
              pinned: true,
              backgroundColor: theme.scaffoldBackgroundColor,
              leading: IconButton(
                icon: const Icon(Icons.menu),
                onPressed: () => widget.scaffoldKey.currentState?.openDrawer(),
              ),
              title: const Text('Audvex'),
              actions: [
                IconButton(
                  tooltip: AppLoc.tr('pick_files', lang),
                  icon: const Icon(Icons.audio_file_outlined),
                  onPressed: () => context.read<LibraryProvider>().pickFiles(),
                ),
                IconButton(
                  tooltip: AppLoc.tr('open_folder', lang),
                  icon: const Icon(Icons.folder_open_outlined),
                  onPressed: () =>
                      context.read<LibraryProvider>().requestPermissionAndLoad(),
                ),
                IconButton(
                  tooltip: AppLoc.tr('sort', lang),
                  icon: const Icon(Icons.sort),
                  onPressed: _showSortDialog,
                ),
              ],
              bottom: TabBar(
                controller: _tabController,
                tabs: [
                  Tab(text: AppLoc.tr('songs', lang).toUpperCase()),
                  Tab(text: AppLoc.tr('albums', lang)),
                  Tab(text: AppLoc.tr('artists', lang)),
                  Tab(text: AppLoc.tr('genres', lang)),
                ],
              ),
            ),
          ],
          body: Consumer<LibraryProvider>(
            builder: (context, library, _) {
              if (library.isLoading) {
                return const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Reading metadata...'),
                    ],
                  ),
                );
              }
  
              if (library.allSongs.isEmpty) {
                return SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: SizedBox(
                    height: MediaQuery.of(context).size.height - 200,
                    child: _buildEmptyState(context, library, lang),
                  ),
                );
              }
  
              return TabBarView(
                controller: _tabController,
                children: [
                  _SongsTab(library: library, lang: lang),
                  _AlbumsTab(library: library),
                  _ArtistsTab(library: library),
                  _GenresTab(library: library),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, LibraryProvider library, String lang) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.library_music_outlined,
                size: 80,
                color: theme.colorScheme.primary.withValues(alpha: 0.4)),
            const SizedBox(height: 24),
            Text(AppLoc.tr('no_music', lang),
                style: theme.textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            const Text(
              'Open a folder or pick individual files\nto add music to your library.',
              style: TextStyle(fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: library.requestPermissionAndLoad,
              icon: const Icon(Icons.folder_open),
              label: Text(AppLoc.tr('scan_library', lang)),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: library.pickFiles,
              icon: const Icon(Icons.audio_file_outlined),
              label: Text(AppLoc.tr('pick_files', lang)),
            ),
          ],
        ),
      ),
    );
  }

  void _showSortDialog() {
    final library = context.read<LibraryProvider>();
    showModalBottomSheet(
      context: context,
      builder: (context) => _SortSheet(library: library),
    );
  }
}

// ── Tabs ─────────────────────────────────────────────────────────

class _SongsTab extends StatelessWidget {
  final LibraryProvider library;
  final String lang;
  const _SongsTab({required this.library, required this.lang});

  @override
  Widget build(BuildContext context) {
    final audio = context.read<AudioProvider>();
    final songs = library.allSongs;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Text('${songs.length} ${AppLoc.tr('songs', lang)}',
                  style: Theme.of(context).textTheme.bodySmall),
              const Spacer(),
              TextButton.icon(
                onPressed: () {
                  if (songs.isNotEmpty) {
                    final shuffled = List.of(songs)..shuffle();
                    audio.playSong(shuffled.first, queue: shuffled);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const NowPlayingScreen()),
                    );
                  }
                },
                icon: const Icon(Icons.shuffle, size: 18),
                label: Text(AppLoc.tr('shuffle_all', lang)),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: songs.length,
            itemExtent: 72, // fixed height avoids layout measurement per item
            addRepaintBoundaries: true,
            itemBuilder: (context, i) => RepaintBoundary(
              child: SongTile(
                song: songs[i],
                onTap: () {
                  audio.playSong(songs[i], queue: songs, index: i);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const NowPlayingScreen()),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AlbumsTab extends StatelessWidget {
  final LibraryProvider library;
  const _AlbumsTab({required this.library});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.8,
      ),
      itemCount: library.albums.length,
      itemBuilder: (context, i) => AlbumCard(album: library.albums[i]),
    );
  }
}

class _ArtistsTab extends StatelessWidget {
  final LibraryProvider library;
  const _ArtistsTab({required this.library});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: library.artists.length,
      itemBuilder: (context, i) =>
          ArtistCard(artist: library.artists[i]),
    );
  }
}

class _GenresTab extends StatelessWidget {
  final LibraryProvider library;
  const _GenresTab({required this.library});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final genres = library.genres;

    if (genres.isEmpty) {
      return const Center(child: Text('No genres found'));
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 2.5,
      ),
      itemCount: genres.length,
      itemBuilder: (context, i) {
        final count = library.getSongsCountByGenre(genres[i]);
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {},
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                colors: [
                  theme.colorScheme.primary.withValues(alpha: 0.7),
                  theme.colorScheme.secondary.withValues(alpha: 0.7),
                ],
              ),
            ),
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(genres[i],
                    style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                Text('$count ${AppLoc.tr('songs', context.watch<SettingsProvider>().language)}',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: Colors.white70)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SortSheet extends StatelessWidget {
  final LibraryProvider library;
  const _SortSheet({required this.library});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Sort by',
              style:
                  TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...SortBy.values.map(
            (sort) => ListTile(
              title: Text(sort.name[0].toUpperCase() + sort.name.substring(1)),
              trailing: library.sortBy == sort
                  ? Icon(library.sortAscending
                      ? Icons.arrow_upward
                      : Icons.arrow_downward)
                  : null,
              onTap: () {
                library.setSortBy(sort);
                Navigator.pop(context);
              },
            ),
          ),
        ],
      ),
    );
  }
}
