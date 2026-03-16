import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';
import '../providers/library_provider.dart';
import '../providers/audio_provider.dart';
import '../utils/app_localization.dart';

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
    final lang = settings.language;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => widget.scaffoldKey.currentState?.openDrawer(),
        ),
        title: Text(
          AppLoc.tr('settings', lang),
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        children: [
          // ── APPEARANCE ──
          _SectionHeader(AppLoc.tr('appearance', lang)),
          ListTile(
            leading: const Icon(Icons.dark_mode_outlined),
            title: Text(AppLoc.tr('theme', lang)),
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
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(AppLoc.tr('language', lang)),
            trailing: DropdownButton<String>(
              value: settings.language,
              underline: const SizedBox(),
              items: const [
                DropdownMenuItem(value: 'en', child: Text('English')),
                DropdownMenuItem(value: 'es', child: Text('Español')),
              ],
              onChanged: (v) {
                if (v != null) settings.setLanguage(v);
              },
            ),
          ),

          // ── PLAYBACK ──
          _SectionHeader(AppLoc.tr('playback', lang)),
          SwitchListTile(
            secondary: const Icon(Icons.swap_horiz),
            title: Text(AppLoc.tr('crossfade', lang)),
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
            title: Text(AppLoc.tr('gapless', lang)),
            subtitle: const Text('No silence between tracks'),
            value: settings.gaplessPlayback,
            onChanged: settings.toggleGaplessPlayback,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.volume_up_outlined),
            title: Text(AppLoc.tr('normalization', lang)),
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
          _SectionHeader(AppLoc.tr('show_lyrics', lang)),
          SwitchListTile(
            secondary: const Icon(Icons.lyrics_outlined),
            title: Text(AppLoc.tr('show_lyrics', lang)),
            value: settings.showLyrics,
            onChanged: settings.toggleShowLyrics,
          ),

          // ── LIBRARY ──
          _SectionHeader(AppLoc.tr('library', lang)),
          ListTile(
            leading: const Icon(Icons.sort_by_alpha),
            title: Text(AppLoc.tr('default_sort', lang)),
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
          SwitchListTile(
            secondary: const Icon(Icons.chat),
            title: Text(AppLoc.tr('skip_whatsapp', lang)),
            subtitle: Text(AppLoc.tr('skip_whatsapp_sub', lang)),
            value: settings.skipWhatsApp,
            onChanged: (v) {
              settings.setSkipWhatsApp(v);
              // Proactively prompt for rescan if they toggle this
              library.scanLibrary();
            },
          ),
          ListTile(
            leading: const Icon(Icons.refresh),
            title: Text(AppLoc.tr('rescan', lang)),
            subtitle: Text('${library.totalSongs} ${AppLoc.tr('songs', lang)}'),
            onTap: library.scanLibrary,
          ),
          ListTile(
            leading: library.isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.cloud_download_outlined),
            title: Text(AppLoc.tr('auto_metadata', lang)),
            onTap: library.isLoading
                ? null
                : () async {
                    await library.autoFetchMissingMetadata();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text(AppLoc.tr('metadata_complete', lang))),
                      );
                    }
                  },
          ),

          // ── SPOTIFY (DOWNLOAD) ──
          const Divider(),
          _SectionHeader('Spotify (Download)'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Necesario para resolver enlaces de Spotify',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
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
              ],
            ),
          ),

          // ── DEEZER (HQ DOWNLOAD) ──
          const Divider(),
          _SectionHeader('Deezer (HQ Download)'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Necesario para descargas Hi-Res Originales',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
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
              ],
            ),
          ),

          const Divider(),
          // ── ABOUT ──
          _SectionHeader(AppLoc.tr('about', lang)),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(AppLoc.tr('version', lang)),
            trailing: const Text('1.0.0'),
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
