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

  String? _selectedMood;
  final List<String> _moods = ['Good', 'Tired', 'Nauseous', 'Back pain'];

  String _appointmentTitle = 'Next antenatal visit';
  String _appointmentDateText = 'Tue, Jan 5 · 9:00 AM · KKM';
  String _appointmentNote = 'Bring Buku Pink & IC';

  final Map<String, bool> _checklist = {
    'Take prenatal vitamins': false,
    'Drink 2L water': false,
    'Log baby kicks': false,
  };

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

  String _trimesterLabel(int week) {
    if (week <= 13) return '1st Trimester';
    if (week <= 27) return '2nd Trimester';
    return '3rd Trimester';
  }

  String _babySizeComparison(int? week) {
    if (!_isPregnant) return 'Postpartum';
    if (week == null) return 'Set due date';
    if (week <= 8) return 'Raspberry';
    if (week <= 12) return 'Lime';
    if (week <= 16) return 'Avocado';
    if (week <= 20) return 'Banana';
    if (week <= 24) return 'Papaya';
    if (week <= 28) return 'Eggplant';
    if (week <= 32) return 'Squash';
    if (week <= 36) return 'Honeydew';
    return 'Watermelon';
  }

  String _dailyTip() {
    final w = _week;
    if (!_isPregnant) {
      return 'Short rests, hydration, and accepting help support recovery.';
    }
    if (w == null) {
      return 'Add your due date in Health Form to unlock weekly tips.';
    }
    if (w < 14) {
      return 'Small, frequent meals and keeping crackers nearby ease nausea.';
    }
    if (w < 28) {
      return 'Side-sleeping with a pillow between your knees eases back strain.';
    }
    return 'Evening kick counts help you spot changes in baby’s routine.';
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

  Future<void> _showChecklistSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Today's Checklist",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: _textDark,
                ),
              ),
              const SizedBox(height: 10),
              ..._checklist.entries.map(
                (entry) => CheckboxListTile(
                  value: entry.value,
                  activeColor: _rosePrimary,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    entry.key,
                    style: TextStyle(
                      fontSize: 14,
                      color: _textDark,
                      decoration:
                          entry.value ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  onChanged: (checked) {
                    final next = checked ?? false;
                    setModalState(() => _checklist[entry.key] = next);
                    setState(() => _checklist[entry.key] = next);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showEditReminderSheet() async {
    final titleCtrl = TextEditingController(text: _appointmentTitle);
    final dateCtrl = TextEditingController(text: _appointmentDateText);
    final noteCtrl = TextEditingController(text: _appointmentNote);

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Upcoming Checkup Reminder',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: _textDark,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: titleCtrl,
              decoration: InputDecoration(
                labelText: 'Clinic / Event',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: dateCtrl,
              decoration: InputDecoration(
                labelText: 'Date, Time & Location',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              decoration: InputDecoration(
                labelText: 'Note (e.g. Bring Buku Pink)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _rosePrimary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Save Reminder'),
              ),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      setState(() {
        _appointmentTitle = titleCtrl.text.trim().isEmpty
            ? _appointmentTitle
            : titleCtrl.text.trim();
        _appointmentDateText = dateCtrl.text.trim().isEmpty
            ? _appointmentDateText
            : dateCtrl.text.trim();
        _appointmentNote = noteCtrl.text.trim();
      });
    }
  }

  Future<void> _showQuickWeightSheet() async {
    final controller = TextEditingController(
      text: _weightKg != null ? _weightKg!.toStringAsFixed(1) : '',
    );
    final updated = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Update Weight (kg)',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: _textDark,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'e.g. 60.5',
                suffixText: 'kg',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _rosePrimary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  final val = double.tryParse(controller.text.trim());
                  if (val != null && val > 20 && val < 300) {
                    Navigator.pop(ctx, val);
                  }
                },
                child: const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );

    if (updated != null && mounted) {
      setState(() {
        _weightKg = updated;
        _isLoadingWeight = false;
      });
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
        if (kicks > 0) {
          _checklist['Log baby kicks'] = true;
        }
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
    final double progress =
        _week != null ? (_week! / 40).clamp(0.0, 1.0) : 0.0;
    final completedCount = _checklist.values.where((done) => done).length;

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
                    // 1. Header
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
                                width: 7,
                                height: 7,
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

                    // 2. Hero Card + Single-Row Mood Check-in
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFE97CA5), Color(0xFFC84B7A)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: _rosePrimary.withValues(alpha: 0.25),
                            blurRadius: 18,
                            offset: const Offset(0, 9),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'Welcome back, ${_greetingName()} 👋',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const BabyDevelopmentScreen(),
                                  ),
                                ),
                                child: Text(
                                  '${_babySizeComparison(_week)} →',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_week != null) ...[
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 6.5,
                                backgroundColor:
                                    Colors.white.withValues(alpha: 0.28),
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Week $_week of 40 · ${_trimesterLabel(_week!)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: _moods.map((mood) {
                                final selected = _selectedMood == mood;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: Material(
                                    color: selected
                                        ? Colors.white
                                        : const Color(0xFF84294D),
                                    borderRadius: BorderRadius.circular(18),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(18),
                                      onTap: () => setState(() {
                                        _selectedMood =
                                            selected ? null : mood;
                                      }),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        child: Text(
                                          mood,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: selected
                                                ? _roseDark
                                                : Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // 3. Upcoming Checkup Reminder
                    InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: _showEditReminderSheet,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: _borderPink.withValues(alpha: 0.75),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: _rosePrimary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.event_available_rounded,
                                color: _roseDark,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _appointmentTitle,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: _textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _appointmentNote.isEmpty
                                        ? _appointmentDateText
                                        : '$_appointmentDateText · $_appointmentNote',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: _textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Text(
                              'Edit',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _rosePrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // 4. Daily Tracking
                    const Text(
                      'Daily Tracking',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
                      ),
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
                                hint: 'Log',
                                icon: Icons.favorite,
                                color: Colors.redAccent,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: GestureDetector(
                            onTap: _showQuickWeightSheet,
                            child: DashboardStatCard(
                              title: 'Weight',
                              value: _formatWeight(),
                              hint: 'Update',
                              icon: Icons.monitor_weight,
                              color: Colors.blueAccent,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // 5. Compact 2x2 Action Grid
                    const Text(
                      'What would you like to do?',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _CompactTile(
                            title: 'Health Form',
                            icon: Icons.description_outlined,
                            color: _rosePrimary,
                            onTap: () => _openIntakeForm(isMandatory: false),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _CompactTile(
                            title: 'Baby Growth',
                            icon: Icons.child_care,
                            color: Colors.purple,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const BabyDevelopmentScreen(),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _CompactTile(
                            title: 'Confinement',
                            icon: Icons.medical_services,
                            color: Colors.teal,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const CaregiverMarketplaceScreen(),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _CompactTile(
                            title: 'Community',
                            icon: Icons.forum,
                            color: Colors.orange,
                            onTap: () => widget.onOpenCommunity?.call(),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // 6. Slim Checklist Summary
                    InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: _showChecklistSheet,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: _borderPink.withValues(alpha: 0.75),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              completedCount == _checklist.length
                                  ? Icons.check_circle_rounded
                                  : Icons.checklist_rounded,
                              color: _roseDark,
                              size: 21,
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                "Today's Checklist",
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: _textDark,
                                ),
                              ),
                            ),
                            Text(
                              '$completedCount/${_checklist.length} done',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: _rosePrimary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: _textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // 7. Daily Tip
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: _borderPink.withValues(alpha: 0.75),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: _rosePrimary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: const Icon(
                              Icons.lightbulb_outline_rounded,
                              color: _roseDark,
                              size: 19,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _week != null
                                  ? 'Week $_week tip: ${_dailyTip()}'
                                  : _dailyTip(),
                              style: const TextStyle(
                                fontSize: 13,
                                color: _textDark,
                                height: 1.35,
                              ),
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
        ),
      ),
    );
  }
}

class DashboardStatCard extends StatelessWidget {
  final String title;
  final String value;
  final String? hint;
  final IconData icon;
  final Color color;

  const DashboardStatCard({
    super.key,
    required this.title,
    required this.value,
    this.hint,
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
          color: const Color(0xFFF2C6D6).withValues(alpha: 0.75),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF8C6B78),
                        ),
                      ),
                    ),
                    if (hint != null)
                      Text(
                        hint!,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFD85C8A),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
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

class _CompactTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _CompactTile({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFF2C6D6).withValues(alpha: 0.75),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF3E2630),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}