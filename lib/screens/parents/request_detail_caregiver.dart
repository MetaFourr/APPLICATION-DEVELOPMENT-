import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _green = Color(0xFF5B7566);
const _mint = Color(0xFFE6F0EC);
const _ink = Color(0xFF1F2A27);
const _muted = Color(0xFF6B7672);
const _line = Color(0xFFE1E6E4);

class RequestDetailsScreen extends StatefulWidget {
  const RequestDetailsScreen({super.key});

  @override
  State<RequestDetailsScreen> createState() => _RequestDetailsScreenState();
}

class _RequestDetailsScreenState extends State<RequestDetailsScreen> {
  final _db = Supabase.instance.client;
  Map<String, dynamic>? _request;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await _db.rpc('my_care_requests') as List;
      _request = rows.isEmpty ? null : Map<String, dynamic>.from(rows.first);
      _error = null;
    } catch (e) {
      _error = 'Could not load requests: $e';
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _respond(String status) async {
    setState(() => _loading = true);
    try {
      await _db.rpc('respond_to_request',
          params: {'request_id': _request!['id'], 'new_status': status});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    }
    await _load();
  }

  String _date(String? value) {
    if (value == null) return 'Not set';
    return MaterialLocalizations.of(context)
        .formatMediumDate(DateTime.parse(value).toLocal());
  }

  static const _scope = [
    'Newborn bathing, nappies and settling support',
    'Confinement meals and feeding routine support',
    'Light cleaning of baby and meal equipment',
    'Live-in arrangement to be confirmed',
  ];

  @override
  Widget build(BuildContext context) {
    final req = _request;
    if (_loading || req == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Request details')),
        body: Center(
          child: _loading
              ? const CircularProgressIndicator()
              : Text(_error ?? 'No pending requests.'),
        ),
      );
    }
    final hasConflict = req['has_conflict'] == true;
    final name = req['parent_name'] as String? ?? 'Parent';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: _ink,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('CAREGIVER WORKSPACE',
                style: TextStyle(fontSize: 11, color: _muted)),
            Text('Request details',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                  color: _mint, borderRadius: BorderRadius.circular(20)),
              child: Text('Pending response · R-${req['id']}',
                  style: TextStyle(fontSize: 12, color: _green)),
            ),
          ),
          const SizedBox(height: 12),
          _summaryCard(req, name),
          const SizedBox(height: 20),
          const Text('Requested service scope',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (final item in _scope)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('•  $item'),
            ),
          const SizedBox(height: 4),
          const Text(
            'Non-medical support only. Confirm duties, rest time and '
            'household arrangements before accepting.',
            style: TextStyle(fontSize: 12, color: _muted),
          ),
          const SizedBox(height: 16),
          _box(Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Dietary needs',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(req['dietary_notes'] as String? ?? 'None provided.',
                  style: const TextStyle(fontSize: 13, color: _muted)),
            ],
          )),
          if (hasConflict) ...[
            const SizedBox(height: 12),
            _box(
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(Icons.info_outline, size: 18, color: _green),
                    SizedBox(width: 6),
                    Text('Date conflict',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                  ]),
                  SizedBox(height: 6),
                  Text(
                    'These dates overlap a booking you already accepted. '
                    'Agree new dates or decline with an explanation.',
                    style: TextStyle(fontSize: 13, color: _muted),
                  ),
                ],
              ),
              color: _mint,
            ),
          ],
          const SizedBox(height: 16),
          _button(Icons.chat_bubble_outline, 'Message $name about dates', () {
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Chat is not built yet.')));
          }),
          const SizedBox(height: 10),
          _button(
            hasConflict ? Icons.lock_outline : Icons.check,
            hasConflict ? 'Accept · resolve conflict first' : 'Accept request',
            hasConflict ? null : () => _respond('accepted'),
          ),
          if (hasConflict) ...const [
            SizedBox(height: 8),
            Text(
              'Accept is unavailable until the date conflict is resolved and '
              'both parties confirm the new window.',
              style: TextStyle(fontSize: 12, color: _muted),
            ),
          ],
          const SizedBox(height: 16),
          const Divider(color: _line),
          _button(null, 'Decline request', () => _respond('declined')),
        ],
      ),
    );
  }

  Widget _summaryCard(Map<String, dynamic> req, String name) {
    const bold = TextStyle(fontWeight: FontWeight.w700);
    return _box(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: bold.copyWith(fontSize: 18)),
        Text('Requested ${_date(req['created_at'] as String?)}',
            style: const TextStyle(color: _muted)),
        const Divider(color: _line),
        const Text('Live-in confinement care', style: bold),
        const Divider(color: _line),
        const Text('Requested dates', style: bold),
        Text('${_date(req['start_date'] as String?)} to '
            '${_date(req['end_date'] as String?)}'),
        const Divider(color: _line),
        Text(req['fee'] == null ? 'Fee not set' : 'RM ${req['fee']}',
            style: bold.copyWith(fontSize: 26)),
        const Text('Proposed service fee · no payment recorded',
            style: TextStyle(fontSize: 12, color: _muted)),
      ],
    ));
  }

  Widget _box(Widget child, {Color color = Colors.white}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }

  Widget _button(IconData? icon, String label, VoidCallback? onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: icon == null ? const SizedBox.shrink() : Icon(icon, size: 18),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: _ink,
          disabledBackgroundColor: const Color(0xFFF0F2F1),
          side: const BorderSide(color: _line),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}