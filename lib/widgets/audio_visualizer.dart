import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:provider/provider.dart';
import 'package:just_audio/just_audio.dart';
import '../providers/audio_provider.dart';

class AudioVisualizer extends StatefulWidget {
  final int barCount;
  final double height;
  final Color? color;

  const AudioVisualizer({
    super.key,
    this.barCount = 30,
    this.height = 60,
    this.color,
  });

  @override
  State<AudioVisualizer> createState() => _AudioVisualizerState();
}

class _AudioVisualizerState extends State<AudioVisualizer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final math.Random _random = math.Random();
  late List<double> _heightMultiplier;

  @override
  void initState() {
    super.initState();
    _heightMultiplier = List.generate(widget.barCount, (_) => _random.nextDouble());
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final audio = context.watch<AudioProvider>();

    return StreamBuilder<PlayerState>(
      stream: audio.playerStateStream,
      builder: (context, snapshot) {
        final isPlaying = snapshot.data?.playing ?? false;
        
        if (isPlaying) {
          if (!_controller.isAnimating) _controller.repeat();
        } else {
          if (_controller.isAnimating) _controller.stop();
        }

        return RepaintBoundary(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return CustomPaint(
                size: Size(double.infinity, widget.height),
                painter: _VisualizerPainter(
                  barCount: widget.barCount,
                  color: widget.color ?? Theme.of(context).colorScheme.primary,
                  animationValue: _controller.value,
                  heightMultipliers: _heightMultiplier,
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _VisualizerPainter extends CustomPainter {
  final int barCount;
  final Color color;
  final double animationValue;
  final List<double> heightMultipliers;

  _VisualizerPainter({
    required this.barCount,
    required this.color,
    required this.animationValue,
    required this.heightMultipliers,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final barWidth = (size.width / barCount) * 0.6;
    final spacing = (size.width / barCount) * 0.4;
    
    for (int i = 0; i < barCount; i++) {
        // Create a pseudo-random animation effect based on global animationValue
        final double phase = (i / barCount) * math.pi * 2;
        final double heightScale = (math.sin(animationValue * math.pi * 2 + phase) + 1) / 2;
        final double barHeight = (size.height * 0.2) + (size.height * 0.8 * heightScale * heightMultipliers[i]);
        
        final x = i * (barWidth + spacing) + spacing / 2;
        final y = size.height - barHeight;
        
        final rect = RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, barWidth, barHeight),
            const Radius.circular(4),
        );
        canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _VisualizerPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}
