import 'package:flutter/material.dart';

// 1. Simple data model matching your database fields
class Caregiver {
  final String id;
  final String name;
  final String location;
  final int yearsExperience;
  final bool isVerified;
  final double rating;
  final int reviewCount;
  final List<String> languages;
  final int pricePerPackage;
  final String durationText;
  final String availableFrom;
  final bool isSample;

  Caregiver({
    required this.id,
    required this.name,
    required this.location,
    required this.yearsExperience,
    this.isVerified = false,
    this.rating = 0.0,
    this.reviewCount = 0,
    required this.languages,
    required this.pricePerPackage,
    this.durationText = '28 days · live-in care',
    required this.availableFrom,
    this.isSample = false,
  });

  // Helper to get initials (e.g., "Amelia Wong" -> "AW")
  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  // Easy conversion when you connect Firebase Firestore or Supabase later:
  // factory Caregiver.fromMap(String id, Map<String, dynamic> data) { ... }
}

class CaregiverMarketplaceScreen extends StatefulWidget {
  const CaregiverMarketplaceScreen({super.key});

  @override
  State<CaregiverMarketplaceScreen> createState() =>
      _CaregiverMarketplaceScreenState();
}

class _CaregiverMarketplaceScreenState
    extends State<CaregiverMarketplaceScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedLocation = 'Klang Valley';
  String _selectedDate = 'Any date';

  // Custom pink theme colors (matching LoginScreen & SignUpScreen)
  static const Color primaryPink = Color(0xFFD86C88); // Warm rose pink
  static const Color lightPinkBg = Color(0xFFFDF2F5); // Soft blush tint
  static const Color pageBg = Color(0xFFFFFAFB); // Ultra-soft blush off-white
  static const Color borderPink = Color(0xFFF3C6D3); // Gentle pink border
  static const Color textDark = Color(0xFF1F2937);
  static const Color textMuted = Color(0xFF7A636A); // Warm dusty rose-grey

  // Temporary dummy data — replace this list with your database stream later
  final List<Caregiver> _allCaregivers = [
    Caregiver(
      id: '1',
      name: 'Amelia Wong',
      location: 'Petaling Jaya',
      yearsExperience: 12,
      isVerified: true,
      rating: 4.9,
      reviewCount: 32,
      languages: ['English', 'Mandarin', 'Cantonese'],
      pricePerPackage: 6800,
      availableFrom: 'Feb 2027',
      isSample: true,
    ),
    Caregiver(
      id: '2',
      name: 'Rosa Devi',
      location: 'Kuala Lumpur',
      yearsExperience: 8,
      isVerified: true,
      rating: 4.8,
      reviewCount: 24,
      languages: ['English', 'Malay', 'Tamil'],
      pricePerPackage: 6200,
      availableFrom: 'Mar 2027',
      isSample: true,
    ),
  ];

  // Basic search filtering
  List<Caregiver> get _filteredCaregivers {
    final query = _searchController.text.toLowerCase();
    if (query.isEmpty) return _allCaregivers;

    return _allCaregivers.where((c) {
      final matchesName = c.name.toLowerCase().contains(query);
      final matchesLoc = c.location.toLowerCase().contains(query);
      final matchesLang =
          c.languages.any((lang) => lang.toLowerCase().contains(query));
      return matchesName || matchesLoc || matchesLang;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final caregivers = _filteredCaregivers;

    return Scaffold(
      backgroundColor: pageBg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  // Top Header Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'VERIFIED CONFINEMENT CARE',
                            style: TextStyle(
                              fontSize: 11,
                              letterSpacing: 1.1,
                              fontWeight: FontWeight.w600,
                              color: primaryPink,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Find your caregiver',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: textDark,
                            ),
                          ),
                        ],
                      ),
                      // Saved / Wishlist Icon Button
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: borderPink),
                        ),
                        child: IconButton(
                          icon: const Icon(
                            Icons.favorite_border,
                            color: primaryPink,
                          ),
                          onPressed: () {
                            // Navigate to saved caregivers
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Search Bar
                  TextField(
                    controller: _searchController,
                    cursorColor: primaryPink,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Name, language or location',
                      hintStyle: const TextStyle(
                        color: Color(0xFF9E888F),
                        fontSize: 14,
                      ),
                      prefixIcon: const Icon(
                        Icons.search,
                        color: primaryPink,
                        size: 20,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: borderPink),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: primaryPink,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Filter Chips Row
                  Row(
                    children: [
                      _buildFilterButton(
                        label: _selectedLocation,
                        icon: Icons.keyboard_arrow_down,
                        onTap: () {
                          // Open location picker
                        },
                      ),
                      const SizedBox(width: 8),
                      _buildFilterButton(
                        label: _selectedDate,
                        icon: Icons.keyboard_arrow_down,
                        onTap: () {
                          // Open date picker
                        },
                      ),
                      const SizedBox(width: 8),
                      _buildFilterButton(
                        label: 'Filters',
                        icon: Icons.tune,
                        onTap: () {
                          // Open filter bottom sheet
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Disclaimer Banner
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: lightPinkBg,
                      borderRadius: BorderRadius.circular(12),
                      border:
                          Border.all(color: borderPink.withValues(alpha: 0.6)),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          size: 18,
                          color: primaryPink,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Fictional sample profiles. Badges illustrate proposed identity, training & reference checks.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: textMuted,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Section Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Care you can get to know',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: textDark,
                        ),
                      ),
                      Text(
                        '${caregivers.length} caregivers',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: primaryPink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Caregiver Cards List
                  ...caregivers.map((caregiver) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _CaregiverCard(
                          caregiver: caregiver,
                          onTap: () {
                            // Navigate to Caregiver Detail Page
                          },
                        ),
                      )),

                  const SizedBox(height: 8),
                  const Text(
                    'Compare experience, availability and care preferences.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: textMuted,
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

  Widget _buildFilterButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderPink),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: textDark,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(icon, size: 16, color: primaryPink),
            ],
          ),
        ),
      ),
    );
  }
}

