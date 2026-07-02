import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/app_user.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ─── Sign In with Email/Password ──────────────────────────────
  Future<AppUser?> signInWithEmailPassword(String email, String password) async {
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
      final user = response.user;
      if (user == null) return null;
      return await _getOrCreateProfile(user);
    } on AuthException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('An unexpected error occurred: $e');
    }
  }

  // ─── Sign Up with Email/Password ──────────────────────────────
  Future<AppUser?> signUpWithEmailPassword({
    required String email,
    required String password,
    required String name,
    String? phone,
    String role = 'cashier',
  }) async {
    try {
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {'name': name, 'phone': phone, 'role': role},
      );
      final user = response.user;
      if (user == null) {
        throw Exception('Sign-up failed. Please check your email for confirmation.');
      }
      await _supabase.rpc('insert_profile', params: {
        'p_user_id': user.id,
        'p_email': email,
        'p_name': name,
        'p_phone': phone,
        'p_role': role,
      });
      return AppUser(
        id: user.id,
        email: user.email!,
        role: role,
        displayName: name,
        avatarUrl: null,
      );
    } on AuthException catch (e) {
      if (e.message.contains('rate limit')) {
        throw Exception('Too many attempts. Please wait a few minutes.');
      }
      if (e.message.contains('email') && e.message.contains('already')) {
        throw Exception('This email is already registered. Please use a different email or log in.');
      }
      if (e.message.contains('weak password')) {
        throw Exception('Password is too weak. Use at least 8 characters with uppercase, lowercase, number, and special character.');
      }
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Sign-up error: $e');
    }
  }

  // ─── Send Magic Link ──────────────────────────────────────────
  Future<void> sendMagicLink(String email) async {
    try {
      await _supabase.auth.signInWithOtp(email: email);
    } catch (e) {
      debugPrint('❌ sendMagicLink error: $e');
      throw Exception('Failed to send magic link: $e');
    }
  }

  // ─── (Deprecated) Send OTP ────────────────────────────────────
  Future<void> sendOtp(String email) => sendMagicLink(email);

  // ─── Verify OTP (kept for compatibility) ──────────────────────
  Future<AuthResponse> verifyOtp(String email, String token) async {
    try {
      return await _supabase.auth.verifyOTP(
        email: email,
        token: token,
        type: OtpType.email,
      );
    } catch (e) {
      debugPrint('❌ verifyOtp error: $e');
      throw Exception('OTP verification failed: $e');
    }
  }

  // ─── Handle magic link callback on web ────────────────────────
  Future<Session?> getSessionFromUrl(Uri uri) async {
    try {
      final response = await _supabase.auth.getSessionFromUrl(uri);
      return response.session; // Extract session from response
    } catch (e) {
      debugPrint('❌ getSessionFromUrl error: $e');
      return null;
    }
  }

  // ─── Update Profile ──────────────────────────────────────────
  Future<void> updateProfile({
    required String userId,
    required String displayName,
    required String phone,
    required String role,
    String? avatarUrl,
  }) async {
    try {
      final data = <String, dynamic>{
        'display_name': displayName,
        'phone': phone,
        'role': role,
        'updated_at': DateTime.now().toIso8601String(),
      };
      if (avatarUrl != null && avatarUrl.isNotEmpty) {
        data['avatar_url'] = avatarUrl;
      }
      await _supabase.from('profiles').update(data).eq('id', userId);
      debugPrint('✅ Profile updated for user $userId');
    } catch (e) {
      debugPrint('❌ updateProfile error: $e');
      rethrow;
    }
  }

  // ─── Update Password ──────────────────────────────────────────
  Future<void> updatePassword(String newPassword) async {
    try {
      await _supabase.auth.updateUser(
        UserAttributes(password: newPassword),
      );
      debugPrint('✅ Password updated');
    } catch (e) {
      debugPrint('❌ updatePassword error: $e');
      throw Exception('Failed to set password: $e');
    }
  }

  // ─── Resend Confirmation Email ────────────────────────────────
  Future<void> resendConfirmationEmail(String email) async {
    try {
      await _supabase.auth.resend(
        type: OtpType.signup,
        email: email,
      );
    } on AuthException catch (e) {
      throw Exception('Failed to resend confirmation: ${e.message}');
    } catch (e) {
      throw Exception('An unexpected error occurred: $e');
    }
  }

  // ─── Sign Out ──────────────────────────────────────────────────
  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  // ─── Get Current User ──────────────────────────────────────────
  Future<AppUser?> getCurrentUser() async {
    try {
      final session = _supabase.auth.currentSession;
      if (session == null) return null;
      final user = session.user;
      return await _getOrCreateProfile(user);
    } catch (e) {
      return null;
    }
  }

  // ─── Helper: Get or create profile ────────────────────────────
  Future<AppUser?> _getOrCreateProfile(User user) async {
    var profileData = await _supabase
        .from('profiles')
        .select('role, display_name, avatar_url')
        .eq('id', user.id)
        .maybeSingle();

    if (profileData == null) {
      // ✅ New user – mark as 'pending'
      final email = user.email!;
      await _supabase.rpc('insert_profile', params: {
        'p_user_id': user.id,
        'p_email': email,
        'p_name': null,
        'p_phone': null,
        'p_role': 'pending',
      });

      profileData = await _supabase
          .from('profiles')
          .select('role, display_name, avatar_url')
          .eq('id', user.id)
          .maybeSingle();
    }

    return AppUser(
      id: user.id,
      email: user.email!,
      role: profileData?['role'] as String? ?? 'pending',
      displayName: profileData?['display_name'] as String?,
      avatarUrl: profileData?['avatar_url'] as String?,
    );
  }
}