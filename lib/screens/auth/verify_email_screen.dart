// lib/screens/auth/verify_email_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../theme/app_dimensions.dart';
import '../../providers/auth_provider.dart';
import 'components/custom_text_field.dart';
import 'components/primary_button.dart';
import 'components/error_label.dart';
import 'sign_up_screen.dart';

class VerifyEmailScreen extends StatefulWidget {
  final bool isAdminInitiated;

  const VerifyEmailScreen({
    super.key,
    this.isAdminInitiated = false,
  });

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final TextEditingController _emailController = TextEditingController();
  bool _isSending = false;
  bool _verificationSent = false;
  final bool _isVerifying = false;

  @override
  void initState() {
    super.initState();
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!widget.isAdminInitiated) {
      auth.resetVerification();
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final isLoading = authProvider.isLoading || _isSending || _isVerifying;

    // Normal sign‑up flow: redirect to SignUpScreen on verification
    if (!widget.isAdminInitiated && authProvider.isEmailVerified) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => SignUpScreen(email: _emailController.text.trim()),
          ),
        );
      });
    }

    final email = _emailController.text.trim();
    final canSend = !isLoading && email.isNotEmpty && email.toLowerCase().endsWith('@gmail.com') && !_verificationSent;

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
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(maxWidth: 460),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
              boxShadow: [
                BoxShadow(
                  color: AppColors.cardShadow.withValues(alpha: 0.06),
                  blurRadius: 40,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            padding: EdgeInsets.all(isMobile ? AppDimensions.lg : AppDimensions.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon & Title
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        widget.isAdminInitiated
                            ? PhosphorIcons.userPlus
                            : PhosphorIcons.envelope,
                        color: Colors.white,
                        size: AppDimensions.iconLarge,
                      ),
                    ),
                    const SizedBox(width: AppDimensions.md),
                    Expanded(
                      child: Text(
                        widget.isAdminInitiated ? 'Invite User' : 'Verify Email',
                        style: AppTypography.headingLarge.copyWith(
                          fontSize: isMobile ? 22 : 26,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.sm),
                Text(
                  widget.isAdminInitiated
                      ? 'Send a magic link to the new user. They will complete their account setup.'
                      : "We'll send a magic link to your email. Click it to confirm your address.",
                  style: AppTypography.bodyMedium.copyWith(
                    fontSize: isMobile ? 14 : 15,
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: AppDimensions.xl),
                // Email Field
                CustomTextField(
                  controller: _emailController,
                  labelText: 'Email Address*',
                  hintText: 'you@gmail.com',
                  prefixIcon: PhosphorIcons.envelope,
                  keyboardType: TextInputType.emailAddress,
                  enabled: !_verificationSent && !isLoading,
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Email is required';
                    if (!value.toLowerCase().endsWith('@gmail.com')) {
                      return 'Only Gmail addresses are allowed';
                    }
                    return null;
                  },
                  onChanged: (_) => authProvider.clearError(),
                ),
                const SizedBox(height: AppDimensions.md),
                // Send Button
                PrimaryButton(
                  onPressed: canSend ? () => _sendVerification(authProvider) : null,
                  isLoading: _isSending,
                  label: _verificationSent ? 'Sent ✓' : 'Send Verification',
                  isFullWidth: true,
                ),
                // Error Message
                if (authProvider.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppDimensions.sm),
                    child: ErrorLabel(message: authProvider.errorMessage!),
                  ),
                // Success Message (only for normal flow)
                if (_verificationSent && !widget.isAdminInitiated)
                  Padding(
                    padding: const EdgeInsets.only(top: AppDimensions.sm),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                        border: Border.all(color: AppColors.success.withValues(alpha: 0.2)),
                      ),
                      child: Row(
                        children: [
                          Icon(PhosphorIcons.checkCircle, color: AppColors.success, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Magic link sent to $email.\nCheck your inbox and click the link.',
                              style: AppTypography.bodyMedium.copyWith(
                                fontSize: 13,
                                color: AppColors.success,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: AppDimensions.md),
                // Footer Actions
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                      ),
                      child: Text(
                        widget.isAdminInitiated ? 'Cancel' : 'Back to Login',
                        style: AppTypography.bodyMedium.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    if (_verificationSent && !widget.isAdminInitiated)
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _verificationSent = false;
                          });
                          authProvider.clearError();
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                        ),
                        child: Text(
                          'Resend',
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
    );
  }

  Future<void> _sendVerification(AuthProvider authProvider) async {
    final email = _emailController.text.trim();
    if (!email.toLowerCase().endsWith('@gmail.com')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Only Gmail addresses are allowed.')),
      );
      return;
    }

    setState(() => _isSending = true);
    final success = await authProvider.sendEmailVerification(email);
    setState(() => _isSending = false);

    if (success && mounted) {
      setState(() => _verificationSent = true);

      if (widget.isAdminInitiated) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invitation sent successfully!'),
            backgroundColor: AppColors.success,
          ),
        );
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) Navigator.pop(context);
        });
      } else {
        _listenForVerification(authProvider);
      }
    }
  }

  void _listenForVerification(AuthProvider authProvider) {
    const duration = Duration(seconds: 2);
    Future.delayed(duration, () {
      if (!mounted) return;
      if (authProvider.isEmailVerified) {
        setState(() {});
        return;
      }
      authProvider.checkEmailVerification().then((verified) {
        if (verified && mounted) {
          setState(() {});
        } else if (!authProvider.isEmailVerified && mounted) {
          _listenForVerification(authProvider);
        }
      });
    });
  }
}