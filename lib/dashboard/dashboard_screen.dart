// Home Dashboard Screen - MetaFour Caregiver & Parent App
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dashboard_widgets.dart';
import '../screens/parents/baby_development_screen.dart';
import '../screens/caregiver/caregiver_marketplace.dart';
import '../screens/parents/mom_intake_form_screen.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback? onOpenCommunity;

  const DashboardScreen({Key? key, this.onOpenCommunity}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _hasCompletedIntakeForm = false;

  @override
  void initState() {
    super.initState();
    _checkIntakeFormStatus();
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
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => MomIntakeFormScreen(
                isMandatory: true,
                onCompleted: () {
                  setState(() => _hasCompletedIntakeForm = true);
                },
              ),
            ),
          );
        });
      }
    } catch (e) {
      debugPrint('Error checking intake form status: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F6F0),
      appBar: AppBar(
        backgroundColor: Colors.pinkAccent,
        title: const Text(
          'HiMommy! Dashboard',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const DashboardWelcomeBanner(
              userName: 'Mommy',
              pregnancyWeek: 24,
            ),
            const SizedBox(height: 20),

            const Text(
              'Daily Tracking',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            const Row(
              children: [
                Expanded(
                  child: DashboardStatCard(
                    title: 'Kick Count',
                    value: '8 kicks',
                    icon: Icons.favorite,
                    color: Colors.redAccent,
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: DashboardStatCard(
                    title: 'Weight',
                    value: '58.5 kg',
                    icon: Icons.monitor_weight,
                    color: Colors.blueAccent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            const Text(
              'Quick Actions',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            DashboardActionButton(
              title: 'Mom Health & Intake Form',
              subtitle: 'Update allergies, history & export PDF for doctor',
              icon: Icons.description_outlined,
              color: const Color(0xFFD85C8A),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MomIntakeFormScreen(
                      isMandatory: false,
                      onCompleted: () {
                        setState(() => _hasCompletedIntakeForm = true);
                      },
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),

            DashboardActionButton(
              title: 'Infant Growth Monitor',
              subtitle: 'Track height, weight & milestones',
              icon: Icons.child_care,
              color: Colors.purple,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const BabyDevelopmentScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),

            DashboardActionButton(
              title: 'Book Confinement Care',
              subtitle: 'Find verified confinement ladies',
              icon: Icons.medical_services,
              color: Colors.teal,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CaregiverMarketplaceScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),

            DashboardActionButton(
              title: 'Community',
              subtitle: 'Connect with other parents',
              icon: Icons.forum,
              color: Colors.orange,
              onTap: () => widget.onOpenCommunity?.call(),
            ),
          ],
        ),
      ),
    );
  }
}