// Baby Development Monitoring Screen - MetaFour
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'profile_screen.dart';

class _MilestoneItem {
  final String title;
  final String age;
  bool done;

  _MilestoneItem({
    required this.title,
    required this.age,
    required this.done,
  });
}

class BabyDevelopmentScreen extends StatefulWidget {
  const BabyDevelopmentScreen({super.key});

  @override
  State<BabyDevelopmentScreen> createState() => _BabyDevelopmentScreenState();
}

class _BabyDevelopmentScreenState extends State<BabyDevelopmentScreen> {
  final List<_MilestoneItem> _milestones = [
    _MilestoneItem(title: 'Lifts head during tummy time', age: '1-2 Months', done: true),
    _MilestoneItem(title: 'Smiles responsively at parents', age: '2 Months', done: true),
    _MilestoneItem(title: 'Rolls over from tummy to back', age: '4 Months', done: false),
    _MilestoneItem(title: 'Sits without support', age: '6 Months', done: false),
  ];

  Map<String, dynamic>? _baby;
  Map<String, dynamic>? _latest;
  SupabaseClient get _db => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _say(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _load() async {
    final user = _db.auth.currentUser;
    if (user == null) return;
    try {
      final baby = await _db.from('babies').select().eq('user_id', user.id)
          .order('created_at', ascending: false).limit(1).maybeSingle();
      final latest = await _db.from('baby_measurements').select().eq('user_id', user.id)
          .order('measured_at', ascending: false).limit(1).maybeSingle();
      if (mounted) setState(() { _baby = baby; _latest = latest; });
    } catch (e) {
      _say('Could not load baby details: $e');
    }
  }

  String get _age {
    final born = DateTime.tryParse(_baby?['date_of_birth'] ?? '');
    if (born == null) return '';
    final days = DateTime.now().difference(born).inDays;
    return days < 61 ? '${days ~/ 7} weeks old' : '${days ~/ 30.44} months old';
  }

  // Small pop-up with one text box per field. Returns null if cancelled.
  Future<List<String>?> _ask(String title, Map<String, String> fields) {
    final boxes = [for (final v in fields.values) TextEditingController(text: v)];
    final labels = fields.keys.toList();
    return showDialog<List<String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < boxes.length; i++)
              TextField(controller: boxes[i], decoration: InputDecoration(labelText: labels[i])),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, [for (final b in boxes) b.text.trim()]),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _editBaby() async {
    final user = _db.auth.currentUser;
    if (user == null) return _say('Please log in first');
    final v = await _ask('Baby details', {
      'Name': '${_baby?['name'] ?? ''}',
      'Date of birth (YYYY-MM-DD)': '${_baby?['date_of_birth'] ?? ''}',
      'Birth weight in kg (optional)': '${_baby?['birth_weight_kg'] ?? ''}',
    });
    if (v == null) return;
    if (v[0].isEmpty || DateTime.tryParse(v[1]) == null) {
      return _say('Enter a name and a date like 2026-10-05');
    }
    final data = {
      'user_id': user.id,
      'name': v[0],
      'date_of_birth': v[1],
      'birth_weight_kg': double.tryParse(v[2]),
    };
    try {
      if (_baby == null) {
        await _db.from('babies').insert(data);
      } else {
        await _db.from('babies').update(data).eq('id', _baby!['id']);
      }
      await _load();
    } catch (e) {
      _say('Could not save: $e');
    }
  }

  Future<void> _addMeasurement() async {
    final user = _db.auth.currentUser;
    if (user == null) return _say('Please log in first');
    final v = await _ask('New measurement',
        {'Weight (kg)': '', 'Height (cm)': '', 'Head (cm)': ''});
    if (v == null) return;
    final n = v.map(double.tryParse).toList();
    if (n.every((x) => x == null)) return _say('Enter at least one number');
    try {
      await _db.from('baby_measurements').insert({
        'user_id': user.id,
        'weight_kg': n[0],
        'height_cm': n[1],
        'head_cm': n[2],
      });
      await _load();
    } catch (e) {
      _say('Could not save: $e');
    }
  }

  String _value(String key, String unit) =>
      _latest?[key] == null ? '-' : '${_latest![key]} $unit';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF7F9),
      appBar: AppBar(
        backgroundColor: Colors.pinkAccent,
        title: const Text(
          'Baby Development Monitoring',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Baby Summary Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 28,
                    backgroundColor: Color(0xFFFCE4EC),
                    child: Icon(Icons.child_care, size: 32, color: Colors.pinkAccent),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _baby == null ? 'Add your baby' : _baby!['name'],
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(_baby == null ? 'No details yet' : _age),
                    ],
                  ),
                  ),
                  IconButton(
                    onPressed: _editBaby,
                    tooltip: 'Edit baby details',
                    icon: const Icon(Icons.edit, color: Colors.pinkAccent),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Growth Metrics Row
            const Text(
              'Latest Growth Measurements',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _buildMetricCard('Weight', _value('weight_kg', 'kg'), Icons.monitor_weight, Colors.blue),
                const SizedBox(width: 10),
                _buildMetricCard('Height', _value('height_cm', 'cm'), Icons.height, Colors.purple),
                const SizedBox(width: 10),
                _buildMetricCard('Head', _value('head_cm', 'cm'), Icons.face, Colors.orange),
              ],
            ),
            const SizedBox(height: 20),
            const SizedBox(height: 10),
            Center(
              child: FilledButton.icon(
                onPressed: _addMeasurement,
                style: FilledButton.styleFrom(backgroundColor: Colors.pinkAccent),
                icon: const Icon(Icons.add),
                label: const Text('Add measurement'),
              ),
            ),
            const SizedBox(height: 20),

            // Developmental Milestones Checklist
            const Text(
              'Developmental Milestones',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ..._milestones.map((item) {
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: CheckboxListTile(
                  activeColor: Colors.pinkAccent,
                  title: Text(
                    item.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('Target Age: ${item.age}'),
                  value: item.done,
                  onChanged: (val) {
                    setState(() {
                      item.done = val ?? false;
                    });
                  },
                ),
              );
            }),
            const SizedBox(height: 20),

            // Cross-Feature Link to Caregiver Profile
            const Text(
              'Need Postpartum & Infant Support?',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFFCE4EC),
                  child: Icon(Icons.medical_services, color: Colors.pinkAccent),
                ),
                title: const Text(
                  'Consult Caregiver',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text('Certified Confinement & Infant Care Specialist'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ProfileScreen(),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}