// 2. Reusable Caregiver Card Widget
class _CaregiverCard extends StatelessWidget {
  final Caregiver caregiver;
  final VoidCallback onTap;

  // Matching theme constants
  static const Color primaryPink = Color(0xFFD86C88);
  static const Color lightPinkBg = Color(0xFFFDF2F5);
  static const Color borderPink = Color(0xFFF3C6D3);
  static const Color textDark = Color(0xFF1F2937);
  static const Color textMuted = Color(0xFF7A636A);

  const _CaregiverCard({
    required this.caregiver,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderPink.withValues(alpha: 0.85)),
          boxShadow: [
            BoxShadow(
              color: primaryPink.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Avatar, Name, Experience, Chevron
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: lightPinkBg,
                  child: Text(
                    caregiver.initials,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: primaryPink,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        caregiver.name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${caregiver.location} · ${caregiver.yearsExperience} years experience',
                        style: const TextStyle(
                          fontSize: 13,
                          color: textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: primaryPink),
              ],
            ),
            const SizedBox(height: 12),

            // Badges Row
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (caregiver.isVerified)
                  _buildBadge(
                    icon: Icons.verified_outlined,
                    text: 'Verified profile',
                    bgColor: lightPinkBg,
                    textColor: primaryPink,
                  ),
                _buildBadge(
                  icon: Icons.star_rounded,
                  text: '${caregiver.rating} (${caregiver.reviewCount})',
                  bgColor: const Color(0xFFFFF7EC),
                  textColor: const Color(0xFFB4690E),
                ),
                if (caregiver.isSample)
                  const Text(
                    'Sample',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF9E888F),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Languages
            Text(
              caregiver.languages.join(' · '),
              style: const TextStyle(
                fontSize: 13,
                color: textMuted,
              ),
            ),
            const SizedBox(height: 14),

            // Bottom Row: Price & Availability
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'RM ${_formatPrice(caregiver.pricePerPackage)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      caregiver.durationText,
                      style: const TextStyle(
                        fontSize: 12,
                        color: textMuted,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Available ${caregiver.availableFrom}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: textMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Row(
                      children: [
                        Text(
                          'View profile',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: primaryPink,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward,
                          size: 15,
                          color: primaryPink,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBadge({
    required IconData icon,
    required String text,
    required Color bgColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: textColor),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  String _formatPrice(int price) {
    return price.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
        );
  }
}