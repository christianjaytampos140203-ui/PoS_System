// lib/screens/auth/verify_email_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/screens/responsive/responsive_breakpoints.dart';
import 'package:retail_pos/screens/responsive/responsive_widgets.dart';
import 'package:retail_pos/screens/auth/components/main_background.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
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

    final isMobile = ResponsiveBreakpoints.isMobile(context);

    // Responsive values
    final double horizontalPadding = ResponsiveValue<double>(
      smallMobile: 20,
      largeMobile: 24,
      tablet: 32,
      smallDesktop: 40,
      desktop: 48,
      ultraWide: 56,
    ).resolve(context);

    final double verticalPadding = ResponsiveValue<double>(
      smallMobile: 20,
      largeMobile: 24,
      tablet: 28,
      smallDesktop: 32,
      desktop: 36,
      ultraWide: 40,
    ).resolve(context);

    final double headingFontSize = ResponsiveValue<double>(
      smallMobile: 24,
      largeMobile: 26,
      tablet: 28,
      smallDesktop: 28,
      desktop: 30,
      ultraWide: 34,
    ).resolve(context);

    final double subtitleFontSize = ResponsiveValue<double>(
      smallMobile: 14,
      largeMobile: 14,
      tablet: 15,
      smallDesktop: 15,
      desktop: 16,
      ultraWide: 17,
    ).resolve(context);

    final double maxWidth = ResponsiveValue<double>(
      smallMobile: double.infinity,
      largeMobile: double.infinity,
      tablet: 460,
      smallDesktop: 480,
      desktop: 500,
      ultraWide: 520,
    ).resolve(context);

    final double spacingSmall = ResponsiveValue<double>(
      smallMobile: 8,
      largeMobile: 10,
      tablet: 12,
      smallDesktop: 14,
      desktop: 16,
      ultraWide: 18,
    ).resolve(context);

    final double spacingMedium = ResponsiveValue<double>(
      smallMobile: 12,
      largeMobile: 14,
      tablet: 16,
      smallDesktop: 18,
      desktop: 20,
      ultraWide: 24,
    ).resolve(context);

    final double spacingLarge = ResponsiveValue<double>(
      smallMobile: 20,
      largeMobile: 24,
      tablet: 28,
      smallDesktop: 32,
      desktop: 36,
      ultraWide: 40,
    ).resolve(context);

    final double buttonHeight = ResponsiveValue<double>(
      smallMobile: 48,
      largeMobile: 50,
      tablet: 54,
      smallDesktop: 54,
      desktop: 54,
      ultraWide: 56,
    ).resolve(context);

    final double iconSize = ResponsiveValue<double>(
      smallMobile: 26,
      largeMobile: 28,
      tablet: 30,
      smallDesktop: 30,
      desktop: 32,
      ultraWide: 36,
    ).resolve(context);

    final double borderRadius = ResponsiveValue<double>(
      smallMobile: 20,
      largeMobile: 24,
      tablet: 28,
      smallDesktop: 32,
      desktop: 36,
      ultraWide: 40,
    ).resolve(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            const EnhancedBackground(),
            SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: isMobile ? 16 : 24,
                vertical: isMobile ? 16 : 24,
              ),
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutCubic,
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(borderRadius),
                    border: Border.all(
                      color: AppColors.border.withValues(alpha: 0.2),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.cardShadow.withValues(alpha: 0.08),
                        blurRadius: 60,
                        offset: const Offset(0, 20),
                      ),
                      BoxShadow(
                        color: AppColors.cardShadow.withValues(alpha: 0.04),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalPadding,
                    vertical: verticalPadding,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Icon & Title
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: const BoxDecoration(
                              gradient: AppColors.primaryGradient,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              widget.isAdminInitiated
                                  ? PhosphorIcons.userPlus
                                  : PhosphorIcons.envelope,
                              color: Colors.white,
                              size: iconSize,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              widget.isAdminInitiated ? 'Invite User' : 'Verify Email',
                              style: AppTypography.headingLarge.copyWith(
                                fontSize: headingFontSize,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.isAdminInitiated
                            ? 'Send a magic link to the new user. They will complete their account setup.'
                            : "We'll send a magic link to your email. Click it to confirm your address.",
                        style: AppTypography.bodyMedium.copyWith(
                          fontSize: subtitleFontSize,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      SizedBox(height: spacingLarge),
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
                      SizedBox(height: spacingMedium),
                      // Send Button
                      PrimaryButton(
                        onPressed: canSend ? () => _sendVerification(authProvider) : null,
                        isLoading: _isSending,
                        label: _verificationSent ? 'Sent ✓' : 'Send Verification',
                        isFullWidth: true,
                        height: buttonHeight,
                      ),
                      // Error Message
                      if (authProvider.errorMessage != null)
                        Padding(
                          padding: EdgeInsets.only(top: spacingSmall),
                          child: ErrorLabel(message: authProvider.errorMessage!),
                        ),
                      // Success Message (only for normal flow)
                      if (_verificationSent && !widget.isAdminInitiated)
                        Padding(
                          padding: EdgeInsets.only(top: spacingSmall),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(
                                ResponsiveValue<double>(
                                  smallMobile: 10,
                                  largeMobile: 12,
                                  tablet: 14,
                                  smallDesktop: 14,
                                  desktop: 14,
                                  ultraWide: 16,
                                ).resolve(context),
                              ),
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
                                      fontSize: ResponsiveValue<double>(
                                        smallMobile: 12,
                                        largeMobile: 13,
                                        tablet: 13,
                                        smallDesktop: 14,
                                        desktop: 14,
                                        ultraWide: 15,
                                      ).resolve(context),
                                      color: AppColors.success,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      SizedBox(height: spacingMedium),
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
          ],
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