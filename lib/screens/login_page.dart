import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart'; // Accesses `supabase` and `MainNavigation`
import '../dashboard/caregiver_dashboard_screen.dart';
import 'signup_page.dart';
import 'caregiver/caregiver_onboarding_screen.dart';
import 'parents/mom_intake_form_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Form controllers
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // State variables
  bool _obscurePassword = true;
  bool _isLoading = false;
  int _selectedRoleIndex = 0; // 0: Parent, 1: Confinement caregiver

  // Custom pink theme colors (matching signup_page.dart)
  static const Color primaryPink = Color(0xFFD86C88); // Warm rose pink
  static const Color softPeachBg = Color(0xFFFFF6F2); // Warm cream/peach tint
  static const Color lightPinkBg = Color(0xFFFDF2F5); // Soft blush tint
  static const Color borderPink = Color(0xFFF3C6D3); // Gentle pink border
  static const Color textDark = Color(0xFF1F2937);

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool get _isCaregiver => _selectedRoleIndex == 1;

  String get _selectedRole {
    return _selectedRoleIndex == 0 ? 'parent' : 'confinement_caregiver';
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your email and password.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final AuthResponse response = await supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      final user = response.user;
      if (user != null) {
        // Fetch role, verification_status, and has_completed_intake from profiles
        final profile = await supabase
            .from('profiles')
            .select('role, verification_status, has_completed_intake')
            .eq('id', user.id)
            .single();

        final role = profile['role'] ?? 'parent';
        final verificationStatus = profile['verification_status'] ?? 'in_review';
        final hasCompletedIntake = profile['has_completed_intake'] == true;

        if (!mounted) return;

        // Make sure the selected toggle matches the account's actual role
        if (role != _selectedRole) {
          await supabase.auth.signOut();
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                role == 'confinement_caregiver'
                    ? 'This account is a Caregiver account. Please switch the toggle to Confinement caregiver.'
                    : 'This account is a Parent account. Please switch the toggle to Parent.',
              ),
            ),
          );
          return;
        }

        if (role == 'confinement_caregiver') {
          if (verificationStatus == 'approved') {
            // Approved caregiver -> Caregiver Dashboard
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const CaregiverDashboardScreen(),
              ),
            );
          } else {
            // Unverified / in_review caregiver -> Onboarding Checklist
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const GetReadyToCareScreen(),
              ),
            );
          }
        } else {
          // Parent
          if (!hasCompletedIntake) {
            // First-time parent login -> MomIntakeFormScreen
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => MomIntakeFormScreen(
                  isMandatory: true,
                  onCompleted: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const MainNavigation(),
                      ),
                    );
                  },
                ),
              ),
            );
          } else {
            // Returning parent -> Parent main app / dashboard
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const MainNavigation(),
              ),
            );
          }
        }
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unexpected error: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              softPeachBg,
              Colors.white,
              lightPinkBg,
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 18.0),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 12),

                    // Top Logo & Branding Header
                    Center(
                      child: Column(
                        children: [
                          Container(
                            width: 96,
                            height: 96,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: lightPinkBg,
                              shape: BoxShape.circle,
                              border: Border.all(color: borderPink, width: 1.5),
                              boxShadow: [
                                BoxShadow(
                                  color: primaryPink.withValues(alpha: 0.14),
                                  blurRadius: 18,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: CustomPaint(
                              painter: _MotherBabyLogoPainter(
                                primaryColor: primaryPink,
                                accentColor: const Color(0xFFF7D6C4),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'HiMommy!',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: textDark,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Support for every new chapter.',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Elevated form card
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: borderPink.withValues(alpha: 0.7)),
                        boxShadow: [
                          BoxShadow(
                            color: primaryPink.withValues(alpha: 0.08),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Title section
                          const Text(
                            'Welcome back',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: textDark,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Log in to continue to your HiMommy! account.',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey,
                              height: 1.3,
                            ),
                          ),

                          const SizedBox(height: 22),

                          // Role Toggle
                          _buildInputLabel('Log in as'),
                          const SizedBox(height: 8),
                          _buildSegmentedToggle(
                            options: const ['Parent', 'Confinement caregiver'],
                            selectedIndex: _selectedRoleIndex,
                            onSelect: (index) {
                              setState(() {
                                _selectedRoleIndex = index;
                              });
                            },
                          ),

                          const SizedBox(height: 18),

                          // Email address input
                          _buildInputLabel('Email address'),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _emailController,
                            cursorColor: primaryPink,
                            keyboardType: TextInputType.emailAddress,
                            decoration: _inputDecoration(
                              hintText: _isCaregiver ? 'amelia@example.com' : 'you@example.com',
                              suffixIcon: const Icon(
                                Icons.mail_outline,
                                color: Colors.grey,
                                size: 20,
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Password input
                          _buildInputLabel('Password'),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _passwordController,
                            cursorColor: primaryPink,
                            obscureText: _obscurePassword,
                            decoration: _inputDecoration(
                              hintText: 'Enter your password',
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: Colors.grey,
                                  size: 20,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                            ),
                          ),

                          const SizedBox(height: 24),

                          // Log In Button
                          SizedBox(
                            height: 48,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _handleLogin,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryPink,
                                disabledBackgroundColor: primaryPink.withValues(alpha: 0.45),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      _isCaregiver
                                          ? 'Log in as caregiver'
                                          : 'Log in as parent',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Don't have an account? Sign up
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          "Don't have an account? ",
                          style: TextStyle(color: Colors.grey, fontSize: 14),
                        ),
                        GestureDetector(
                          onTap: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const SignUpScreen(),
                              ),
                            );
                          },
                          child: const Text(
                            'Sign up',
                            style: TextStyle(
                              color: primaryPink,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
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
      ),
    );
  }

  Widget _buildInputLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: textDark,
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFFFFFBFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: borderPink, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: primaryPink, width: 1.5),
      ),
    );
  }

  Widget _buildSegmentedToggle({
    required List<String> options,
    required int selectedIndex,
    required Function(int) onSelect,
  }) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: lightPinkBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderPink.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: List.generate(options.length, (index) {
          final isSelected = selectedIndex == index;
          return Expanded(
            child: GestureDetector(
              onTap: () => onSelect(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? primaryPink : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: primaryPink.withValues(alpha: 0.22),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : [],
                ),
                child: Center(
                  child: Text(
                    options[index],
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      color: isSelected ? Colors.white : Colors.grey.shade700,
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _MotherBabyLogoPainter extends CustomPainter {
  final Color primaryColor;
  final Color accentColor;

  const _MotherBabyLogoPainter({
    required this.primaryColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final fillMother = Paint()..color = primaryColor.withValues(alpha: 0.88);
    final fillBaby = Paint()..color = accentColor;
    final strokePaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    // Mother head
    canvas.drawCircle(Offset(w * 0.44, h * 0.29), w * 0.13, fillMother);

    // Mother shoulders/embrace arc
    final motherBody = Path()
      ..moveTo(w * 0.18, h * 0.86)
      ..quadraticBezierTo(w * 0.20, h * 0.48, w * 0.46, h * 0.46)
      ..quadraticBezierTo(w * 0.74, h * 0.48, w * 0.80, h * 0.82)
      ..close();
    canvas.drawPath(motherBody, fillMother);

    // Baby head & cradled body
    canvas.drawCircle(Offset(w * 0.62, h * 0.56), w * 0.11, fillBaby);
    canvas.drawCircle(Offset(w * 0.62, h * 0.56), w * 0.11, strokePaint);

    final babyBody = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.42, h * 0.64, w * 0.34, h * 0.16),
      const Radius.circular(12),
    );
    canvas.drawRRect(babyBody, fillBaby);
    canvas.drawRRect(babyBody, strokePaint);

    // Small heart accent above baby
    final heart = Path()
      ..moveTo(w * 0.76, h * 0.34)
      ..cubicTo(w * 0.76, h * 0.28, w * 0.86, h * 0.28, w * 0.86, h * 0.35)
      ..cubicTo(w * 0.86, h * 0.41, w * 0.76, h * 0.46, w * 0.76, h * 0.46)
      ..cubicTo(w * 0.76, h * 0.46, w * 0.66, h * 0.41, w * 0.66, h * 0.35)
      ..cubicTo(w * 0.66, h * 0.28, w * 0.76, h * 0.28, w * 0.76, h * 0.34);
    canvas.drawPath(heart, Paint()..color = primaryColor);
  }

  @override
  bool shouldRepaint(covariant _MotherBabyLogoPainter oldDelegate) {
    return oldDelegate.primaryColor != primaryColor || oldDelegate.accentColor != accentColor;
  }
}