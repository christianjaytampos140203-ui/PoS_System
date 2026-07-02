import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../providers/auth_provider.dart';
import 'components/custom_text_field.dart';
import 'components/primary_button.dart';

class OtpVerificationScreen extends StatefulWidget {
  const OtpVerificationScreen({super.key});

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final _emailController = TextEditingController();
  bool _isSending = false;
  String? _error;
  bool _emailSent = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendMagicLink() async {
    final email = _emailController.text.trim();
    if (!email.endsWith('@gmail.com')) {
      setState(() => _error = 'Please use a valid Gmail address.');
      return;
    }
    if (email.isEmpty) {
      setState(() => _error = 'Email is required.');
      return;
    }
    setState(() { _isSending = true; _error = null; });
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      await auth.sendMagicLink(email);
      setState(() { _emailSent = true; _isSending = false; });
    } catch (e) {
      setState(() { _error = e.toString(); _isSending = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _emailSent ? 'Check your email' : 'Verify your email',
                  style: GoogleFonts.inter(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1A1A2E),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _emailSent
                      ? 'We’ve sent a sign‑in link to your email. Click it to continue.'
                      : 'Enter your Gmail address to receive a sign‑in link.',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    color: const Color(0xFF6B7280),
                  ),
                ),
                const SizedBox(height: 32),

                // Email field (disabled after sending)
                CustomTextField(
                  controller: _emailController,
                  labelText: 'Email Address',
                  hintText: 'you@gmail.com',
                  prefixIcon: PhosphorIcons.envelope,
                  enabled: !_emailSent,
                  validator: (v) => v!.endsWith('@gmail.com') ? null : 'Must be a Gmail address',
                ),
                if (!_emailSent) const SizedBox(height: 16),

                if (_emailSent) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Row(
                      children: [
                        Icon(PhosphorIcons.envelope, color: Colors.blue.shade700),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Click the link in the email to sign in. It expires shortly.',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              color: Colors.blue.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                if (_error != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Text(
                      _error!,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: Colors.red.shade700,
                      ),
                    ),
                  ),
                const SizedBox(height: 24),

                PrimaryButton(
                  onPressed: _sendMagicLink,
                  isLoading: _isSending,
                  label: _emailSent ? 'Resend Link' : 'Send Link',
                ),

                const SizedBox(height: 20),

                Center(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF6B7280),
                    ),
                    child: const Text('Back to login'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}