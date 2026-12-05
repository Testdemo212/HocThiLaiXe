import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';


import 'core/brand.dart';
import 'core/layout.dart';
import 'core/theme/glass_theme.dart';
import 'features/home/screens/home_screen.dart';
import 'features/practice/data/study_store.dart';
import 'features/practice/screens/practice_hub_screen.dart';
import 'features/profile/screens/profile_screen.dart';
import 'features/sync/progress_sync.dart';
import 'features/utilities/screens/utilities_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Smoother drags and scrolls: touch events are resampled to the frame times
  // of the display (matters on 90/120 Hz screens).
  WidgetsBinding.instance.resamplingEnabled = true;

  // Draw behind the status and navigation bars so every screen shape is used.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarContrastEnforced: false,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  // Firebase reads its settings from android/app/google-services.json. If it
  // cannot start, the app still opens: lessons and practice work offline and
  // only the account features report that sign-in is not ready.
  try {
    await Firebase.initializeApp();
    // Crash reports (Firebase Crashlytics): only from release builds, so
    // testing on a debug build never fills the dashboard.
    final crashlytics = FirebaseCrashlytics.instance;
    await crashlytics.setCrashlyticsCollectionEnabled(const bool.fromEnvironment('dart.vm.product'));
    FlutterError.onError = crashlytics.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      crashlytics.recordError(error, stack, fatal: true);
      return true;
    };
  } catch (_) {}

  final store = await StudyStore.open();
  // Backs progress up to the learner's account once they sign in.
  ProgressSync.start(store);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: Brand.fullName,
      debugShowCheckedModeBanner: false,
      theme: GlassTheme.darkTheme,
      builder: appShellBuilder,
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  late final List<Widget> _screens = <Widget>[
    const HomeScreen(),
    const PracticeHubScreen(),
    const ProfileScreen(),
    const UtilitiesScreen(),
  ];

  void _selectDestination(int index) {
    if (index < 0 || index >= _screens.length || index == _index) return;
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: GlassColors.bgGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IndexedStack(index: _index, children: _screens),
        bottomNavigationBar: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: NavigationBar(
              backgroundColor: Colors.black.withValues(alpha: 0.3),
              indicatorColor: GlassColors.primary.withValues(alpha: 0.3),
              selectedIndex: _index,
              onDestinationSelected: _selectDestination,
              destinations: const [
                NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Trang chủ'),
                NavigationDestination(icon: Icon(Icons.edit_note_rounded), label: 'Ôn luyện'),
                NavigationDestination(icon: Icon(Icons.person_rounded), label: 'Cá nhân'),
                NavigationDestination(icon: Icon(Icons.apps_rounded), label: 'Tiện ích'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
