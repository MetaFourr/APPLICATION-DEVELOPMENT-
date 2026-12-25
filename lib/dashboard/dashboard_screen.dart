// Home Dashboard Screen - MetaFour Caregiver & Parent App
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dashboard_widgets.dart';
import '../screens/parents/baby_development_screen.dart';
import '../screens/caregiver/caregiver_marketplace.dart';
import '../screens/parents/mom_intake_form_screen.dart';
import '../screens/parents/pregnancy_track.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback? onOpenCommunity;
  final VoidCallback? onOpenTracker;

  const DashboardScreen({Key? key, this.onOpenCommunity, this.onOpenTracker}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with WidgetsBindingObserver {
  bool _hasCompletedIntakeForm = false;
  bool _isPregnant = true;
  int? _week;
  int? _kicksToday;
  double? _weightKg;
  bool _isLoadingWeight = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkIntakeFormStatus();
    _loadData();
    kicksSaved.addListener(_loadData);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadData();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    kicksSaved.removeListener(_loadData);
    super.dispose();
  }

  String _formatWeight() {
    if (_weightKg != null) {
      final value = _weightKg!;
      final formatted = value == value.roundToDouble()
          ? value.toStringAsFixed(0)
          : value.toStringAsFixed(1);
      return '$formatted kg';
    }
    return _isLoadingWeight ? '-' : '58.5 kg';
  }

  Future<void> _loadData() async {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;
    if (user == null) return;

    try {
      final profile = await supabase
          .from('profiles')
          .select('status, due_date')
          .eq('id', user.id)
          .maybeSingle();
      final form = await supabase
          .from('mom_intake_forms')
          .select('due_date, weight_kg')
          .eq('user_id', user.id)
          .order('updated_at', ascending: false)
          .limit(1)
          .maybeSingle();

      // Kicks saved since midnight, phone time.
      final now = DateTime.now();
      final midnight = DateTime(now.year, now.month, now.day);
      final sessions = await supabase
          .from('kick_sessions')
          .select('kick_count')
          .eq('user_id', user.id)
          .gte('started_at', midnight.toUtc().toIso8601String());
      var kicks = 0;
      for (final row in sessions) {
        kicks += row['kick_count'] as int;
      }

      // Same 280-day calculation as the Tracker screen.
      final due = DateTime.tryParse(form?['due_date'] ?? profile?['due_date'] ?? '');
      int? week;
      if (due != null) {
        final daysLeft = DateTime.utc(due.year, due.month, due.day)
            .difference(DateTime.utc(now.year, now.month, now.day))
            .inDays;
        week = (280 - daysLeft).clamp(7, 300).toInt() ~/ 7;
      }

      final rawWeight = form?['weight_kg'];
      final parsedWeight = rawWeight is num
          ? rawWeight.toDouble()
          : double.tryParse(rawWeight?.toString() ?? '');

      if (!mounted) return;
      setState(() {
        _isPregnant = profile?['status'] != 'postpartum';
        _week = week;
        _kicksToday = kicks;
        _weightKg = parsedWeight;
        _isLoadingWeight = false;
      });
    } catch (e) {
      debugPrint('Error loading dashboard data: $e');
      if (mounted) {
        setState(() => _isLoadingWeight = false);
      }
    }
  }

  Future<void> _checkIntakeFormStatus() async {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;
    if (user == null) return;

    try {
      final existing = await supabase
          .from('mom_intake_forms')
          .select('id')
          .eq('user_id', user.id)
          .maybeSingle();

      if (existing != null) {
        if (mounted) {
          setState(() => _hasCompletedIntakeForm = true);
        }
        return;
      }

      if (mounted && !_hasCompletedIntakeForm) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => MomIntakeFormScreen(
                isMandatory: true,
                onCompleted: () {
                  setState(() => _hasCompletedIntakeForm = true);
                  _loadData();
                },
              ),
            ),
          );
        });
      }
    } catch (e) {
      debugPrint('Error checking intake form status: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F6F0),
      appBar: AppBar(
        backgroundColor: Colors.pinkAccent,
        title: const Text(
          'HiMommy! Home',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  DashboardWelcomeBanner(
                    userName: 'Mommy',
                    pregnancyWeek: _week,
                    isPregnant: _isPregnant,
                  ),
                  const SizedBox(height: 20),

                  const Text(
                    'Daily Tracking',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (_isPregnant) ...[
                        Expanded(
                          child: GestureDetector(
                            onTap: widget.onOpenTracker,
                            child: DashboardStatCard(
                              title: 'Kicks Today',
                              value: _kicksToday == null ? '-' : '$_kicksToday kicks',
                              icon: Icons.favorite,
                              color: Colors.redAccent,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: DashboardStatCard(
                          title: 'Weight',
                          value: _formatWeight(),
                          icon: Icons.monitor_weight,
                          color: Colors.blueAccent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  const Text(
                    'What would you like to do?',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),

                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _HomeTile(
                        title: 'Health Form',
                        icon: Icons.description_outlined,
                        color: const Color(0xFFD85C8A),
                        onTap: () async {
                          final result = await Navigator.push<bool>(
                            context,
                            MaterialPageRoute(
                              builder: (context) => MomIntakeFormScreen(
                                isMandatory: false,
                                onCompleted: () {
                                  setState(() => _hasCompletedIntakeForm = true);
                                  _loadData();
                                },
                              ),
                            ),
                          );
                          if (result == true && mounted) {
                            _loadData();
                          }
                        },
                      ),

                      _HomeTile(
                        title: 'Baby Growth',
                        icon: Icons.child_care,
                        color: Colors.purple,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const BabyDevelopmentScreen(),
                            ),
                          );
                        },
                      ),

                      _HomeTile(
                        title: 'Confinement Care',
                        icon: Icons.medical_services,
                        color: Colors.teal,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const CaregiverMarketplaceScreen(),
                            ),
                          );
                        },
                      ),

                      _HomeTile(
                        title: 'Community',
                        icon: Icons.forum,
                        color: Colors.orange,
                        onTap: () => widget.onOpenCommunity?.call(),
                      ),
                    ],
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

// Square button with the icon and label centred.
class _HomeTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _HomeTile({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      height: 130,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        elevation: 1,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: color.withOpacity(0.15),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }
}