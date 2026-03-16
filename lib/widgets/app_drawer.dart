import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/audio_provider.dart';
import '../providers/download_provider.dart';
import '../providers/library_provider.dart';
import '../providers/settings_provider.dart';
import '../screens/equalizer_screen.dart';
import '../screens/stats_screen.dart';
import '../utils/app_localization.dart';

class AppDrawer extends StatelessWidget {
  final int currentIndex;
  final Function(int) onNavigate;

  const AppDrawer({
    super.key,
    required this.currentIndex,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<SettingsProvider>();
    final lang = settings.language;

    return Drawer(
      backgroundColor: theme.scaffoldBackgroundColor,
      child: Column(
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  theme.colorScheme.primary,
                  theme.colorScheme.secondary,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                  child: const Icon(
                    Icons.library_music_rounded,
                    size: 40,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 16),
                const Text(
                  'Audvex',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _DrawerItem(
                  icon: Icons.library_music_outlined,
                  activeIcon: Icons.library_music,
                  title: AppLoc.tr('library', lang),
                  isSelected: currentIndex == 0,
                  onTap: () => _handleNavigation(context, 0),
                ),
                _DrawerItem(
                  icon: Icons.search_outlined,
                  activeIcon: Icons.search,
                  title: AppLoc.tr('search', lang),
                  isSelected: currentIndex == 1,
                  onTap: () => _handleNavigation(context, 1),
                ),
                _DrawerItem(
                  icon: Icons.queue_music_outlined,
                  activeIcon: Icons.queue_music,
                  title: AppLoc.tr('playlists', lang),
                  isSelected: currentIndex == 2,
                  onTap: () => _handleNavigation(context, 2),
                ),
                const Divider(),
                _DrawerItem(
                  icon: Icons.equalizer_outlined,
                  activeIcon: Icons.equalizer,
                  title: 'Equalizer',
                  isSelected: false,
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const EqualizerScreen()),
                    );
                  },
                ),
                _DrawerItem(
                  icon: Icons.timer_outlined,
                  activeIcon: Icons.timer,
                  title: 'Sleep Timer',
                  isSelected: false,
                  onTap: () {
                    Navigator.pop(context);
                    _showSleepTimerDialog(context, context.read<AudioProvider>(), lang);
                  },
                ),
                Consumer<DownloadProvider>(
                  builder: (context, dl, _) => _DrawerItem(
                    icon: Icons.download_for_offline_outlined,
                    activeIcon: Icons.download_for_offline,
                    title: AppLoc.tr('downloads', lang),
                    isSelected: currentIndex == 3,
                    trailing: dl.active.isNotEmpty
                        ? Badge(label: Text('${dl.active.length}'))
                        : null,
                    onTap: () => _handleNavigation(context, 3),
                  ),
                ),
                _DrawerItem(
                  icon: Icons.bar_chart_outlined,
                  activeIcon: Icons.bar_chart,
                  title: 'Statistics',
                  isSelected: false,
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const StatsScreen()),
                    );
                  },
                ),
                _DrawerItem(
                  icon: Icons.sync,
                  activeIcon: Icons.sync,
                  title: AppLoc.tr('scan_library', lang),
                  isSelected: false,
                  onTap: () {
                    Navigator.pop(context);
                    context.read<LibraryProvider>().requestPermissionAndLoad();
                  },
                ),
                const Divider(),
                _DrawerItem(
                  icon: Icons.settings_outlined,
                  activeIcon: Icons.settings,
                  title: AppLoc.tr('settings', lang),
                  isSelected: currentIndex == 4,
                  onTap: () => _handleNavigation(context, 4),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              '${AppLoc.tr('version', lang)} 1.0.0',
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  void _handleNavigation(BuildContext context, int index) {
    Navigator.pop(context); // Close the drawer
    if (currentIndex != index) {
      onNavigate(index);
    }
  }

  void _showSleepTimerDialog(BuildContext context, AudioProvider audio, String lang) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Sleep Timer',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            if (audio.sleepTimer != null) ...[
              ListTile(
                leading: const Icon(Icons.timer_off),
                title: const Text('Cancel Timer'),
                onTap: () {
                  audio.cancelSleepTimer();
                  Navigator.pop(context);
                },
              ),
              const Divider(),
            ],
            ...[5, 10, 15, 20, 30, 45, 60].map(
              (minutes) => ListTile(
                leading: const Icon(Icons.timer),
                title: Text('$minutes minutes'),
                onTap: () {
                  audio.setSleepTimer(Duration(minutes: minutes));
                  Navigator.pop(context);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String title;
  final bool isSelected;
  final Widget? trailing;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.icon,
    required this.activeIcon,
    required this.title,
    required this.isSelected,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      leading: Icon(
        isSelected ? activeIcon : icon,
        color: isSelected ? theme.colorScheme.primary : theme.iconTheme.color,
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? theme.colorScheme.primary : theme.textTheme.bodyLarge?.color,
        ),
      ),
      trailing: trailing,
      selected: isSelected,
      selectedTileColor: theme.colorScheme.primary.withValues(alpha: 0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      onTap: onTap,
    );
  }
}
