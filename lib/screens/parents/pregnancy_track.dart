import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _pink = Color(0xFFC2476F);
const _pinkSoft = Color(0xFFFCE4EC);
const _bg = Color(0xFFFFF7F9);
const _ink = Color(0xFF2B2E2C);
const _grey = Color(0xFF6F736F);
const _line = Color(0xFFF1CDD8);

BoxDecoration _box({bool selected = false, double radius = 10}) => BoxDecoration(
      color: selected ? _pinkSoft : Colors.white,
      border: Border.all(color: selected ? _pink : _line),
      borderRadius: BorderRadius.circular(radius),
    );

Text _t(String s, double size, {Color color = _ink, FontWeight w = FontWeight.w400}) =>
    Text(s, style: TextStyle(fontSize: size, color: color, fontWeight: w));

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July',
  'August', 'September', 'October', 'November', 'December'
];

String _date(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

String _time(DateTime d) => [d.hour, d.minute, d.second]
    .map((n) => n.toString().padLeft(2, '0'))
    .join(':');

// Bumped after a kick count is saved so the dashboard reloads.
final kicksSaved = ValueNotifier<int>(0);

class PregnancyTrackingScreen extends StatefulWidget {
  const PregnancyTrackingScreen({super.key});

  @override
  State<PregnancyTrackingScreen> createState() => _PregnancyTrackingScreenState();
}

class _PregnancyTrackingScreenState extends State<PregnancyTrackingScreen>
    with WidgetsBindingObserver {
  // Calendar: the month on screen and the tapped day. Null follows today.
  DateTime? _shownMonth;
  DateTime? _selectedDay;
  // Device clock, refreshed every second.
  DateTime _now = DateTime.now();
  Timer? _clock;

  // Read from the intake form (or profile). Null until the mum enters it.
  DateTime? _dueDate;
  bool _loaded = false;

  // Null means "follow the current week".
  int? _selectedWeek;

  // A pregnancy is counted as 280 days ending on the due date.
  int get _daysPregnant =>
      (280 -
              DateTime.utc((_dueDate ?? _now).year, (_dueDate ?? _now).month,
                      (_dueDate ?? _now).day)
                  .difference(DateTime.utc(_now.year, _now.month, _now.day))
                  .inDays)
          .clamp(7, 300)
          .toInt();
  int get _currentWeek => _daysPregnant ~/ 7;
  int get week => _selectedWeek ?? _currentWeek;
  String mood = 'Good';

  // Kick counter is only for mums who have not given birth yet.
  bool _isPregnant = false;
  int _kicks = 0;
  final List<DateTime> _kickTimes = [];
  bool _savingKicks = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadStatus();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final now = DateTime.now();
      final newDay = now.day != _now.day ||
          now.month != _now.month ||
          now.year != _now.year;
      setState(() => _now = now);
      if (newDay) _loadStatus(); // reload after midnight
    });
  }

  // Reload when the app is reopened, in case the due date changed.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted) return;
    setState(() => _now = DateTime.now());
    _loadStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock?.cancel();
    super.dispose();
  }

  // Status comes from profiles; due date from the intake form first.
  Future<void> _loadStatus() async {
    var pregnant = true; // if the check fails, keep the counter visible
    DateTime? due = _dueDate;
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user != null) {
        final profile = await client
            .from('profiles')
            .select('status, due_date')
            .eq('id', user.id)
            .maybeSingle();
        pregnant = profile?['status'] != 'postpartum';
        final form = await client
            .from('mom_intake_forms')
            .select('due_date')
            .eq('user_id', user.id)
            .order('updated_at', ascending: false)
            .limit(1)
            .maybeSingle();
        due = DateTime.tryParse(form?['due_date'] ?? profile?['due_date'] ?? '');
      }
    } catch (e) {
      debugPrint('Could not load pregnancy data: $e');
    }
    if (!mounted) return;
    setState(() {
      _isPregnant = pregnant;
      _dueDate = due;
      _loaded = true;
    });
  }

  void _addKick() => setState(() {
        _kickTimes.add(DateTime.now());
        _kicks = _kickTimes.length;
      });

  void _resetKicks() => setState(() {
        _kickTimes.clear();
        _kicks = 0;
      });

  Future<void> _saveKicks() async {
    setState(() => _savingKicks = true);
    String message = 'Kick count saved';
    try {
      final client = Supabase.instance.client;
      if (client.auth.currentUser == null) {
        message = 'Please log in to save your kick count';
      } else {
        await client.from('kick_sessions').insert({
          'kick_count': _kicks,
          'started_at': _kickTimes.first.toUtc().toIso8601String(),
          'ended_at': DateTime.now().toUtc().toIso8601String(),
        });
        kicksSaved.value++;
        if (mounted) _resetKicks();
      }
    } catch (e) {
      message = 'Could not save: $e';
    }
    if (!mounted) return;
    setState(() => _savingKicks = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  // Saves the daily check-in; user_id is filled in by the database.
  Future<void> _saveMood(String label) async {
    setState(() => mood = label);
    String message = 'Check-in saved';
    try {
      final client = Supabase.instance.client;
      if (client.auth.currentUser == null) {
        message = 'Please log in to save your check-in';
      } else {
        await client.from('pregnancy_tracker').insert({'mood': label});
      }
    } catch (e) {
      message = 'Could not save: $e';
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _todo(String name) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text('$name: not built yet')));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadStatus,
          color: _pink,
          child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            Row(children: [
              IconButton(
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back)),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _t("MAYA'S JOURNEY", 11, color: _grey, w: FontWeight.w600),
                  _t('Your pregnancy', 24, w: FontWeight.w600),
                ]),
              ),
              IconButton.outlined(
                  tooltip: 'Go to today',
                  onPressed: () => setState(() {
                        _shownMonth = null;
                        _selectedDay = null;
                        _selectedWeek = null;
                      }),
                  icon: const Icon(Icons.calendar_month_outlined)),
            ]),
            const SizedBox(height: 24),
            _calendarCard(),
            const SizedBox(height: 20),
            if (_dueDate != null) ...[
              Row(children: [
                for (var w = (_currentWeek - 2).clamp(1, 38).toInt(),
                        end = w + 4;
                    w <= end;
                    w++)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(
                          () => _selectedWeek = w == _currentWeek ? null : w),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: _box(selected: week == w, radius: 8),
                        child: Column(children: [
                          _t('WEEK', 11, color: _grey),
                          _t('$w', 18, color: week == w ? _pink : _ink),
                        ]),
                      ),
                    ),
                  ),
              ]),
              const SizedBox(height: 20),
              _babyCard(),
              const SizedBox(height: 20),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: _box(radius: 12),
                child: _t(
                    _loaded
                        ? 'Add your due date in the Mom Health & Intake Form, '
                            'then pull down here to refresh.'
                        : 'Loading your pregnancy week...',
                    13,
                    color: _grey),
              ),
              const SizedBox(height: 20),
            ],
            if (_isPregnant) ...[
              _kickCard(),
              const SizedBox(height: 20),
            ],
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              _t('Your daily check-in', 17, w: FontWeight.w600),
              TextButton(
                  onPressed: () => _todo('History'),
                  child: _t('History', 12, color: _pink, w: FontWeight.w600)),
            ]),
            Row(children: [
              _mood('Good', Icons.sentiment_satisfied_outlined),
              const SizedBox(width: 10),
              _mood('Okay', Icons.sentiment_neutral_outlined),
              const SizedBox(width: 10),
              _mood('Low', Icons.sentiment_dissatisfied_outlined),
            ]),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _todo('Log symptoms'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _ink,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Log symptoms or a note'),
            ),
            const SizedBox(height: 20),
            _t('This week, for you', 17, w: FontWeight.w600),
            const SizedBox(height: 12),
            Container(
              decoration: _box(),
              child: ListTile(
                onTap: () => _todo('Antenatal check'),
                leading: const Icon(Icons.assignment_turned_in_outlined),
                title: _t('Plan your next antenatal check', 14, w: FontWeight.w600),
                subtitle: _t('Ask your clinician about routine screening.', 12, color: _grey),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              color: const Color(0xFFFDEDF2),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.info_outline, size: 18, color: _grey),
                const SizedBox(width: 10),
                Expanded(
                  child: _t(
                      'General guidance, not a diagnosis. If a symptom worries you, '
                      'contact your maternity care team.',
                      12,
                      color: _grey),
                ),
              ]),
            ),
          ],
        ),
        ),
      ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // What a calendar day means, using the same 280-day rule as above.
  String _dayInfo(DateTime day) {
    final due = _dueDate;
    if (due == null) return 'Add your due date to see pregnancy weeks.';
    final daysLeft = DateTime.utc(due.year, due.month, due.day)
        .difference(DateTime.utc(day.year, day.month, day.day))
        .inDays;
    final days = 280 - daysLeft;
    if (days < 0 || days > 300) return 'Outside this pregnancy.';
    final left = daysLeft > 0
        ? '$daysLeft days before your due date'
        : (daysLeft == 0 ? 'Your due date' : '${-daysLeft} days past your due date');
    return 'Week ${days ~/ 7}, day ${days % 7} · $left';
  }

  Widget _calendarCard() {
    final month = _shownMonth ?? DateTime(_now.year, _now.month);
    final selected = _selectedDay ?? _now;
    final blanks = DateTime(month.year, month.month).weekday - 1; // Monday first
    final dayCount = DateTime(month.year, month.month + 1, 0).day;

    void move(int by) => setState(
        () => _shownMonth = DateTime(month.year, month.month + by));

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _box(radius: 12),
      child: Column(children: [
        Row(children: [
          IconButton(
              onPressed: () => move(-1), icon: const Icon(Icons.chevron_left)),
          Expanded(
            child: Center(
              child: _t('${_months[month.month - 1]} ${month.year}', 16,
                  w: FontWeight.w600),
            ),
          ),
          IconButton(
              onPressed: () => move(1), icon: const Icon(Icons.chevron_right)),
        ]),
        Row(children: [
          for (final name in ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'])
            Expanded(child: Center(child: _t(name, 11, color: _grey))),
        ]),
        const SizedBox(height: 4),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          // Fixed row height, so wide browser windows do not get huge cells.
          childAspectRatio:
              ((MediaQuery.of(context).size.width - 66) / 7) / 42,
          children: [
            for (var i = 0; i < blanks; i++) const SizedBox(),
            for (var d = 1; d <= dayCount; d++)
              _dayCell(DateTime(month.year, month.month, d), selected),
          ],
        ),
        const SizedBox(height: 8),
        _t(_date(selected), 13, w: FontWeight.w600),
        _t(_dayInfo(selected), 12, color: _grey),
        if (_dueDate != null) ...[
          const SizedBox(height: 4),
          TextButton.icon(
            onPressed: () => setState(() {
              _shownMonth = DateTime(_dueDate!.year, _dueDate!.month);
              _selectedDay = _dueDate;
            }),
            icon: const Icon(Icons.flag_outlined, color: _pink),
            label: _t('Due date: ${_date(_dueDate!)}', 12, color: _pink),
          ),
        ],
      ]),
    );
  }

  Widget _dayCell(DateTime day, DateTime selected) {
    final isToday = _sameDay(day, _now);
    final isDue = _dueDate != null && _sameDay(day, _dueDate!);
    final isSelected = _sameDay(day, selected);
    return InkWell(
      onTap: () => setState(() => _selectedDay = day),
      child: Center(
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isToday ? _pink : (isSelected ? _pinkSoft : null),
            border: isDue || isSelected
                ? Border.all(color: _pink, width: isDue ? 2 : 1)
                : null,
          ),
          child: isDue
              ? Icon(Icons.flag, size: 18, color: isToday ? Colors.white : _pink)
              : _t('${day.day}', 13, color: isToday ? Colors.white : _ink),
        ),
      ),
    );
  }

  Widget _kickCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _box(radius: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _t('Baby kick counter', 17, w: FontWeight.w600),
        _t('Tap each time you feel your baby move.', 12, color: _grey),
        const SizedBox(height: 8),
        _t('${_date(_now)} · ${_time(_now)}', 13, w: FontWeight.w600),
        const SizedBox(height: 12),
        Center(child: _t('$_kicks', 40, color: _pink, w: FontWeight.w700)),
        Center(child: _t(_kicks == 1 ? 'kick' : 'kicks', 12, color: _grey)),
        const SizedBox(height: 12),
        // Latest five kicks, newest first.
        for (final kick in _kickTimes.reversed.take(5))
          _t('${_date(kick)} · ${_time(kick)}', 12, color: _grey),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _savingKicks ? null : _addKick,
          style: FilledButton.styleFrom(
              backgroundColor: _pink, minimumSize: const Size.fromHeight(48)),
          icon: const Icon(Icons.favorite),
          label: const Text('I felt a kick'),
        ),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          TextButton(
              onPressed: _kicks == 0 || _savingKicks ? null : _resetKicks,
              child: const Text('Reset')),
          TextButton(
              onPressed: _kicks == 0 || _savingKicks ? null : _saveKicks,
              child: const Text('Save count')),
        ]),
        _t(
            'If your baby is moving less than usual or the pattern changes, contact '
            'your maternity care team straight away. Do not wait until tomorrow.',
            12,
            color: _ink,
            w: FontWeight.w600),
      ]),
    );
  }

  // The mock-up only has size and development text for week 24.
  Widget _babyCard() {
    final trimester = week < 14 ? 'first' : (week < 28 ? 'second' : 'third');
    final isNow = week == _currentWeek;
    final label = isNow
        ? '$week weeks ${_daysPregnant % 7} days · $trimester trimester'
        : 'Week $week · $trimester trimester';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _box(radius: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 86,
            height: 94,
            decoration: BoxDecoration(
                color: _pinkSoft, borderRadius: BorderRadius.circular(10)),
            // TODO: replace with the illustrations exported from Figma.
            child: const Icon(Icons.eco_outlined, size: 48, color: _pink),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _t(label, 12, color: _grey),
              if (week == 24) ...[
                _t('As big as an ear of corn', 18, w: FontWeight.w600),
                _t('About 30 cm · 600 g', 12, color: _grey),
              ] else
                _t('Week $week of 40', 18, w: FontWeight.w600),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        LinearProgressIndicator(
            value: (week / 40).clamp(0.0, 1.0),
            minHeight: 6,
            color: _pink,
            backgroundColor: _line),
        const SizedBox(height: 12),
        if (week == 24) ...[
          _t('Your baby is practising breathing movements and responding to familiar sounds.',
              12, color: _grey),
          const SizedBox(height: 10),
        ],
        _t('Due date: ${_date(_dueDate!)}.', 11, color: _grey),
      ]),
    );
  }

  Widget _mood(String label, IconData icon) {
    return Expanded(
      child: GestureDetector(
        onTap: () => _saveMood(label),
        child: Container(
          height: 46,
          decoration: _box(selected: mood == label),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 18),
            const SizedBox(width: 6),
            _t(label, 13),
          ]),
        ),
      ),
    );
  }
}