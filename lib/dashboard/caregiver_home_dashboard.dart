import 'package:flutter/material.dart';

class CaregiverHomeDashboard extends StatefulWidget {
  final String caregiverName;
  final bool isVerified;
  final VoidCallback? onOpenVerification;
  final VoidCallback? onOpenSchedule;
  final VoidCallback? onOpenChat;
  final VoidCallback? onOpenMeals;
  final VoidCallback? onOpenAccount;

  const CaregiverHomeDashboard({
    super.key,
    this.caregiverName = 'anisah',
    this.isVerified = false,
    this.onOpenVerification,
    this.onOpenSchedule,
    this.onOpenChat,
    this.onOpenMeals,
    this.onOpenAccount,
  });

  @override
  State<CaregiverHomeDashboard> createState() => _CaregiverHomeDashboardState();
}

class _CaregiverHomeDashboardState extends State<CaregiverHomeDashboard> {
  // Same pastel pink palette as Parent Dashboard
  static const Color _bgBlush = Color(0xFFFCEEF2);
  static const Color _cardPastel = Color(0xFFFDE8EF);
  static const Color _rosePrimary = Color(0xFFD85A82);
  static const Color _roseDark = Color(0xFF9E3A60);
  static const Color _borderPink = Color(0xFFF0C2D1);
  static const Color _textDark = Color(0xFF3E2630);
  static const Color _textMuted = Color(0xFF8C6B78);
  static const Color _onRoseLight = Color(0xFFFFF0F5);

  bool _isAvailable = true;

  // Sample requests (can be connected to Supabase later)
 // Sample requests (can be connected to Supabase later)
  final _pendingRequests = [
    {
      'parent': 'Puan Aisyah',
      'service': 'Postpartum Confinement Care (14 days)',
      'date': 'Starts 12 Jan 2027 · Johor Bahru',
      'rate': 'RM 180 / day',
    },
    {
      'parent': 'Nurul Huda',
      'service': 'Newborn Bath & Massage Session',
      'date': '9 Jan 2027 · 10:00 AM',
      'rate': 'RM 95',
    },
  ];

  // Sample schedule for today
  final _todaySchedule = [
    {
      'time': '09:00 AM',
      'parent': 'Siti Rahmah',
      'task': 'Herbal bath, tungku & lactation meal prep',
    },
    {
      'time': '02:30 PM',
      'parent': 'Farah Nadia',
      'task': 'Newborn check-in & baby massage',
    },
  ];

  void _handleRequest(int index, bool accepted) {
    final name = _pendingRequests[index]['parent'] ?? 'Parent';
    setState(() {
      _pendingRequests.removeAt(index);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: _roseDark,
        content: Text(
          accepted
              ? 'Accepted request from $name'
              : 'Declined request from $name',
          style: const TextStyle(color: _onRoseLight),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgBlush,
      appBar: AppBar(
        backgroundColor: _rosePrimary,
        elevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'HiMommy! Care',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: _onRoseLight,
                letterSpacing: -0.3,
              ),
            ),
            Text(
              'Caregiver Dashboard',
              style: TextStyle(
                fontSize: 11.5,
                color: Color(0xFFFFDCE8),
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _cardPastel,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _borderPink),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _isAvailable ? Colors.green : _textMuted,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  _isAvailable ? 'Available' : 'Paused',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _roseDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Pink Hero Greeting Card + Availability Switch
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
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Welcome back, ${widget.caregiverName} 👋',
                                style: const TextStyle(
                                  color: _onRoseLight,
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _isAvailable
                                    ? 'You are visible to parents looking for confinement care.'
                                    : 'Availability paused. Toggle on to receive new requests.',
                                style: const TextStyle(
                                  color: Color(0xFFFFE4EE),
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Switch(
                          value: _isAvailable,
                          activeColor: _roseDark,
                          activeTrackColor: _cardPastel,
                          onChanged: (val) =>
                              setState(() => _isAvailable = val),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 2. Verification Banner (links to "Get ready to care" screen)
                  if (!widget.isVerified)
                    InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: widget.onOpenVerification,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _cardPastel,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: _rosePrimary, width: 1.2),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _rosePrimary.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.verified_user_outlined,
                                color: _roseDark,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Application in review',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: _roseDark,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Tap to upload remaining verification documents.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: _textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: _roseDark,
                            ),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: 18),

                  // 3. Stats Summary Row
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          label: 'Requests',
                          value: '${_pendingRequests.length}',
                          icon: Icons.inbox_rounded,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatCard(
                          label: "Today's Visits",
                          value: '${_todaySchedule.length}',
                          icon: Icons.event_available_rounded,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: _StatCard(
                          label: 'Earnings',
                          value: 'RM 1,450',
                          icon: Icons.account_balance_wallet_outlined,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 22),

                  // 4. Pending Service Requests
                  const Text(
                    'Pending Service Requests',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: _textDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_pendingRequests.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: _cardPastel,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: _borderPink),
                      ),
                      child: const Text(
                        'No pending requests right now.',
                        style: TextStyle(color: _textMuted, fontSize: 13),
                      ),
                    )
                  else
                    ...List.generate(_pendingRequests.length, (i) {
                      final req = _pendingRequests[i];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: _cardPastel,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: _borderPink),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  req['parent']!,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: _textDark,
                                  ),
                                ),
                                Text(
                                  req['rate']!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: _roseDark,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              req['service']!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: _textDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              req['date']!,
                              style: const TextStyle(
                                fontSize: 12,
                                color: _textMuted,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: _roseDark,
                                      side: const BorderSide(color: _borderPink),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    onPressed: () => _handleRequest(i, false),
                                    child: const Text('Decline'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: _rosePrimary,
                                      foregroundColor: _onRoseLight,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    onPressed: () => _handleRequest(i, true),
                                    child: const Text('Accept'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),

                  const SizedBox(height: 18),

                  // 5. Today's Schedule
                  const Text(
                    "Today's Schedule",
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: _textDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ..._todaySchedule.map(
                    (item) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _cardPastel,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: _borderPink),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: _rosePrimary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              item['time']!,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _roseDark,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item['parent']!,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: _textDark,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item['task']!,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: _textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // 6. Quick Actions (2x2 Grid)
                  const Text(
                    'Quick Actions',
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
                        child: _ActionTile(
                          title: 'Schedule',
                          icon: Icons.calendar_month_rounded,
                          onTap: widget.onOpenSchedule,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _ActionTile(
                          title: 'Chat',
                          icon: Icons.chat_bubble_outline_rounded,
                          onTap: widget.onOpenChat,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _ActionTile(
                          title: 'Meals Plan',
                          icon: Icons.restaurant_rounded,
                          onTap: widget.onOpenMeals,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _ActionTile(
                          title: 'Account',
                          icon: Icons.person_outline_rounded,
                          onTap: widget.onOpenAccount,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFDE8EF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF0C2D1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF9E3A60), size: 20),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF3E2630),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              color: Color(0xFF8C6B78),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback? onTap;

  const _ActionTile({
    required this.title,
    required this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFFDE8EF),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFF0C2D1)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFD85A82).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: const Color(0xFF9E3A60), size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF3E2630),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}