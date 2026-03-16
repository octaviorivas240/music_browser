import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/song_model.dart';

// Global image cache to avoid re-decoding the same file image
final Map<String, ImageProvider> _imageProviderCache = {};

ImageProvider? _getCachedProvider(String path) {
  if (_imageProviderCache.containsKey(path)) return _imageProviderCache[path];
  if (path.startsWith('http')) {
    final p = CachedNetworkImageProvider(path);
    _imageProviderCache[path] = p;
    return p;
  }
  final file = File(path);
  if (file.existsSync()) {
    final p = FileImage(file);
    _imageProviderCache[path] = p;
    return p;
  }
  return null;
}

class AlbumArtWidget extends StatelessWidget {
  final SongModel song;
  final double? size;
  final bool large;

  const AlbumArtWidget({
    super.key,
    required this.song,
    this.size,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final artPath = song.albumArt;

    if (artPath == null) return _Placeholder(size: size, large: large, theme: theme);

    final provider = _getCachedProvider(artPath);
    if (provider == null) return _Placeholder(size: size, large: large, theme: theme);

    // Performance optimization: resize image at decode time to save RAM
    // If size is null, we assume a standard thumbnail size of 150
    final double effectiveSize = size ?? (large ? 500 : 150);
    final int cacheSize = (effectiveSize * MediaQuery.of(context).devicePixelRatio).round();
    final imageProvider = ResizeImage(provider, width: cacheSize);

    return Image(
      image: imageProvider,
      width: size,
      height: size,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      frameBuilder: (context, child, frame, wasSynchronous) {
        if (wasSynchronous || frame != null) return child;
        return _Placeholder(size: size, large: large, theme: theme);
      },
      errorBuilder: (_, __, ___) => _Placeholder(size: size, large: large, theme: theme),
    );
  }
}

class _Placeholder extends StatelessWidget {
  final double? size;
  final bool large;
  final ThemeData theme;
  const _Placeholder({this.size, required this.large, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary.withValues(alpha: 0.6),
            theme.colorScheme.secondary.withValues(alpha: 0.6),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Icon(
        Icons.music_note,
        color: Colors.white.withValues(alpha: 0.7),
        size: large ? 80 : (size != null ? size! * 0.5 : 26),
      ),
    );
  }
}

// Large version used in NowPlayingScreen
class LargeAlbumArt extends StatelessWidget {
  final SongModel song;

  const LargeAlbumArt({super.key, required this.song});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size.width - 64;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: AlbumArtWidget(song: song, large: true, size: size),
      ),
    );
  }
}
