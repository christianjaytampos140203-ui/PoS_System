import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/app_user.dart';

class UserService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ─── Fetch all users ──────────────────────────────────────────────
  Future<List<AppUser>> fetchUsers() async {
    try {
      debugPrint('📡 Fetching users...');
      final response = await _supabase
          .from('profiles')
          .select()
          .order('role', ascending: true);
      debugPrint('✅ Fetched ${(response as List).length} users');
      return (response as List).map((json) => AppUser.fromJson(json)).toList();
    } catch (e) {
      debugPrint('❌ Fetch users error: $e');
      rethrow;
    }
  }

  // ─── Fetch a single user's profile by ID ──────────────────────────
  Future<AppUser?> fetchUserProfile(String userId) async {
    try {
      debugPrint('📡 Fetching user profile for ID: $userId');
      final response = await _supabase
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (response == null) {
        debugPrint('⚠️ No profile found for user: $userId');
        return null;
      }

      final user = AppUser.fromJson(response);
      debugPrint('✅ Fetched user: ${user.displayName ?? user.email}');
      return user;
    } catch (e) {
      debugPrint('❌ fetchUserProfile error: $e');
      return null;
    }
  }

  // ─── Update profile (general) ─────────────────────────────────────
  Future<void> updateProfile(
    String userId, {
    String? displayName,
    String? avatarUrl,
    String? phone,
    String? role,
  }) async {
    // ✅ Guard: prevent currently logged-in user from changing their own role
    final currentUserId = _supabase.auth.currentUser?.id;
    if (role != null && currentUserId == userId) {
      debugPrint('🚫 Blocked attempt to change own role to "$role" for user $userId');
      throw Exception('You cannot change your own role.');
    }

    try {
      final data = <String, dynamic>{};
      if (displayName != null && displayName.isNotEmpty) {
        data['display_name'] = displayName;
      }
      if (avatarUrl != null && avatarUrl.isNotEmpty) {
        data['avatar_url'] = avatarUrl;
      }
      if (phone != null && phone.isNotEmpty) {
        data['phone'] = phone;
      }
      if (role != null && role.isNotEmpty) {
        data['role'] = role;
      }

      if (data.isEmpty) {
        debugPrint('ℹ️ No fields to update for user $userId');
        return;
      }

      data['updated_at'] = DateTime.now().toIso8601String();

      debugPrint('📦 Updating profile for user $userId with data: $data');

      await _supabase
          .from('profiles')
          .update(data)
          .eq('id', userId);

      debugPrint('✅ Profile updated successfully');
    } catch (e) {
      debugPrint('❌ Update profile error: $e');
      rethrow;
    }
  }

  // ─── Complete profile (for new users) ─────────────────────────────
  Future<void> completeProfile({
    required String userId,
    required String displayName,
    required String phone,
    required String role,
  }) async {
    try {
      debugPrint('📝 Completing profile for user: $userId');
      await updateProfile(
        userId,
        displayName: displayName,
        phone: phone,
        role: role,
      );
      debugPrint('✅ Profile completed successfully');
    } catch (e) {
      debugPrint('❌ Complete profile error: $e');
      rethrow;
    }
  }

  // ─── Delete a user profile (admin only) ──────────────────────────
  Future<void> deleteUser(String userId) async {
    try {
      debugPrint('🗑️ Deleting user profile: $userId');
      await _supabase.from('profiles').delete().eq('id', userId);
      debugPrint('✅ User profile deleted');
    } catch (e) {
      debugPrint('❌ Delete user error: $e');
      rethrow;
    }
  }

  // ─── Avatar upload ──────────────────────────────────────────────
  Future<String?> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    required String filename,
  }) async {
    try {
      debugPrint('⬆️ Uploading avatar for user: $userId');
      final extension = filename.split('.').last;
      final fileName = '${userId}_${DateTime.now().millisecondsSinceEpoch}.$extension';
      final path = 'avatars/$fileName';

      await _supabase.storage.from('avatars').uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              cacheControl: '3600',
            ),
          );

      final publicUrl = _supabase.storage.from('avatars').getPublicUrl(path);
      debugPrint('✅ Avatar uploaded: $publicUrl');
      return publicUrl;
    } catch (e) {
      debugPrint('❌ Avatar upload error: $e');
      return null;
    }
  }

  // ─── Update last_login_at on login ──────────────────────────────
  Future<void> updateLastLogin(String userId) async {
    try {
      await _supabase
          .from('profiles')
          .update({
            'last_login_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', userId);
      debugPrint('✅ Updated last_login_at for user $userId');
    } catch (e) {
      debugPrint('❌ Failed to update last_login_at: $e');
    }
  }

  // ─── Clear last_login_at on logout ──────────────────────────────
  Future<void> clearLastLogin(String userId) async {
    try {
      await _supabase
          .from('profiles')
          .update({'last_login_at': null})
          .eq('id', userId);
      debugPrint('✅ Cleared last_login_at for user $userId');
    } catch (e) {
      debugPrint('❌ Failed to clear last_login_at: $e');
    }
  }

  // ─── Update last_activity_at (for online status) ───────────────────
  Future<void> updateLastActivity(String userId) async {
    try {
      await _supabase
          .from('profiles')
          .update({
            'last_activity_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', userId);
      debugPrint('✅ Updated last_activity_at for user $userId');
    } catch (e) {
      debugPrint('❌ Failed to update last_activity_at: $e');
    }
  }

  // ─── Clear last_activity_at (on logout) ────────────────────────────
  Future<void> clearLastActivity(String userId) async {
    try {
      await _supabase
          .from('profiles')
          .update({'last_activity_at': null})
          .eq('id', userId);
      debugPrint('✅ Cleared last_activity_at for user $userId');
    } catch (e) {
      debugPrint('❌ Failed to clear last_activity_at: $e');
    }
  }

  // ─── Get last viewed stock movements timestamp ──────────────────
  Future<DateTime?> getLastViewedStockMovements(String userId) async {
    try {
      final response = await _supabase
          .from('profiles')
          .select('last_viewed_stock_movements_at')
          .eq('id', userId)
          .maybeSingle();
      if (response == null) return null;
      final timestamp = response['last_viewed_stock_movements_at'] as String?;
      return timestamp != null ? DateTime.parse(timestamp).toLocal() : null;
    } catch (e) {
      debugPrint('❌ getLastViewedStockMovements error: $e');
      return null;
    }
  }

  // ─── Update last viewed stock movements timestamp ────────────────
  Future<void> updateLastViewedStockMovements(String userId) async {
    try {
      await _supabase
          .from('profiles')
          .update({
            'last_viewed_stock_movements_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', userId);
      debugPrint('✅ Updated last_viewed_stock_movements_at for user $userId');
    } catch (e) {
      debugPrint('❌ updateLastViewedStockMovements error: $e');
    }
  }
}