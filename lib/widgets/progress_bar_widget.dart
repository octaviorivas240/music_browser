import 'package:flutter/material.dart';
import '../providers/audio_provider.dart';

class ProgressBarWidget extends StatelessWidget {
  final AudioProvider audio;

  const ProgressBarWidget({super.key, required this.audio});

  String _format(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return StreamBuilder<PositionData>(
      stream: audio.positionDataStream,
      builder: (context, snapshot) {
        final data = snapshot.data ??
            PositionData(Duration.zero, Duration.zero, Duration.zero);
        final position = data.position;
        final duration = data.duration;
        final buffered = data.bufferedPosition;

        final progress = duration.inMilliseconds > 0
            ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
            : 0.0;

        final bufferedProgress = duration.inMilliseconds > 0
            ? (buffered.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
            : 0.0;

        return Column(
          children: [
            // Custom slider with buffered indicator
            SizedBox(
              height: 20,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  // Background track
                  Container(
                    height: 3,
                    decoration: BoxDecoration(
                      color: Colors.white12,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  // Buffered progress
                  FractionallySizedBox(
                    widthFactor: bufferedProgress,
                    child: Container(
                      height: 3,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  // Playback progress
                  FractionallySizedBox(
                    widthFactor: progress,
                    child: Container(
                      height: 3,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            theme.colorScheme.primary,
                            theme.colorScheme.secondary,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  // Invisible slider for interaction
                  Positioned.fill(
                    child: Slider(
                      value: progress,
                      onChanged: (v) {
                        final seekTo =
                            Duration(milliseconds: (v * duration.inMilliseconds).toInt());
                        audio.seekTo(seekTo);
                      },
                      activeColor: Colors.transparent,
                      inactiveColor: Colors.transparent,
                      thumbColor: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            // Time labels
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_format(position),
                    style: theme.textTheme.bodySmall),
                Text(_format(duration),
                    style: theme.textTheme.bodySmall),
              ],
            ),
          ],
        );
      },
    );
  }
}
