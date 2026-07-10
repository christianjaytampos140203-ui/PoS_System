// lib/screens/auth/sign_up_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/screens/auth/components/password_length_indicator.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../theme/app_dimensions.dart';
import '../../providers/auth_provider.dart';
import '../../utils/validators.dart';
import 'components/custom_text_field.dart';
import 'components/primary_button.dart';
import 'components/error_label.dart';


class SignUpScreen extends StatefulWidget {
  final String? email;
  const SignUpScreen({super.key, this.email});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _agreeTerms = false;
  String _selectedRole = 'cashier';
  final List<String> _roles = ['admin', 'cashier'];

  late String _email;

  @override
  void initState() {
    super.initState();
    final auth = Provider.of<AuthProvider>(context, listen: false);
    _email = widget.email ?? auth.user?.email ?? '';

    if (_email.isNotEmpty && !auth.isEmailVerified) {
      auth.setVerificationState(_email, verified: true);
      debugPrint('🔄 SignUpScreen initState: Forced emailVerified to true for $_email');
    }

    if (auth.user == null) {
      debugPrint('⚠️ SignUpScreen: User is null, redirecting to login.');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pop(context);
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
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

    if (authProvider.user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!authProvider.isEmailVerified) {
      return _buildEmailNotVerifiedScreen();
    }

    final password = _passwordController.text;
    final strength = _calculatePasswordStrength(password);
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < AppDimensions.breakpointMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? AppDimensions.md : AppDimensions.lg,
            vertical: isMobile ? AppDimensions.lg : AppDimensions.xl,
          ),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 500),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
              boxShadow: [
                BoxShadow(
                  color: AppColors.cardShadow.withValues(alpha: 0.06),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            padding: EdgeInsets.all(isMobile ? AppDimensions.md : AppDimensions.xl),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Verified Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                      border: Border.all(color: AppColors.success.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(PhosphorIcons.checkCircle, color: AppColors.success, size: 18),
                        const SizedBox(width: 6),
                        Text(
                          'Email Verified: $_email',
                          style: AppTypography.bodyMedium.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppDimensions.md),
                  // Title
                  Text(
                    'Create Account',
                    style: AppTypography.headingLarge.copyWith(
                      fontSize: isMobile ? 24 : 28,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.xs),
                  Text(
                    'Complete your profile to get started.',
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: isMobile ? 14 : 15,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.xl),
                  // Full Name
                  CustomTextField(
                    controller: _nameController,
                    labelText: 'Full Name*',
                    hintText: 'John Doe',
                    prefixIcon: PhosphorIcons.user,
                    validator: (v) => v!.isEmpty ? 'Full name is required' : null,
                    onChanged: (_) => authProvider.clearError(),
                  ),
                  const SizedBox(height: AppDimensions.md),
                  // Email (locked)
                  CustomTextField(
                    controller: TextEditingController(text: _email),
                    labelText: 'Email Address*',
                    hintText: 'you@gmail.com',
                    prefixIcon: PhosphorIcons.envelope,
                    enabled: false,
                    validator: Validators.validateEmail,
                  ),
                  const SizedBox(height: AppDimensions.md),
                  // Phone
                  CustomTextField(
                    controller: _phoneController,
                    labelText: 'Phone Number (optional)',
                    hintText: '+63 912 3456 789',
                    prefixIcon: PhosphorIcons.phone,
                    keyboardType: TextInputType.phone,
                    validator: (v) => v!.isNotEmpty && v.length < 10 ? 'Enter a valid phone number' : null,
                    onChanged: (_) => authProvider.clearError(),
                  ),
                  const SizedBox(height: AppDimensions.md),
                  // Password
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
                        color: AppColors.textMuted,
                        size: AppDimensions.iconSmall,
                      ),
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      splashRadius: 20,
                    ),
                    onChanged: (_) {
                      authProvider.clearError();
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: AppDimensions.xs),
                  // Password Strength
                  if (password.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppDimensions.sm),
                      child: PasswordStrengthIndicator(strength: strength),
                    ),
                  // Confirm Password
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
                        color: AppColors.textMuted,
                        size: AppDimensions.iconSmall,
                      ),
                      onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                      splashRadius: 20,
                    ),
                    onChanged: (_) => authProvider.clearError(),
                  ),
                  const SizedBox(height: AppDimensions.md),
                  // Role
                  DropdownButtonFormField<String>(
                    initialValue: _selectedRole,
                    decoration: InputDecoration(
                      labelText: 'Role*',
                      labelStyle: AppTypography.labelMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: AppColors.surfaceVariant,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                        borderSide: BorderSide(color: AppColors.border, width: 1.2),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                        borderSide: BorderSide(color: AppColors.primary, width: 2),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.md,
                        vertical: AppDimensions.md,
                      ),
                    ),
                    items: _roles.map((role) {
                      return DropdownMenuItem(
                        value: role,
                        child: Text(
                          role.toUpperCase(),
                          style: AppTypography.bodyMedium,
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() => _selectedRole = value!);
                      authProvider.clearError();
                    },
                  ),
                  const SizedBox(height: AppDimensions.md),
                  // Terms
                  Row(
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: Checkbox(
                          value: _agreeTerms,
                          onChanged: (value) => setState(() => _agreeTerms = value ?? false),
                          activeColor: Theme.of(context).colorScheme.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppDimensions.radiusXSmall),
                          ),
                          side: BorderSide(color: AppColors.border, width: 1.5),
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'I agree to the Terms of Service and Privacy Policy',
                          style: AppTypography.bodyMedium.copyWith(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.lg),
                  // Error Message
                  if (errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppDimensions.md),
                      child: ErrorLabel(message: errorMessage),
                    ),
                  // Create Account Button
                  PrimaryButton(
                    onPressed: isLoading ? null : _createAccount,
                    isLoading: isLoading,
                    label: 'Create Account',
                    isFullWidth: true,
                  ),
                  const SizedBox(height: AppDimensions.md),
                  // Sign In Link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Already have an account?',
                        style: AppTypography.bodyMedium.copyWith(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      TextButton(
                        onPressed: () {
                          authProvider.resetVerification();
                          Navigator.pop(context);
                        },
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          'Sign In',
                          style: AppTypography.bodyMedium.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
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

  Widget _buildEmailNotVerifiedScreen() {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(PhosphorIcons.warning, size: 64, color: AppColors.warning),
              ),
              const SizedBox(height: AppDimensions.md),
              Text(
                'Email not verified',
                style: AppTypography.headingMedium.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppDimensions.sm),
              Text(
                'Please verify your email first.',
                style: AppTypography.bodyMedium.copyWith(
                  fontSize: 14,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: AppDimensions.lg),
              SizedBox(
                width: 200,
                child: PrimaryButton(
                  onPressed: () => Navigator.pop(context),
                  label: 'Back to Login',
                  isFullWidth: false,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _createAccount() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreeTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please agree to the terms & conditions'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    final auth = Provider.of<AuthProvider>(context, listen: false);

    if (auth.user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You must be signed in to create an account.'),
          backgroundColor: AppColors.warning,
        ),
      );
      Navigator.pop(context);
      return;
    }

    final name = _nameController.text.trim();
    final password = _passwordController.text.trim();
    final phone = _phoneController.text.trim().isNotEmpty ? _phoneController.text.trim() : null;

    auth.setVerificationState(_email, verified: true);

    try {
      final success = await auth.completeSignUp(
        name: name,
        email: _email,
        password: password,
        phone: phone,
        role: _selectedRole,
      );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Account created! You can now log in.'),
            backgroundColor: AppColors.success,
          ),
        );
        auth.resetVerification();
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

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
}