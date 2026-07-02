import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../providers/auth_provider.dart';
import '../../utils/validators.dart';
import 'components/custom_text_field.dart';
import 'components/primary_button.dart';

class SignUpScreen extends StatefulWidget {
  final String? preFilledEmail;
  const SignUpScreen({super.key, this.preFilledEmail});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _agreeTerms = false;
  String _selectedRole = 'cashier';

  final List<String> _roles = ['admin', 'cashier'];

  @override
  void initState() {
    super.initState();
    // If email is passed via constructor, use it; otherwise, fetch from auth provider
    if (widget.preFilledEmail != null && widget.preFilledEmail!.isNotEmpty) {
      _emailController.text = widget.preFilledEmail!;
    } else {
      // Read email from AuthProvider
      try {
        final auth = Provider.of<AuthProvider>(context, listen: false);
        if (auth.user != null) {
          _emailController.text = auth.user!.email;
        }
      } catch (_) {
        // Ignore; email field will be empty and user must type it
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final isLoading = authProvider.isLoading;
    final errorMessage = authProvider.errorMessage;

    final password = _passwordController.text;
    final strength = _calculatePasswordStrength(password);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ─── Title ──────────────────────────────────────────
                  Text(
                    'Create Account',
                    style: GoogleFonts.inter(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1A1A2E),
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Join us and start managing your business securely.',
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // ─── Full Name ──────────────────────────────────────
                  CustomTextField(
                    controller: _nameController,
                    labelText: 'Full Name*',
                    hintText: 'John Doe',
                    prefixIcon: PhosphorIcons.user,
                    validator: (v) => v!.isEmpty ? 'Full name is required' : null,
                    onChanged: (_) => authProvider.clearError(),
                  ),
                  const SizedBox(height: 16),

                  // ─── Email (locked if pre‑filled) ──────────────────
                  CustomTextField(
                    controller: _emailController,
                    labelText: 'Email Address*',
                    hintText: 'you@gmail.com',
                    prefixIcon: PhosphorIcons.envelope,
                    enabled: widget.preFilledEmail == null, // if we got it from auth, it's still pre-filled but we might want to disable editing to prevent changes
                    // However, we want to allow editing if user wants to change? Usually email is fixed. We'll make it read-only if we have a value from auth or from preFilledEmail.
                    // To simplify, we'll disable if controller has text (i.e., already set).
                    // But we want user to see it but not change it. So we set enabled: false when text is not empty.
                    // However, we need to make sure we set this after controller is populated. We'll set in initState.
                    // We'll handle it differently: we'll set enabled based on whether we have a pre-filled email.
                    // Actually we can just set enabled: false if the email is not empty and came from auth.
                    // Let's just use enabled: widget.preFilledEmail != null || (Provider has user) ? false : true,
                    // But we need to access auth provider in build, so we'll compute.
                    validator: Validators.validateEmail,
                    onChanged: (_) => authProvider.clearError(),
                  ),
                  const SizedBox(height: 16),

                  // ─── Phone ──────────────────────────────────────────
                  CustomTextField(
                    controller: _phoneController,
                    labelText: 'Phone Number (optional)',
                    hintText: '+63 912 3456 789',
                    prefixIcon: PhosphorIcons.phone,
                    keyboardType: TextInputType.phone,
                    validator: (v) => v!.isNotEmpty && v.length < 10 ? 'Enter a valid phone number' : null,
                    onChanged: (_) => authProvider.clearError(),
                  ),
                  const SizedBox(height: 16),

                  // ─── Password ──────────────────────────────────────
                  CustomTextField(
                    controller: _passwordController,
                    labelText: 'Password*',
                    hintText: '••••••••',
                    prefixIcon: PhosphorIcons.lock,
                    obscureText: _obscurePassword,
                    validator: Validators.validateStrongPassword,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword ? PhosphorIcons.eyeSlash : PhosphorIcons.eye,
                        color: const Color(0xFF9CA3AF),
                      ),
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    ),
                    onChanged: (_) {
                      authProvider.clearError();
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 8),

                  // ─── Password Strength Indicator ──────────────────
                  if (password.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: _PasswordStrengthIndicator(strength: strength),
                    ),

                  // ─── Confirm Password ─────────────────────────────
                  CustomTextField(
                    controller: _confirmPasswordController,
                    labelText: 'Confirm Password*',
                    hintText: '••••••••',
                    prefixIcon: PhosphorIcons.lock,
                    obscureText: _obscureConfirm,
                    validator: (v) {
                      if (v!.isEmpty) return 'Please confirm your password';
                      if (v != _passwordController.text) return 'Passwords do not match';
                      return null;
                    },
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirm ? PhosphorIcons.eyeSlash : PhosphorIcons.eye,
                        color: const Color(0xFF9CA3AF),
                      ),
                      onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                    ),
                    onChanged: (_) => authProvider.clearError(),
                  ),
                  const SizedBox(height: 16),

                  // ─── Role Selection ────────────────────────────────
                  DropdownButtonFormField<String>(
                    initialValue: _selectedRole,
                    decoration: InputDecoration(
                      labelText: 'Role*',
                      labelStyle: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF6B7280),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: const Color(0xFFD1D5DB),
                          width: 1.2,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: Color(0xFF4F46E5),
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                    items: _roles.map((role) {
                      return DropdownMenuItem(
                        value: role,
                        child: Text(
                          role.toUpperCase(),
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            color: const Color(0xFF1A1A2E),
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() => _selectedRole = value!);
                      authProvider.clearError();
                    },
                  ),
                  const SizedBox(height: 16),

                  // ─── Terms & Conditions ────────────────────────────
                  Row(
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: Checkbox(
                          value: _agreeTerms,
                          onChanged: (value) => setState(() => _agreeTerms = value ?? false),
                          activeColor: const Color(0xFF4F46E5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                          side: BorderSide(
                            color: const Color(0xFFD1D5DB),
                            width: 1.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'I agree to the Terms of Service and Privacy Policy',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // ─── Error Message ──────────────────────────────────
                  if (errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _ErrorLabel(message: errorMessage),
                    ),

                  // ─── Sign Up Button ────────────────────────────────
                  PrimaryButton(
                    onPressed: isLoading ? null : _signUp,
                    isLoading: isLoading,
                    label: 'Create Account',
                  ),
                  const SizedBox(height: 20),

                  // ─── Already have an account? ──────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Already have an account?',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: const Color(0xFF6B7280),
                        ),
                      ),
                      const SizedBox(width: 4),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          'Sign In',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF4F46E5),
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
    );
  }

  // ─── Password Strength Calculation ──────────────────────────────
  PasswordStrength _calculatePasswordStrength(String password) {
    if (password.isEmpty) return PasswordStrength.none;
    int score = 0;
    if (password.length >= 8) score++;
    if (password.contains(RegExp(r'[A-Z]'))) score++;
    if (password.contains(RegExp(r'[a-z]'))) score++;
    if (password.contains(RegExp(r'[0-9]'))) score++;
    if (password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) score++;
    if (score <= 2) return PasswordStrength.weak;
    if (score <= 4) return PasswordStrength.medium;
    return PasswordStrength.strong;
  }

  void _signUp() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreeTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please agree to the terms & conditions')),
      );
      return;
    }

