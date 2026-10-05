// lib/screens/auth/components/login_form.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../providers/auth_provider.dart';
import '../../../utils/validators.dart';
import 'custom_text_field.dart';
import 'primary_button.dart';
import 'error_label.dart';

class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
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

    final colorScheme = Theme.of(context).colorScheme;
    final textColor = colorScheme.onSurface;
    final mutedText = textColor.withValues(alpha: 0.6);

    // Responsive sizing
    final logoSize = MediaQuery.sizeOf(context).width < 600 ? 72.0 : 88.0;
    final headerFontSize = MediaQuery.sizeOf(context).width < 600 ? 24.0 : 28.0;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ─── Centered Logo ──────────────────────────────────────
          Center(
            child: Container(
              width: logoSize,
              height: logoSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/mainlogo.png',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      const Icon(Icons.storefront, color: Colors.grey, size: 60),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ─── Welcome Header (exactly as you left it) ──────────
          Text(
            'Welcome back!',
            style: AppTypography.headingLarge.copyWith(
              color: textColor,
              fontWeight: FontWeight.w700,
              fontSize: headerFontSize,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 16), // you had this spacer originally

          // ─── Secure Login Badge + Need help? ──────────────────
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.success.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      PhosphorIcons.lock,
                      color: AppColors.success,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Secure Login',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () {
                  // Help dialog placeholder
                },
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Need help?',
                  style: AppTypography.bodyMedium.copyWith(
                    color: mutedText,
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ─── Email ───────────────────────────────────────────────
          CustomTextField(
            controller: _emailController,
            labelText: 'Email Address',
            hintText: 'you@example.com',
            prefixIcon: PhosphorIcons.envelope,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            validator: Validators.validateEmail,
            enabled: !isLoading,
            onChanged: (_) => authProvider.clearError(),
          ),
          const SizedBox(height: 16),

          // ─── Password ────────────────────────────────────────────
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
                color: mutedText,
                size: 20,
              ),
              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              splashRadius: 20,
            ),
            onFieldSubmitted: (_) => _login(authProvider),
            onChanged: (_) => authProvider.clearError(),
          ),
          const SizedBox(height: 12),

          // ─── Remember me & Forgot password ────────────────────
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
                      activeColor: colorScheme.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                      side: BorderSide(
                        color: mutedText.withValues(alpha: 0.3),
                        width: 1.5,
                      ),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Remember me',
                    style: AppTypography.bodyMedium.copyWith(
                      color: mutedText,
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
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
                    fontWeight: FontWeight.w600,
                    color: colorScheme.primary,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ─── Error message ────────────────────────────────────
          if (errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: ErrorLabel(message: errorMessage),
            ),

          // ─── Log In Button ────────────────────────────────────
          PrimaryButton(
            onPressed: isLoading ? null : () => _login(authProvider),
            isLoading: isLoading,
            label: 'Log In',
            isFullWidth: true,
          ),
          const SizedBox(height: 20),

          // ─── Version / footer ──────────────────────────────────
          Center(
            child: Text(
              '© ${DateTime.now().year} Lasay Retail POS • v2.0.0',
              style: AppTypography.bodySmall.copyWith(
                color: mutedText.withValues(alpha: 0.4),
                fontSize: 12,
              ),
            ),
          ),
        ],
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