import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'dashboard/dashboard_screen.dart';
import 'screens/login_page.dart';
import 'screens/parents/account_screen.dart';
import 'screens/parents/community_screen.dart';
import 'screens/parents/newborn_care_screen.dart';
import 'screens/parents/pregnancy_track.dart';
import 'screens/theme/app_language.dart';

SupabaseClient get supabase => Supabase.instance.client;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://xyphkqcvjbubjfqiwlgx.supabase.co',
    publishableKey: 'sb_publishable_c0fNIzCqjG-raUj0l4tfcw_0tE3wZRU',
  );
  await initLanguage();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  StreamSubscription<AuthState>? _authSub;

  @override
  void initState() {
    super.initState();
    _authSub = supabase.auth.onAuthStateChange.listen((data) {
      final user = data.session?.user;
      if (data.event == AuthChangeEvent.signedIn ||
          data.event == AuthChangeEvent.userUpdated) {
        if (user != null) {
          unawaited(syncLanguageFromUser(user));
        }
      }
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: appLocale,
      builder: (context, locale, _) {
        return MaterialApp(
          title: 'HiMommy!',
          debugShowCheckedModeBanner: false,
          locale: locale,
          supportedLocales: const [
            Locale('en'),
            Locale('ms'),
            Locale('zh'),
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: ThemeData(
            useMaterial3: true,
            scaffoldBackgroundColor: const Color(0xFFFBFBFB),
            fontFamily: 'Roboto',
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF5B7566),
              primary: const Color(0xFF5B7566),
            ),
          ),
          home: const LoginScreen(),
        );
      },
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  late final List<Widget> _screens = [
    DashboardScreen(
      onOpenCommunity: () => setState(() => _currentIndex = 3),
    ),
    const PregnancyTrackingScreen(),
    const NewbornCareScreen(),
    const CommunityScreen(),
    const AccountScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        selectedItemColor: Colors.pinkAccent,
        unselectedItemColor: Colors.grey,
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.dashboard_rounded),
            label: context.tr('Dashboard'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.pregnant_woman_rounded),
            label: context.tr('Tracker'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.child_care_rounded),
            label: context.tr('Newborn Care'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.forum_rounded),
            label: context.tr('Community'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.person_outline_rounded),
            label: context.tr('Account'),
          ),
        ],
      ),
    );
  }
}