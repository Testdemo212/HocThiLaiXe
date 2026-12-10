import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/brand.dart';
import 'core/layout.dart';
import 'core/theme/glass_theme.dart';
import 'core/security/app_integrity.dart';
import 'data/offline_bank.dart';
import 'features/commerce/pro_service.dart';
import 'features/content/remote_content.dart';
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
    await AppIntegrity.check();
    await Firebase.initializeApp();
    try {
      // App Check: Firebase only serves genuine copies of this app (Play
      // Integrity on Android, DeviceCheck on iOS) once enforcement is turned on
      // in the Firebase console. Until then it only reports.
      await FirebaseAppCheck.instance.activate(
        androidProvider: kReleaseMode ? AndroidProvider.playIntegrity : AndroidProvider.debug,
        appleProvider: kReleaseMode ? AppleProvider.deviceCheck : AppleProvider.debug,
      );
    } catch (_) {
      // Never block the app on App Check.
    }
    // Crash reports (Firebase Crashlytics): only from release builds, so
    // testing on a debug build never fills the dashboard.
    final crashlytics = FirebaseCrashlytics.instance;
    await crashlytics.setCrashlyticsCollectionEnabled(const bool.fromEnvironment('dart.vm.product'));
    // Which copy reports: unofficial (re-signed) copies and the store that
    // installed the app, to watch for cracked builds.
    await crashlytics.setCustomKey('official_build', AppIntegrity.isOfficial);
    await crashlytics.setCustomKey('installer', AppIntegrity.installer ?? 'file');
    FlutterError.onError = crashlytics.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      crashlytics.recordError(error, stack, fatal: true);
      return true;
    };
  } catch (_) {}

  await _forgetSignInAfterReinstallOnIOS();

  // Admin updates: questions apply from the cached copy at bank load, the
  // newest copy is fetched in the background for the next start.
  OfflineBank.postLoad = (bank) async => applyPatches(bank, (await ContentService.cached()).questions);
  await ContentService.instance.loadCached();
  unawaited(ContentService.instance.refresh());

  final store = await StudyStore.open();
  ProService.instance.start(store);
  // Backs progress up to the learner's account once they sign in.
  ProgressSync.start(store);

  runApp(const MyApp());
}

/// Uninstalling the app must wipe the learner's data on the device. Android
/// does that by itself (allowBackup=false), and on iOS the app's own files and
/// settings go too, but iOS keeps the Keychain, where Firebase stores the
/// signed-in account. Without this, reinstalling on an iPhone would silently
/// sign the old account back in. A settings flag disappears on uninstall, so a
/// missing flag means a fresh install: sign out once, then set the flag.
Future<void> _forgetSignInAfterReinstallOnIOS() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
  const flag = 'ios_install_marker_v1';
  try {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(flag) == true) return;
    if (Firebase.apps.isNotEmpty) await FirebaseAuth.instance.signOut();
    await prefs.setBool(flag, true);
  } catch (_) {}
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
        bottomNavigationBar: _FloatingNav(index: _index, onSelect: _selectDestination),
      ),
    );
  }
}

/// Floating glass pill with the four tabs as icons, hovering above the page
/// instead of a bar glued to the bottom edge.
class _FloatingNav extends StatelessWidget {
  const _FloatingNav({required this.index, required this.onSelect});
  final int index;
  final ValueChanged<int> onSelect;

  static const _items = [
    (Icons.home_rounded, 'Trang chủ'),
    (Icons.edit_note_rounded, 'Ôn luyện'),
    (Icons.person_rounded, 'Cá nhân'),
    (Icons.apps_rounded, 'Tiện ích'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white.withValues(alpha: 0.20), Colors.white.withValues(alpha: 0.07)],
                ),
                border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < _items.length; i++)
                    Expanded(
                      child: _NavItem(
                        icon: _items[i].$1,
                        label: _items[i].$2,
                        selected: i == index,
                        onTap: () => onSelect(i),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.label, required this.selected, required this.onTap});
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: selected
                ? const LinearGradient(
                    colors: [Color(0xFF5EEAD4), GlassColors.primary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 24, color: selected ? const Color(0xFF04121C) : Colors.white),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: selected ? const Color(0xFF04121C) : Colors.white70,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
