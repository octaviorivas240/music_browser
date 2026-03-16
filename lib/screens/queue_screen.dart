import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/audio_provider.dart';
import '../widgets/song_tile.dart';

class QueueScreen extends StatelessWidget {
  const QueueScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final audio = context.watch<AudioProvider>();
    final queue = audio.queue;
    final currentIndex = audio.currentIndex;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Queue'),
        actions: [
          TextButton(
            onPressed: audio.clearQueue,
            child: const Text('Clear'),
          ),
        ],
      ),
      body: queue.isEmpty
          ? const Center(child: Text('Queue is empty'))
          : ReorderableListView.builder(
              itemCount: queue.length,
              onReorder: audio.reorderQueue,
              itemBuilder: (context, i) {
                final song = queue[i];
                final isCurrent = i == currentIndex;
                return SongTile(
                  key: Key('${song.id}_$i'),
                  song: song,
                  isPlaying: isCurrent,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!isCurrent)
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline,
                              size: 20),
                          onPressed: () => audio.removeFromQueue(i),
                        ),
                      const Icon(Icons.drag_handle),
                    ],
                  ),
                  onTap: () => audio.seekToIndex(i),
                );
              },
            ),
    );
  }
}
