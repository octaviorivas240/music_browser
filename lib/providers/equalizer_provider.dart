import 'package:flutter/material.dart';

class EqPreset {
  final String name;
  final List<double> bands; // dB values for each band

  const EqPreset({required this.name, required this.bands});
}

class EqualizerProvider extends ChangeNotifier {
  bool _enabled = false;
  int _currentPresetIndex = 0;
  List<double> _customBands = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0];

  // Standard 10-band EQ frequencies
  static const List<String> frequencies = [
    '31Hz', '62Hz', '125Hz', '250Hz', '500Hz',
    '1kHz', '2kHz', '4kHz', '8kHz', '16kHz'
  ];

  static const List<EqPreset> presets = [
    EqPreset(name: 'Flat', bands: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
    EqPreset(name: 'Bass Boost', bands: [6, 5, 4, 2, 0, 0, 0, 0, 0, 0]),
    EqPreset(name: 'Treble Boost', bands: [0, 0, 0, 0, 0, 2, 3, 4, 5, 6]),
    EqPreset(name: 'Rock', bands: [4, 3, -1, -2, 0, 2, 3, 3, 3, 2]),
    EqPreset(name: 'Pop', bands: [-1, 2, 4, 4, 1, -1, -1, 1, 2, 2]),
    EqPreset(name: 'Jazz', bands: [3, 2, 1, 2, -1, -1, 0, 1, 2, 3]),
    EqPreset(name: 'Classical', bands: [4, 3, 2, 2, -1, -1, 0, 2, 3, 4]),
    EqPreset(name: 'Hip-Hop', bands: [5, 4, 1, 3, -1, -1, 1, -1, 2, 2]),
    EqPreset(name: 'Electronic', bands: [4, 3, 1, 0, -1, 2, 1, 1, 3, 4]),
    EqPreset(name: 'Vocal', bands: [-2, -2, 0, 3, 4, 4, 3, 2, 1, 0]),
    EqPreset(name: 'Custom', bands: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
  ];

  bool get enabled => _enabled;
  int get currentPresetIndex => _currentPresetIndex;
  List<double> get bands =>
      _currentPresetIndex == presets.length - 1
          ? _customBands
          : List.from(presets[_currentPresetIndex].bands);
  EqPreset get currentPreset => presets[_currentPresetIndex];

  void toggleEqualizer(bool value) {
    _enabled = value;
    notifyListeners();
  }

  void setPreset(int index) {
    _currentPresetIndex = index;
    notifyListeners();
  }

  void setBand(int bandIndex, double value) {
    if (_currentPresetIndex != presets.length - 1) {
      // Switch to custom when manually adjusting
      _customBands = List.from(bands);
      _currentPresetIndex = presets.length - 1;
    }
    _customBands[bandIndex] = value.clamp(-12.0, 12.0);
    notifyListeners();
  }

  void resetBands() {
    _customBands = List.filled(10, 0.0);
    _currentPresetIndex = 0;
    notifyListeners();
  }
}