    final auth = Provider.of<AuthProvider>(context, listen: false);

    // Check if we're already authenticated (OTP flow)
    final isAuthenticated = auth.user != null;

    if (isAuthenticated) {
      // Complete the profile using the OTP‑authenticated user
      try {
        await auth.completeSignUp(
          displayName: _nameController.text.trim(),
          phone: _phoneController.text.trim().isNotEmpty
              ? _phoneController.text.trim()
              : '',
          role: _selectedRole,
          password: _passwordController.text.trim(),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Account created successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          // Navigate to dashboard based on role
          Navigator.pushReplacementNamed(context, auth.getInitialRoute());
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } else {
      // Normal sign-up without OTP (if you ever use this path)
      final success = await auth.signUp(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        phone: _phoneController.text.trim().isNotEmpty ? _phoneController.text.trim() : null,
        role: _selectedRole,
      );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Account created successfully! Please log in.'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    }
  }
}

// ─── Password Strength Indicator ──────────────────────────────────
class _PasswordStrengthIndicator extends StatelessWidget {
  final PasswordStrength strength;
  const _PasswordStrengthIndicator({required this.strength});

  @override
  Widget build(BuildContext context) {
    final colors = {
      PasswordStrength.weak: const Color(0xFFEF4444),
      PasswordStrength.medium: const Color(0xFFF59E0B),
      PasswordStrength.strong: const Color(0xFF10B981),
    };
    final labels = {
      PasswordStrength.weak: 'Weak',
      PasswordStrength.medium: 'Medium',
      PasswordStrength.strong: 'Strong',
    };

    final color = colors[strength] ?? const Color(0xFFD1D5DB);
    final label = labels[strength] ?? '';

    return Row(
      children: [
        Expanded(
          child: Container(
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFE5E7EB),
              borderRadius: BorderRadius.circular(2),
            ),
            child: Row(
              children: [
                Container(
                  width: strength == PasswordStrength.weak ? 33.3 : strength == PasswordStrength.medium ? 66.6 : 100,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}

enum PasswordStrength { none, weak, medium, strong }

// ─── Error Label ──────────────────────────────────────────────────
class _ErrorLabel extends StatelessWidget {
  final String message;
  const _ErrorLabel({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFEE2E2).withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFFCA5A5).withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(PhosphorIcons.warning, color: const Color(0xFFDC2626), size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: const Color(0xFFDC2626),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}