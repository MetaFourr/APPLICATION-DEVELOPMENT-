import 'package:flutter/material.dart';

class GetReadyToCareScreen extends StatefulWidget {
  const GetReadyToCareScreen({super.key});

  @override
  State<GetReadyToCareScreen> createState() => _GetReadyToCareScreenState();
}

class _GetReadyToCareScreenState extends State<GetReadyToCareScreen> {
  // 4 = Account tab selected by default
  int _selectedIndex = 4;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8FA), // Very soft pink background
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row with back arrow and title
              Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back,
                      color: Color(0xFFB05675),
                    ),
                    onPressed: () {
                      Navigator.maybePop(context);
                    },
                  ),
                  const SizedBox(width: 4),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ACCOUNT SETUP · 8 JAN 2027',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                          color: Color(0xFF9E6B7C),
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Get ready to care',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF3D2C33),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Top pink status banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDE4EC), // Main soft pink card
                  border: Border.all(color: const Color(0xFFF5CAD8)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Application in review',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFA64D6D),
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      "You're almost ready, Amelia",
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF3D2C33),
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Contact details confirmed. Your documents were submitted on 8 Jan 2027.',
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: Color(0xFF5E444E),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // Checklist section title
              const Text(
                'Your verification checklist',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF3D2C33),
                ),
              ),

              const SizedBox(height: 10),

              // Checklist card
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xFFF0D7E0)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    _buildChecklistItem(
                      title: 'Email & mobile',
                      subtitle: 'Both contact methods confirmed',
                      status: 'Complete',
                      isComplete: true,
                    ),
                    const Divider(height: 1, color: Color(0xFFF5E6EB)),
                    _buildChecklistItem(
                      title: 'Identity document',
                      subtitle: 'ID and selfie submitted · private',
                      status: 'In review',
                    ),
                    const Divider(height: 1, color: Color(0xFFF5E6EB)),
                    _buildChecklistItem(
                      title: 'Training credentials',
                      subtitle: 'Confinement care certificate uploaded',
                      status: 'In review',
                    ),
                    const Divider(height: 1, color: Color(0xFFF5E6EB)),
                    _buildChecklistItem(
                      title: 'Professional references',
                      subtitle: '2 references provided',
                      status: 'In review',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Info Box 1
              _buildInfoBox(
                title: 'Approval is required',
                message:
                    "You can prepare your profile and availability now, but cannot accept service requests until your application is approved. We'll notify you after review.",
              ),

              const SizedBox(height: 12),

              // Info Box 2
              _buildInfoBox(
                title: 'Non-medical care',
                message:
                    'These sample identity, training and reference checks are not medical credentials or a clinical licence. They do not authorise medical treatment.',
              ),

              const SizedBox(height: 18),

              // Button 1: Review submitted details
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: const BorderSide(
                      color: Color(0xFFE3B8C7),
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Opening submitted details...'),
                      ),
                    );
                  },
                  child: const Text(
                    'Review submitted details',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF3D2C33),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // Button 2: Contact verification support
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: const BorderSide(
                      color: Color(0xFFE3B8C7),
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Contacting verification support...'),
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.help_outline,
                    size: 18,
                    color: Color(0xFFB05675),
                  ),
                  label: const Text(
                    'Contact verification support',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF3D2C33),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Small footnote text
              const Text(
                "Flow continues after sample approval on 9 Jan 2027. Later screens show Amelia's approved account.",
                style: TextStyle(
                  fontSize: 11,
                  height: 1.4,
                  color: Color(0xFF826771),
                ),
              ),

              const SizedBox(height: 10),
            ],
          ),
        ),
      ),

      // Bottom navigation bar
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFFA64D6D),
        unselectedItemColor: const Color(0xFF7D616B),
        selectedFontSize: 11,
        unselectedFontSize: 11,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.inbox_outlined),
            label: 'Requests',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today_outlined),
            label: 'Schedule',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            label: 'Chat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.restaurant_outlined),
            label: 'Meals',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Account',
          ),
        ],
      ),
    );
  }

  // Helper method for each checklist row
  Widget _buildChecklistItem({
    required String title,
    required String subtitle,
    required String status,
    bool isComplete = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF3D2C33),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF7D616B),
                  ),
                ),
              ],
            ),
          ),
          Text(
            status,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: isComplete
                  ? const Color(0xFFD6336C) // Brighter pink for Complete
                  : const Color(0xFFB05675), // Muted pink for In review
            ),
          ),
        ],
      ),
    );
  }

  // Helper method for the two grey/pink info boxes
  Widget _buildInfoBox({
    required String title,
    required String message,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9EDF1),
        border: Border.all(color: const Color(0xFFEDD6DE)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.info_outline,
              size: 18,
              color: Color(0xFFA64D6D),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF3D2C33),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: Color(0xFF634952),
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