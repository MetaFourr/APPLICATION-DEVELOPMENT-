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

class PregnancyTrackingScreen extends StatefulWidget {
  const PregnancyTrackingScreen({super.key});

  @override
  State<PregnancyTrackingScreen> createState() => _PregnancyTrackingScreenState();
}

class _PregnancyTrackingScreenState extends State<PregnancyTrackingScreen> {
  int week = 24;
  String mood = 'Good';

  // Kick counter is only for mums who have not given birth yet.
  bool _isPregnant = false;
  int _kicks = 0;
  DateTime? _firstKickAt;
  bool _savingKicks = false;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  // profiles.status is 'pregnant' or 'postpartum'.
  Future<void> _loadStatus() async {
    var pregnant = true; // if the check fails, keep the counter visible
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user != null) {
        final profile = await client
            .from('profiles')
            .select('status')
            .eq('id', user.id)
            .maybeSingle();
        pregnant = profile?['status'] != 'postpartum';
      }
    } catch (e) {
      debugPrint('Could not load status: $e');
    }
    if (mounted) setState(() => _isPregnant = pregnant);
  }

  void _addKick() => setState(() {
        _firstKickAt ??= DateTime.now();
        _kicks++;
      });

  void _resetKicks() => setState(() {
        _kicks = 0;
        _firstKickAt = null;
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
          'started_at': _firstKickAt!.toUtc().toIso8601String(),
          'ended_at': DateTime.now().toUtc().toIso8601String(),
        });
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

  // TODO: connect these to your navigation.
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
                  onPressed: () => _todo('Calendar'),
                  icon: const Icon(Icons.calendar_month_outlined)),
            ]),
            const SizedBox(height: 24),
            Row(children: [
              for (var w = 22; w <= 26; w++)
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => week = w),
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

  Widget _kickCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _box(radius: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _t('Baby kick counter', 17, w: FontWeight.w600),
        _t('Tap each time you feel your baby move.', 12, color: _grey),
        const SizedBox(height: 12),
        Center(child: _t('$_kicks', 40, color: _pink, w: FontWeight.w700)),
        Center(child: _t(_kicks == 1 ? 'kick' : 'kicks', 12, color: _grey)),
        const SizedBox(height: 12),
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

  // The mock-up only has content for week 24.
  Widget _babyCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _box(radius: 12),
      child: week != 24
          ? _t('Week $week details are not in the mock-up yet.', 13, color: _grey)
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 86,
                  height: 94,
                  decoration: BoxDecoration(
                      color: _pinkSoft, borderRadius: BorderRadius.circular(10)),
                  // TODO: replace with the corn illustration exported from Figma.
                  child: const Icon(Icons.eco_outlined, size: 48, color: _pink),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _t('24 weeks · second trimester', 12, color: _grey),
                    _t('As big as an ear of corn', 18, w: FontWeight.w600),
                    _t('About 30 cm · 600 g', 12, color: _grey),
                  ]),
                ),
              ]),
              const SizedBox(height: 12),
              const LinearProgressIndicator(
                  value: 0.6, minHeight: 6, color: _pink, backgroundColor: _line),
              const SizedBox(height: 12),
              _t('Your baby is practising breathing movements and responding to familiar sounds.',
                  12, color: _grey),
              const SizedBox(height: 10),
              _t('Size estimates vary. Due date: 21 February 2027.', 11, color: _grey),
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