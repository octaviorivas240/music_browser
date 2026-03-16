import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';
import '../providers/library_provider.dart';
import '../providers/audio_provider.dart';

class SettingsScreen extends StatefulWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;
  const SettingsScreen({super.key, required this.scaffoldKey});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _spotifyClientIdController;
  late TextEditingController _spotifyClientSecretController;
  late TextEditingController _deezerArlController;

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsProvider>();
    _spotifyClientIdController =
        TextEditingController(text: settings.spotifyClientId);
    _spotifyClientSecretController =
        TextEditingController(text: settings.spotifyClientSecret);
    _deezerArlController = TextEditingController(text: settings.deezerArl);
  }

  @override
  void dispose() {
    _spotifyClientIdController.dispose();
    _spotifyClientSecretController.dispose();
    _deezerArlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final library = context.read<LibraryProvider>();
    final audio = context.read<AudioProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => widget.scaffoldKey.currentState?.openDrawer(),
        ),
        title: const Text(
          'Settings',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        children: [
          // ── APPEARANCE ──
          const _SectionHeader('Appearance'),
          ListTile(
            leading: const Icon(Icons.dark_mode_outlined),
            title: const Text('Theme'),
            trailing: DropdownButton<ThemeMode>(
              value: settings.themeMode,
              underline: const SizedBox(),
              items: const [
                DropdownMenuItem(
                    value: ThemeMode.system, child: Text('System')),
                DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark')),
                DropdownMenuItem(value: ThemeMode.light, child: Text('Light')),
              ],
              onChanged: (v) {
                if (v != null) settings.setThemeMode(v);
              },
            ),
          ),

          // ── PLAYBACK ──
          const _SectionHeader('Playback'),
          SwitchListTile(
            secondary: const Icon(Icons.swap_horiz),
            title: const Text('Crossfade'),
            subtitle: const Text('Smooth transition between songs'),
            value: settings.crossfadeEnabled,
            onChanged: settings.toggleCrossfade,
          ),
          if (settings.crossfadeEnabled)
            ListTile(
              leading: const SizedBox(width: 40),
              title: const Text('Crossfade Duration'),
              subtitle: Slider(
                value: settings.crossfadeDuration,
                min: 1,
                max: 10,
                divisions: 9,
                label: '${settings.crossfadeDuration.toStringAsFixed(0)}s',
                onChanged: settings.setCrossfadeDuration,
              ),
              trailing:
                  Text('${settings.crossfadeDuration.toStringAsFixed(0)}s'),
            ),
          SwitchListTile(
            secondary: const Icon(Icons.blur_off),
            title: const Text('Gapless Playback'),
            subtitle: const Text('No silence between tracks'),
            value: settings.gaplessPlayback,
            onChanged: settings.toggleGaplessPlayback,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.volume_up_outlined),
            title: const Text('Volume Normalization'),
            subtitle: const Text('Keep consistent volume across songs'),
            value: settings.normalizeVolume,
            onChanged: settings.toggleNormalizeVolume,
          ),

          // Volume Control
          ListTile(
            leading: const Icon(Icons.volume_down),
            title: const Text('Volume'),
            subtitle: StatefulBuilder(
              builder: (context, setState) => Slider(
                value: audio.volume,
                onChanged: (v) {
                  audio.setVolume(v);
                  setState(() {});
                },
              ),
            ),
            trailing: StatefulBuilder(
              builder: (context, _) => Text('${(audio.volume * 100).toInt()}%'),
            ),
          ),

          // ── LYRICS ──
          const _SectionHeader('Lyrics'),
          SwitchListTile(
            secondary: const Icon(Icons.lyrics_outlined),
            title: const Text('Show Lyrics'),
            value: settings.showLyrics,
            onChanged: settings.toggleShowLyrics,
          ),

          // ── LIBRARY ──
          const _SectionHeader('Library'),
          ListTile(
            leading: const Icon(Icons.sort_by_alpha),
            title: const Text('Default Sort'),
            trailing: DropdownButton<String>(
              value: settings.defaultSort,
              underline: const SizedBox(),
              items: const [
                DropdownMenuItem(value: 'title', child: Text('Title')),
                DropdownMenuItem(value: 'artist', child: Text('Artist')),
                DropdownMenuItem(value: 'album', child: Text('Album')),
                DropdownMenuItem(value: 'duration', child: Text('Duration')),
              ],
              onChanged: (v) {
                if (v != null) settings.setDefaultSort(v);
              },
            ),
          ),
          ListTile(
            leading: const Icon(Icons.refresh),
            title: const Text('Rescan Library'),
            subtitle: Text('${library.totalSongs} songs found'),
            onTap: library.scanLibrary,
          ),
          ListTile(
            leading: library.isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.cloud_download_outlined),
            title: const Text('Auto-Download Missing Info'),
            subtitle: const Text('Fetch missing cover arts and lyrics'),
            onTap: library.isLoading
                ? null
                : () async {
                    await library.autoFetchMissingMetadata();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Metadata download complete.')),
                      );
                    }
                  },
          ),

          // ── SPOTIFY (DOWNLOAD) ──
          const Divider(),
          const _SectionHeader('Spotify (Download)'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Necesario para resolver enlaces de Spotify',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: Colors.white54),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _spotifyClientIdController,
                  decoration: InputDecoration(
                    labelText: 'Client ID',
                    hintText: 'Tu Spotify Client ID',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onChanged: (v) => settings.setSpotifyClientId(v),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _spotifyClientSecretController,
                  decoration: InputDecoration(
                    labelText: 'Client Secret',
                    hintText: 'Tu Spotify Client Secret',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  obscureText: true,
                  onChanged: (v) => settings.setSpotifyClientSecret(v),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text(
                              'Obtén tus credenciales en developer.spotify.com')),
                    );
                  },
                  icon: const Icon(Icons.info_outline, size: 16),
                  label: const Text('¿Cómo obtener estas credenciales?',
                      style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),

          // ── DEEZER (HQ DOWNLOAD) ──
          const Divider(),
          const _SectionHeader('Deezer (HQ Download)'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Necesario para descargas Hi-Res Originales',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: Colors.white54),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _deezerArlController,
                  decoration: InputDecoration(
                    labelText: 'ARL Cookie',
                    hintText: 'Pega aquí tu Deezer ARL',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onChanged: (v) => settings.setDeezerArl(v),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text(
                              'Inicia sesión en deezer.com desde el PC, abre DevTools(F12) > Application > Cookies, y copia el valor de "arl"')),
                    );
                  },
                  icon: const Icon(Icons.info_outline, size: 16),
                  label: const Text('¿Dónde saco esto?',
                      style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),

          const Divider(),
          // ── ABOUT ──
          const _SectionHeader('About'),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Version'),
            trailing: Text('1.0.0'),
          ),
          const ListTile(
            leading: Icon(Icons.music_note),
            title: Text(' Audivex'),
            subtitle: Text('A full-featured music player'),
          ),

          const SizedBox(height: 80),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 32, 20, 12),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w900,
          letterSpacing: 2.0,
          color: Color(0xFF9FA8DA), // Light purple/lavender
        ),
      ),
    );
  }
}
