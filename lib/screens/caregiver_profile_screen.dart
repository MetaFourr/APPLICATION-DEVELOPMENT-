import 'package:flutter/material.dart';

class CaregiverProfileScreen extends StatelessWidget {
  final String caregiverName;
  final String initials;
  final String specialty;
  final String rate;

  const CaregiverProfileScreen({
    super.key,
    this.caregiverName = 'Certified Caregiver',
    this.initials = 'CG',
    this.specialty = 'Certified Postpartum & Newborn Specialist • 6 yrs exp',
    this.rate = 'RM 35/hr',
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F6F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFF5B7566),
        title: const Text(
          'Caregiver Profile',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: CircleAvatar(
                  radius: 30,
                  backgroundColor: const Color(0xFF5B7566),
                  child: Text(
                    initials,
                    style: const TextStyle(color: Colors.white, fontSize: 20),
                  ),
                ),
                title: Text(
                  caregiverName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  '$specialty\n⭐ 4.9 (42 Reviews) • $rate\nAvailability: Mon–Sat • 8:00 AM – 6:00 PM',
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'About Caregiver',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Experienced pediatric and postpartum caregiver specializing in newborn sleep routines, feeding support, and early milestone stimulation.',
            ),
            const SizedBox(height: 16),
            const Text(
              'Certifications & Location',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: const [
                Chip(
                  avatar: Icon(Icons.location_on, size: 16, color: Color(0xFF5B7566)),
                  label: Text('Johor Bahru'),
                ),
                Chip(label: Text('Infant CPR Certified')),
                Chip(label: Text('Newborn Care')),
                Chip(label: Text('First Aid')),
                Chip(label: Text('Bilingual (EN/BM)')),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5B7566),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Booking request sent to caregiver'),
                    ),
                  );
                },
                child: const Text(
                  'Request Caregiver',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}