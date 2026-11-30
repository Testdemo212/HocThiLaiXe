import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/theme/glass_theme.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/learn/screens/learn_screen.dart';
import 'features/practice/screens/practice_screen.dart';
import 'features/study_rooms/screens/study_rooms_screen.dart';
import 'features/profile/screens/profile_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  if (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty) {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HocThiLaiXe.app',
      debugShowCheckedModeBanner: false,
      theme: GlassTheme.darkTheme,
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

  final _screens = const [
    LearnScreen(),
    PracticeScreen(),
    StudyRoomsScreen(),
    ProfileScreen(),
  ];

  bool get _isAuthenticated {
    try {
      return Supabase.instance.client.auth.currentSession != null;
    } catch (_) {
      return false;
    }
  }

  Future<void> _selectDestination(int index) async {
    if ((index == 2 || index == 3) && !_isAuthenticated) {
      final authenticated = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      if (!mounted || authenticated != true || !_isAuthenticated) return;
    }
    if (mounted) setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: GlassColors.bgGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: _screens[_index],
        bottomNavigationBar: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: NavigationBar(
              backgroundColor: Colors.black.withValues(alpha: 0.3),
              indicatorColor: GlassColors.primary.withValues(alpha: 0.3),
              selectedIndex: _index,
              onDestinationSelected: _selectDestination,
              destinations: const [
                NavigationDestination(icon: Icon(Icons.menu_book), label: 'Bài học'),
                NavigationDestination(icon: Icon(Icons.edit_note), label: 'Ôn luyện'),
                NavigationDestination(icon: Icon(Icons.emoji_events), label: 'Thi đua'),
                NavigationDestination(icon: Icon(Icons.person), label: 'Cá nhân'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
