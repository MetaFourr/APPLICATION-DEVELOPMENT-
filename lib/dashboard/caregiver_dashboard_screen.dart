import 'package:flutter/material.dart';
import 'caregiver_home_dashboard.dart';

class CaregiverDashboardScreen extends StatelessWidget {
  final String caregiverName;

  const CaregiverDashboardScreen({
    super.key,
    this.caregiverName = 'Caregiver',
  });

  @override
  Widget build(BuildContext context) {
    return CaregiverHomeDashboard(
      caregiverName: caregiverName,
      isVerified: false,
      onOpenVerification: () {
        // TODO: Navigate to verification screen
      },
      onOpenSchedule: () {
        // TODO: Navigate to schedule screen
      },
      onOpenChat: () {
        // TODO: Navigate to chat screen
      },
      onOpenMeals: () {
        // TODO: Navigate to meals plan screen
      },
      onOpenAccount: () {
        // TODO: Navigate to account screen
      },
    );
  }
}