import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:home_widget/home_widget.dart';

import 'theme/app_theme.dart';
import 'providers/audio_provider.dart';
import 'providers/library_provider.dart';
import 'providers/playlist_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/equalizer_provider.dart';
import 'providers/download_provider.dart';
import 'screens/splash_screen.dart';
import 'models/song_model.dart';
import 'models/playlist_model.dart';

@pragma('vm:entry-point')
Future<void> backgroundCallback(Uri? uri) async {
  if (uri?.host == 'play_pause') {
    // Requires a BackgroundService or complex isolate connection to toggle AudioProvider
    // Using simple approach: this just wakes up the app intent
  } else if (uri?.host == 'next') {
  } else if (uri?.host == 'previous') {
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize background audio
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.musicplayer.channel.audio',
    androidNotificationChannelName: 'Music Playback',
    androidNotificationOngoing: true,
    androidStopForegroundOnPause: true,
  );

  // Initialize Home Widget
  HomeWidget.registerBackgroundCallback(backgroundCallback);

  // Initialize Hive
  await Hive.initFlutter();
  Hive.registerAdapter(SongModelAdapter());
  Hive.registerAdapter(PlaylistModelAdapter());
  await Hive.openBox<SongModel>('favorites');
  await Hive.openBox<SongModel>('recentlyPlayed');
  await Hive.openBox<PlaylistModel>('playlists');
  await Hive.openBox('settings');
  await Hive.openBox('metadata_cache'); // Custom metadata cache

  // System UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider(create: (_) => DownloadProvider()),
        ChangeNotifierProxyProvider<DownloadProvider, LibraryProvider>(
          create: (_) => LibraryProvider(),
          update: (_, download, library) => library!..updateDownloadProvider(download),
        ),
        ChangeNotifierProvider(create: (_) => PlaylistProvider()),
        ChangeNotifierProvider(create: (_) => EqualizerProvider()),
        ChangeNotifierProxyProvider2<LibraryProvider, EqualizerProvider, AudioProvider>(
          create: (context) => AudioProvider(),
          update: (context, library, equalizer, audio) => audio!
            ..updateLibrary(library)
            ..updateEqualizer(equalizer),
        ),
      ],
      child: const MusicPlayerApp(),
    ),
  );
}

class MusicPlayerApp extends StatelessWidget {
  const MusicPlayerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<SettingsProvider>(
      builder: (context, settings, _) {
        return MaterialApp(
          title: 'Audvex',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: settings.themeMode,
          home: const SplashScreen(),
        );
      },
    );
  }
}
