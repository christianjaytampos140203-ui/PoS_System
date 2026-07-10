// lib/screens/auth/components/login_card.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimensions.dart';
import '../../../theme/app_typography.dart';
import '../../../providers/auth_provider.dart';
import '../../../utils/validators.dart';
import 'custom_text_field.dart';
import 'primary_button.dart';
import 'error_label.dart';

class LoginCard extends StatefulWidget {
  const LoginCard({super.key});

  @override
  State<LoginCard> createState() => _LoginCardState();
}

class _LoginCardState extends State<LoginCard> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final isLoading = authProvider.isLoading;
    final errorMessage = authProvider.errorMessage;

    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < AppDimensions.breakpointMobile;
    final EdgeInsets padding = AppDimensions.responsivePadding(context);
    // Use responsivePadding but also adjust vertical/horizontal separately if needed.
    final double horizontalPadding = isMobile ? AppDimensions.md : AppDimensions.xl;
    final double verticalPadding = isMobile ? AppDimensions.md : AppDimensions.lg;

    return Container(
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
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: verticalPadding,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusMedium,
                    ),
                  ),
                  child: Icon(
                    PhosphorIcons.lockSimple,
                    color: Colors.white,
                    size: AppDimensions.iconMedium,
                  ),
                ),
                const SizedBox(width: AppDimensions.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sign In',
                        style: AppTypography.headingLarge.copyWith(
                          fontSize: isMobile ? 26 : 30,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.5,
                        ),
                      ),
                      Text(
                        'Access your account',
                        style: AppTypography.bodyMedium.copyWith(
                          fontSize: isMobile ? 14 : 15,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.xl),
            // Email
            CustomTextField(
              controller: _emailController,
              labelText: 'Email Address',
              hintText: 'you@example.com',
              prefixIcon: PhosphorIcons.envelope,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: Validators.validateEmail,
              enabled: !isLoading,
            ),
            const SizedBox(height: AppDimensions.md),
            // Password
            CustomTextField(
              controller: _passwordController,
              labelText: 'Password',
              hintText: '••••••••',
              prefixIcon: PhosphorIcons.lock,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              validator: Validators.validatePassword,
              enabled: !isLoading,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? PhosphorIcons.eyeSlash : PhosphorIcons.eye,
                  color: AppColors.textMuted,
                  size: AppDimensions.iconSmall,
                ),
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                splashRadius: 20,
              ),
              onFieldSubmitted: (_) => _login(authProvider),
            ),
            const SizedBox(height: AppDimensions.sm),
            // Remember me & Forgot password
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: Checkbox(
                        value: _rememberMe,
                        onChanged: (value) => setState(() => _rememberMe = value ?? false),
                        activeColor: Theme.of(context).colorScheme.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusXSmall,
                          ),
                        ),
                        side: BorderSide(color: AppColors.border, width: 1.5),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Remember me',
                      style: AppTypography.bodyMedium.copyWith(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () {
                    // TODO: Implement password reset
                  },
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    'Forgot password?',
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.lg),
            // Error Message (with shake animation)
            if (errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppDimensions.md),
                child: _ShakingErrorLabel(message: errorMessage),
              ),
            // Login Button
            PrimaryButton(
              onPressed: isLoading ? null : () => _login(authProvider),
              isLoading: isLoading,
              label: 'Sign In',
              isFullWidth: true,
            ),
            const SizedBox(height: AppDimensions.md),
          ],
        ),
      ),
    );
  }

  void _login(AuthProvider authProvider) {
    if (_formKey.currentState!.validate()) {
      authProvider.login(
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );
    }
  }
}

// Wrapper that adds shake animation to the ErrorLabel.
class _ShakingErrorLabel extends StatefulWidget {
  final String message;
  const _ShakingErrorLabel({required this.message});

  @override
  State<_ShakingErrorLabel> createState() => _ShakingErrorLabelState();
}

class _ShakingErrorLabelState extends State<_ShakingErrorLabel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _shakeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 450),
      vsync: this,
    );
    _shakeAnimation = TweenSequence<Offset>([
      TweenSequenceItem(
        tween: Tween(begin: Offset.zero, end: const Offset(-0.06, 0)),
        weight: 1,
      ),
      TweenSequenceItem(
        tween: Tween(begin: const Offset(-0.06, 0), end: const Offset(0.06, 0)),
        weight: 2,
      ),
      TweenSequenceItem(
        tween: Tween(begin: const Offset(0.06, 0), end: Offset.zero),
        weight: 1,
      ),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _shakeAnimation,
      child: ErrorLabel(message: widget.message),
    );
  }
}