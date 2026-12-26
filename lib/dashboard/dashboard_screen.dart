// Home Dashboard Screen - MetaFour Caregiver & Parent App
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../screens/parents/baby_development_screen.dart';
import '../screens/caregiver/caregiver_marketplace.dart';
import '../screens/parents/mom_intake_form_screen.dart';
import '../screens/parents/pregnancy_track.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback? onOpenCommunity;
  final VoidCallback? onOpenTracker;

  const DashboardScreen({
    super.key,
    this.onOpenCommunity,
    this.onOpenTracker,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  // Soft Rose-Blush Palette (matches MomIntakeFormScreen)
  static const Color _bgBlush = Color(0xFFFFF5F8);
  static const Color _rosePrimary = Color(0xFFD85C8A);
  static const Color _roseDark = Color(0xFF9E3A60);
  static const Color _borderPink = Color(0xFFF2C6D6);
  static const Color _textDark = Color(0xFF3E2630);
  static const Color _textMuted = Color(0xFF8C6B78);

  bool _hasCompletedIntakeForm = false;
  bool _isPregnant = true;
  bool _isLoadingWeight = true;
  double? _weightKg;
  String? _momName;
  int? _week;
  int? _kicksToday;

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
    return _isLoadingWeight ? '—' : 'Not set';
  }

  String _greetingName() {
    final full = _momName?.trim() ?? '';
    if (full.isEmpty) return 'Mommy';
    return full.split(' ').first;
  }

  Future<void> _openIntakeForm({bool isMandatory = false}) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => MomIntakeFormScreen(
          isMandatory: isMandatory,
          onCompleted: () {
            if (mounted) {
              setState(() => _hasCompletedIntakeForm = true);
              _loadData();
            }
          },
        ),
      ),
    );
    if (result == true && mounted) {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;
    if (user == null) {
      if (mounted) {
        setState(() => _isLoadingWeight = false);
      }
      return;
    }

    try {
      final profile = await supabase
          .from('profiles')
          .select('status, due_date')
          .eq('id', user.id)
          .maybeSingle();
      final form = await supabase
          .from('mom_intake_forms')
          .select('full_name, due_date, weight_kg')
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
        kicks += (row['kick_count'] as num?)?.toInt() ?? 0;
      }

      // Same 280-day calculation as the Tracker screen.
      final due =
          DateTime.tryParse(form?['due_date'] ?? profile?['due_date'] ?? '');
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
        _momName = form?['full_name'] as String?;
        _weightKg = parsedWeight;
        _isLoadingWeight = false;
        _isPregnant = profile?['status'] != 'postpartum';
        _week = week;
        _kicksToday = kicks;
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
          _openIntakeForm(isMandatory: true);
        });
      }
    } catch (e) {
      debugPrint('Error checking intake form status: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final double progress = _week != null ? (_week! / 40).clamp(0.0, 1.0) : 0.0;

    return Scaffold(
      backgroundColor: _bgBlush,
      body: SafeArea(
        child: RefreshIndicator(
          color: _rosePrimary,
          onRefresh: _loadData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Clean Top Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'HiMommy!',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: _textDark,
                                letterSpacing: -0.4,
                              ),
                            ),
                            Text(
                              _isPregnant
                                  ? 'Your pregnancy companion'
                                  : 'Your postpartum companion',
                              style: const TextStyle(
                                fontSize: 13,
                                color: _textMuted,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _borderPink.withValues(alpha: 0.8),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: _rosePrimary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _isPregnant ? 'Expecting' : 'Postpartum',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: _roseDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // 2. Simple Hero Greeting Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFE97CA5), Color(0xFFC84B7A)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: _rosePrimary.withValues(alpha: 0.28),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            right: -10,
                            top: -12,
                            child: Icon(
                              Icons.local_florist_rounded,
                              size: 96,
                              color: Colors.white.withValues(alpha: 0.16),
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Welcome back, ${_greetingName()} 👋',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'How are you feeling today?',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.92),
                                  fontSize: 13.5,
                                  height: 1.35,
                                ),
                              ),
                              if (_week != null) ...[
                                const SizedBox(height: 14),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    minHeight: 7,
                                    backgroundColor:
                                        Colors.white.withValues(alpha: 0.28),
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Week $_week of 40',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.88),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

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
                                value: _kicksToday == null
                                    ? '-'
                                    : '$_kicksToday kicks',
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
                          onTap: () {
                            Navigator.push(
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
                                builder: (context) =>
                                    const BabyDevelopmentScreen(),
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
                                builder: (context) =>
                                    const CaregiverMarketplaceScreen(),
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
      ),
    );
  }
}

class DashboardStatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const DashboardStatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFF2C6D6).withValues(alpha: 0.7),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFD85C8A).withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF8C6B78),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF3E2630),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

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
      width: 156,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFFF2C6D6).withValues(alpha: 0.7),
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFD85C8A).withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF3E2630),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}