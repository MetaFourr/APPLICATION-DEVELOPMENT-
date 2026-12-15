import 'package:flutter/material.dart';

class AppColor {
  AppColor._();

  // Aesthetic Soft Rose & Blush Palette
  static const Color bgColor = Color(0xFFFFF7F8);
  static const Color cardColor = Color(0xFFFFFFFF);
  static const Color borderColor = Color(0xFFF6DFE4);
  static const Color primaryPink = Color(0xFFD95D78);
  static const Color softPink = Color(0xFFFDECEF);
  static const Color accentPeach = Color(0xFFFFF0EB);
  static const Color textPrimary = Color(0xFF2A1B20);
  static const Color textSecondary = Color(0xFF856B72);

  // Accent Icon Badges & Gradients
  static const Color coralAccent = Color(0xFFE07A5F);
  static const Color lavenderBg = Color(0xFFF3ECFF);
  static const Color lavenderIcon = Color(0xFF8B68C7);
  static const Color skyBg = Color(0xFFE8F4F8);
  static const Color skyIcon = Color(0xFF4A90A4);

  static const LinearGradient avatarGradient = LinearGradient(
    colors: [Color(0xFFF39EB1), primaryPink],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient profileCardGradient = LinearGradient(
    colors: [cardColor, Color(0xFFFFF0F3)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}