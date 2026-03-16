import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../models/song_model.dart';
import 'album_art_widget.dart';

class CanvasCover extends StatefulWidget {
  final SongModel song;

  const CanvasCover({super.key, required this.song});

  @override
  State<CanvasCover> createState() => _CanvasCoverState();
}

class _CanvasCoverState extends State<CanvasCover> {
  VideoPlayerController? _controller;
  bool _isVideoValid = false;

  @override
  void initState() {
    super.initState();
    _checkAndInitVideo();
  }

  @override
  void didUpdateWidget(CanvasCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.song.id != widget.song.id) {
      _disposeVideo();
      _checkAndInitVideo();
    }
  }

  void _disposeVideo() {
    _controller?.dispose();
    _controller = null;
    _isVideoValid = false;
  }

  Future<void> _checkAndInitVideo() async {
    // Attempt to locate an .mp4 file alongside the audio file 
    // named specifically for the song to act as a Spotify-like canvas.
    if (widget.song.filePath.startsWith('http')) return; // Remote not supported for local canvas in this basic version
    
    final audioFile = File(widget.song.filePath);
    final directory = audioFile.parent;
    final nameWithoutExt = audioFile.path.split('/').last.split('.').first;
    
    final mp4Path = '${directory.path}/$nameWithoutExt.mp4';
    final videoFile = File(mp4Path);

    if (await videoFile.exists()) {
      _controller = VideoPlayerController.file(videoFile)
        ..setLooping(true)
        ..setVolume(0.0);
        
      try {
        await _controller!.initialize();
        if (mounted) {
          setState(() {
            _isVideoValid = true;
          });
          _controller!.play();
        }
      } catch (e) {
        debugPrint('Error loading canvas video: $e');
      }
    }
  }

  @override
  void dispose() {
    _disposeVideo();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isVideoValid && _controller != null) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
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
          child: SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: _controller!.value.size.width,
                height: _controller!.value.size.height,
                child: VideoPlayer(_controller!),
              ),
            ),
          ),
        ),
      );
    }
    
    // Fallback to regular album art
    return LargeAlbumArt(song: widget.song);
  }
}
