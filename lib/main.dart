import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/theme/glass_theme.dart';
import 'features/home/screens/home_screen.dart';
import 'features/practice/data/study_store.dart';
import 'features/practice/screens/practice_hub_screen.dart';
import 'features/study_rooms/screens/study_rooms_screen.dart';
import 'features/profile/screens/profile_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const supabaseKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  if (supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty) {
    await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);
  }

  await StudyStore.open();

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

  late final List<Widget> _screens = <Widget>[
    HomeScreen(onOpenPractice: () => _selectDestination(1)),
    const PracticeHubScreen(),
    const StudyRoomsScreen(),
    const ProfileScreen(),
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
                NavigationDestination(icon: Icon(Icons.emoji_events_rounded), label: 'Thi đua'),
                NavigationDestination(icon: Icon(Icons.person_rounded), label: 'Cá nhân'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
