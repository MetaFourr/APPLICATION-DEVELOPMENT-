import 'package:flutter/material.dart';

class CaregiverDashboardScreen extends StatelessWidget {
  final String caregiverName;

  const CaregiverDashboardScreen({
    super.key,
    this.caregiverName = 'Caregiver',
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F6F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFF5B7566),
        title: const Text(
          'Caregiver Dashboard',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Welcome, $caregiverName',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _statCard('Active Bookings', '3'),
                const SizedBox(width: 12),
                _statCard('Pending Requests', '2'),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Upcoming Care Sessions',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                children: const [
                  Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.child_care,
                        color: Color(0xFF5B7566),
                      ),
                      title: Text('Amina Binti Ahmad — Newborn Care'),
                      subtitle: Text(
                        'Today • 2:00 PM - 6:00 PM • Johor Bahru',
                      ),
                      trailing: Chip(label: Text('Confirmed')),
                    ),
                  ),
                  Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.schedule,
                        color: Color(0xFF5B7566),
                      ),
                      title: Text('Sarah Tan — Postpartum Support'),
                      subtitle: Text('Tomorrow • 9:00 AM - 1:00 PM'),
                      trailing: Chip(label: Text('Pending')),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _statCard(String title, String count) {
    return Expanded(
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(
                count,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF5B7566),
                ),
              ),
              const SizedBox(height: 4),
              Text(title, style: const TextStyle(fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }
}
