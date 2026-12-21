import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart'; // Accesses `supabase` and `MainNavigation`
import 'login_page.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  // Form controllers
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _mobileController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // State variables
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;
  int _selectedRoleIndex = 0; // 0: Parent, 1: Confinement caregiver
  int _selectedStatusIndex = 0; // 0: Expecting ('pregnant'), 1: A new parent ('postpartum')
  bool _agreedToTerms = false;

  // Custom pink theme colors
  static const Color primaryPink = Color(0xFFD86C88); // Warm rose pink
  static const Color lightPinkBg = Color(0xFFFDF2F5); // Soft blush tint
  static const Color borderPink = Color(0xFFF3C6D3); // Gentle pink border
  static const Color textDark = Color(0xFF1F2937);

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _mobileController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  bool get _isCaregiver => _selectedRoleIndex == 1;

  String get _selectedRole {
    return _selectedRoleIndex == 0 ? 'parent' : 'confinement_caregiver';
  }

  String get _selectedStatus {
    if (_isCaregiver) return 'pregnant';
    return _selectedStatusIndex == 0 ? 'pregnant' : 'postpartum';
  }

  Future<void> _handleSignUp() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final mobile = _mobileController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in your name, email, and password.')),
      );
      return;
    }

    if (_isCaregiver && mobile.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your mobile number.')),
      );
      return;
    }

    if (password.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password must be at least 8 characters.')),
      );
      return;
    }

    if (_isCaregiver && password != confirmPassword) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Passwords do not match.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final AuthResponse response = await supabase.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': name,
          'role': _selectedRole,
          'status': _selectedStatus,
          if (_isCaregiver) 'phone': mobile,
        },
      );

      if (!mounted) return;

      if (response.user != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Account created! Please check your email to verify before logging in.'),
          ),
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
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
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),

              // Top Logo & Branding Header
              Center(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: const BoxDecoration(
                        color: lightPinkBg,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.favorite_border_rounded,
                        size: 44,
                        color: primaryPink,
                      ),
                    ),
                    const SizedBox(height: 8),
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

              // Title section
              const Text(
                'Create your account',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: textDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _isCaregiver
                    ? 'Join HiMommy! as a confinement caregiver.'
                    : 'Choose your role and create your free HiMommy!\naccount.',
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                  height: 1.3,
                ),
              ),

              const SizedBox(height: 24),

              // Account role toggle
              _buildInputLabel('Account role'),
              const SizedBox(height: 8),
              _buildSegmentedToggle(
                options: ['Parent', 'Confinement caregiver'],
                selectedIndex: _selectedRoleIndex,
                onSelect: (index) {
                  setState(() {
                    _selectedRoleIndex = index;
                  });
                },
              ),

              const SizedBox(height: 18),

              // Your name input
              _buildInputLabel(_isCaregiver ? 'Full name · as on your ID' : 'Your name'),
              const SizedBox(height: 6),
              TextField(
                controller: _nameController,
                cursorColor: primaryPink,
                decoration: _inputDecoration(
                  hintText: _isCaregiver ? 'Amelia Wong' : 'Maya Tan',
                ),
              ),

              const SizedBox(height: 16),

              // Email address input
              _buildInputLabel('Email address'),
              const SizedBox(height: 6),
              TextField(
                controller: _emailController,
                cursorColor: primaryPink,
                keyboardType: TextInputType.emailAddress,
                decoration: _inputDecoration(
                  hintText: _isCaregiver ? 'amelia@example.com' : 'maya@example.com',
                  suffixIcon: const Icon(Icons.mail_outline, color: Colors.grey, size: 20),
                ),
              ),

              // Mobile number input (Caregiver only)
              if (_isCaregiver) ...[
                const SizedBox(height: 16),
                _buildInputLabel('Mobile number'),
                const SizedBox(height: 6),
                TextField(
                  controller: _mobileController,
                  cursorColor: primaryPink,
                  keyboardType: TextInputType.phone,
                  decoration: _inputDecoration(
                    hintText: '+60 12 345 6789',
                    suffixIcon: const Icon(Icons.phone_outlined, color: Colors.grey, size: 20),
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Password input
              _buildInputLabel('Create password'),
              const SizedBox(height: 6),
              TextField(
                controller: _passwordController,
                cursorColor: primaryPink,
                obscureText: _obscurePassword,
                decoration: _inputDecoration(
                  hintText: 'At least 8 characters',
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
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

              // Confirm password input (Caregiver only)
              if (_isCaregiver) ...[
                const SizedBox(height: 16),
                _buildInputLabel('Confirm password'),
                const SizedBox(height: 6),
                TextField(
                  controller: _confirmPasswordController,
                  cursorColor: primaryPink,
                  obscureText: _obscureConfirmPassword,
                  decoration: _inputDecoration(
                    hintText: 'Re-enter your password',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirmPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: Colors.grey,
                        size: 20,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscureConfirmPassword = !_obscureConfirmPassword;
                        });
                      },
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 18),

              // Dynamic Status toggle (Shows only if role is Parent)
              if (!_isCaregiver) ...[
                _buildInputLabel('I am currently...'),
                const SizedBox(height: 8),
                _buildSegmentedToggle(
                  options: ['Expecting', 'A new parent'],
                  selectedIndex: _selectedStatusIndex,
                  onSelect: (index) {
                    setState(() {
                      _selectedStatusIndex = index;
                    });
                  },
                ),
                const SizedBox(height: 16),
              ],

              // Terms and Privacy Checkbox
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      value: _agreedToTerms,
                      activeColor: primaryPink,
                      side: const BorderSide(color: borderPink, width: 1.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                      onChanged: (val) {
                        setState(() {
                          _agreedToTerms = val ?? false;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _isCaregiver
                          ? 'I agree to the Terms of Use, Privacy Policy and Caregiver Code of Conduct.'
                          : 'I agree to the Terms of Use and Privacy Policy.',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.grey,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),

              // Verification info box (Caregiver only)
              if (_isCaregiver) ...[
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: lightPinkBg,
                    border: Border.all(color: borderPink),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.info_outline,
                          size: 18,
                          color: primaryPink,
                        ),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Next: verify your account',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: textDark,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Confirm your email and mobile number, then submit identity, training and reference details. Approval is required before accepting work.',
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.4,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // Create Account Button
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: (_agreedToTerms && !_isLoading) ? _handleSignUp : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryPink,
                    disabledBackgroundColor: primaryPink.withValues(alpha: 0.45),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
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
                          _isCaregiver ? 'Create account & verify contact' : 'Create account',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 20),

              // Already have an account? Log in
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Already have an account? ',
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (context) => const LoginScreen()),
                      );
                    },
                    child: const Text(
                      'Log in',
                      style: TextStyle(
                        color: primaryPink,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),
              const Center(
                child: Text(
                  'Wireframe concept · sample information',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ),
              const SizedBox(height: 12),
            ],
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

  InputDecoration _inputDecoration({required String hintText, Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: borderPink, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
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
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: List.generate(options.length, (index) {
          final isSelected = selectedIndex == index;
          return Expanded(
            child: GestureDetector(
              onTap: () => onSelect(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: primaryPink.withValues(alpha: 0.12),
                            blurRadius: 4,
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
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected ? primaryPink : Colors.grey.shade600,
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