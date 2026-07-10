import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/app_user.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Session? get currentSession => _supabase.auth.currentSession;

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

  // ─── Send Magic Link ──────────────────────────────────────────
  Future<void> sendMagicLink(String email) async {
    try {
      await _supabase.auth.signInWithOtp(email: email);
      debugPrint('✅ Magic link sent to $email');
    } catch (e) {
      debugPrint('❌ sendMagicLink error: $e');
      throw Exception('Failed to send magic link: $e');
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

  // ─── Sign Out ──────────────────────────────────────────────────
  Future<void> signOut() async {
    await _supabase.auth.signOut();
    debugPrint('✅ User signed out');
  }

  // ─── Get Current User ──────────────────────────────────────────
  Future<AppUser?> getCurrentUser() async {
    try {
      final session = _supabase.auth.currentSession;
      if (session == null) {
        debugPrint('ℹ️ No current session');
        return null;
      }
      final user = session.user;
      debugPrint('🔍 getCurrentUser: user email = ${user.email}');
      return await _getOrCreateProfile(user);
    } catch (e) {
      debugPrint('❌ getCurrentUser error: $e');
      return null;
    }
  }

  // ─── Helper: Get or create profile ────────────────────────────
  Future<AppUser?> _getOrCreateProfile(User user) async {
    try {
      debugPrint('🔍 _getOrCreateProfile for user: ${user.email}');

      var profileData = await _supabase
          .from('profiles')
          .select('role, display_name, avatar_url')
          .eq('id', user.id)
          .maybeSingle();

      if (profileData == null) {
        final email = user.email!;
        debugPrint('📝 Creating profile for user: $email');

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

        debugPrint('✅ Profile created with role: pending');
      } else {
        debugPrint('✅ Profile found with role: ${profileData['role']}');
      }

      // Use null-aware operators safely – they are correct here because
      // profileData could theoretically be null if the second fetch fails.
      return AppUser(
        id: user.id,
        email: user.email!,
        role: profileData?['role'] as String? ?? 'pending',
        displayName: profileData?['display_name'] as String?,
        avatarUrl: profileData?['avatar_url'] as String?,
      );
    } catch (e) {
      debugPrint('❌ _getOrCreateProfile error: $e');
      return null;
    }
  }
}