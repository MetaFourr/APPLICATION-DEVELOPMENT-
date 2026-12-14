import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // moved up here

import 'screens/newborn_care_screen.dart';
import 'dashboard/dashboard_screen.dart';
import 'screens/login_page.dart';
import 'screens/community_screen.dart';
import 'screens/pregnancy_track.dart';
import 'screens/account_screen.dart';

final supabase = Supabase.instance.client; // moved up here too

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://xyphkqcvjbubjfqiwlgx.supabase.co',        // your real project URL
    publishableKey: 'sb_publishable_c0fNIzCqjG-raUj0l4tfcw_0tE3wZRU'  // your real key
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HiMommy!',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFFBFBFB),
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF5B7566),
          primary: const Color(0xFF5B7566),
        ),
      ),
      // Set initial route to Login screen
      home: const LoginScreen(),
    );
  }
}

// Navigation Shell holding all main screens
class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  // List of screens matching the BottomNavigationBar items
  final List<Widget> _screens = const [
    DashboardScreen(),
    PregnancyTrackScreen(),
    NewbornCareScreen(),
    CommunityScreen(), // Added CommunityScreen at Index 3
    AccountScreen(), // Added AccountScreen at Index 4
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed, // Required when having 4+ tabs
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        selectedItemColor: const Color(0xFF5B7566),
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.pregnant_woman_rounded),
            label: 'Tracker',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.child_care_rounded),
            label: 'Newborn Care',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.forum_rounded),
            label: 'Community',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            label: 'Account',
          ),
        ],
      ),
    );
  }
}
