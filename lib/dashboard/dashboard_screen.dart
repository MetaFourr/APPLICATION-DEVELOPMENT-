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
  static const Color _roseSoft = Color(0xFFFDE4EC);
  static const Color _borderPink = Color(0xFFF2C6D6);
  static const Color _textDark = Color(0xFF3E2630);
  static const Color _textMuted = Color(0xFF8C6B78);

  bool _hasCompletedIntakeForm = false;
  bool _isPregnant = true;
  int? _week;
  int? _kicksToday;
  double? _weightKg;
  String? _momName;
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
    if (user == null) return;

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
        kicks += row['kick_count'] as int;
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
        _isPregnant = profile?['status'] != 'postpartum';
        _week = week;
        _kicksToday = kicks;
        _weightKg = parsedWeight;
        _momName = form?['full_name']?.toString();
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

                    // 3. Daily Tracking Section
                    const Text(
                      'Daily Tracking',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (_isPregnant) ...[
                          Expanded(
                            child: _ModernStatCard(
                              title: 'Kicks Today',
                              value: _kicksToday == null
                                  ? '—'
                                  : '$_kicksToday kicks',
                              subtitle: 'Tap to track',
                              icon: Icons.favorite_rounded,
                              accentColor: const Color(0xFFE54D6B),
                              bgTint: const Color(0xFFFFEDF1),
                              onTap: widget.onOpenTracker,
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: _ModernStatCard(
                            title: 'Weight',
                            value: _formatWeight(),
                            subtitle: 'From Health Form',
                            icon: Icons.monitor_weight_rounded,
                            accentColor: const Color(0xFF4A7CF3),
                            bgTint: const Color(0xFFEEF3FF),
                            onTap: () => _openIntakeForm(isMandatory: false),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // 4. Quick Actions (Compact 2x2 Grid)
                    const Text(
                      'What would you like to do?',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
                      ),
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 2.35,
                      children: [
                        _ModernActionTile(
                          title: 'Health Form',
                          subtitle: 'View or edit profile',
                          icon: Icons.description_rounded,
                          color: _rosePrimary,
                          bgTint: _roseSoft,
                          onTap: () => _openIntakeForm(isMandatory: false),
                        ),
                        _ModernActionTile(
                          title: 'Baby Growth',
                          subtitle: 'Weekly milestones',
                          icon: Icons.child_care_rounded,
                          color: const Color(0xFF8E54E9),
                          bgTint: const Color(0xFFF3ECFF),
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
                        _ModernActionTile(
                          title: 'Confinement Care',
                          subtitle: 'Browse caregivers',
                          icon: Icons.medical_services_rounded,
                          color: const Color(0xFF0E9F8E),
                          bgTint: const Color(0xFFE6F8F5),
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
                        _ModernActionTile(
                          title: 'Community',
                          subtitle: 'Chat with moms',
                          icon: Icons.forum_rounded,
                          color: const Color(0xFFF08C2E),
                          bgTint: const Color(0xFFFFF3E6),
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

class _ModernStatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final Color bgTint;
  final VoidCallback? onTap;

  const _ModernStatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.bgTint,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFF2C6D6).withValues(alpha: 0.65),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFD85C8A).withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: bgTint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: accentColor, size: 20),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: const Color(0xFF8C6B78).withValues(alpha: 0.6),
                      size: 20,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF8C6B78),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF3E2630),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: accentColor,
                    fontWeight: FontWeight.w600,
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

class _ModernActionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color bgTint;
  final VoidCallback onTap;

  const _ModernActionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.bgTint,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFF2C6D6).withValues(alpha: 0.65),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFD85C8A).withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: bgTint,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF3E2630),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF8C6B78),
                        ),
                      ),
                    ],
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