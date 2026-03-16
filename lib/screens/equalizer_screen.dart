import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/equalizer_provider.dart';

class EqualizerScreen extends StatelessWidget {
  const EqualizerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final eq = context.watch<EqualizerProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Equalizer'),
        actions: [
          Switch(
            value: eq.enabled,
            onChanged: eq.toggleEqualizer,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Preset selector
          SizedBox(
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: EqualizerProvider.presets.length,
              itemBuilder: (context, i) {
                final preset = EqualizerProvider.presets[i];
                final isSelected = eq.currentPresetIndex == i;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(preset.name),
                    selected: isSelected,
                    onSelected: (_) => eq.setPreset(i),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 24),

          // EQ Bands
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: List.generate(
                  EqualizerProvider.frequencies.length,
                  (i) => Expanded(
                    child: _BandSlider(
                      frequency: EqualizerProvider.frequencies[i],
                      value: eq.bands[i],
                      enabled: eq.enabled,
                      onChanged: (v) => eq.setBand(i, v),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Reset button
          Padding(
            padding: const EdgeInsets.all(16),
            child: OutlinedButton.icon(
              onPressed: eq.resetBands,
              icon: const Icon(Icons.restore),
              label: const Text('Reset to Flat'),
            ),
          ),
        ],
      ),
    );
  }
}

class _BandSlider extends StatelessWidget {
  final String frequency;
  final double value;
  final bool enabled;
  final ValueChanged<double> onChanged;

  const _BandSlider({
    required this.frequency,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = enabled
        ? theme.colorScheme.primary
        : theme.colorScheme.primary.withValues(alpha: 0.3);

    return Column(
      children: [
        Text(
          value > 0 ? '+${value.toStringAsFixed(0)}' : value.toStringAsFixed(0),
          style: TextStyle(
            fontSize: 10,
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: RotatedBox(
            quarterTurns: 3,
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                thumbColor: color,
                activeTrackColor: color,
                inactiveTrackColor: color.withValues(alpha: 0.2),
                trackHeight: 3,
                thumbShape:
                    const RoundSliderThumbShape(enabledThumbRadius: 6),
              ),
              child: Slider(
                value: value,
                min: -12,
                max: 12,
                onChanged: enabled ? onChanged : null,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          frequency,
          style: const TextStyle(fontSize: 9),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
