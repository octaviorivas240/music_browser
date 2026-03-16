import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/audio_provider.dart';
import '../providers/library_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/app_localization.dart';
import 'library_screen.dart';
import 'search_screen.dart';
import 'playlists_screen.dart';
import 'settings_screen.dart';
import 'download_screen.dart';
import '../widgets/app_drawer.dart';
import '../widgets/mini_player.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  int _currentTab = 0;
  final List<int> _navHistory = [];
  DateTime? _lastPressedAt;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late final List<Widget> _tabs = [
    LibraryScreen(scaffoldKey: _scaffoldKey),
    SearchScreen(scaffoldKey: _scaffoldKey),
    PlaylistsScreen(scaffoldKey: _scaffoldKey),
    const DownloadScreen(),
    SettingsScreen(scaffoldKey: _scaffoldKey),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final library = context.read<LibraryProvider>();
      if (library.allSongs.isEmpty && !library.isLoading) {
        library.requestPermissionAndLoad();
      }
    });
  }

  void _onTabSelected(int index) {
    if (_currentTab == index) return;
    setState(() {
      _navHistory.add(_currentTab);
      _currentTab = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<SettingsProvider>().language;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        // 1. Handle Navigation History
        if (_navHistory.isNotEmpty) {
          setState(() {
            _currentTab = _navHistory.removeLast();
          });
          return;
        }

        // 2. Double tap to exit logic
        final now = DateTime.now();
        final backButtonHasNotBeenPressedOrSnackBarHasClosed =
            _lastPressedAt == null ||
                now.difference(_lastPressedAt!) > const Duration(seconds: 2);

        if (backButtonHasNotBeenPressedOrSnackBarHasClosed) {
          _lastPressedAt = now;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLoc.tr('exit_press_again', lang)),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }

        // Allow pop
        SystemNavigator.pop();
      },
      child: Scaffold(
        key: _scaffoldKey,
        drawer: AppDrawer(
          currentIndex: _currentTab,
          onNavigate: _onTabSelected,
        ),
        body: Stack(
          children: [
            // Main content
            _tabs[_currentTab],
  
            // Mini Player (Adjusted to true bottom since bar is gone)
            if (context.watch<AudioProvider>().currentSong != null)
              const Positioned(
                bottom: 8,
                left: 4,
                right: 4,
                child: MiniPlayer(),
              ),
          ],
        ),
      ),
    );
  }
}

// Placeholder for panel controller
class PanelController {
  bool isOpen = false;

  void open() => isOpen = true;
  void close() => isOpen = false;
  void toggle() => isOpen = !isOpen;
}
