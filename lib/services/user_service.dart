import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/app_user.dart';
import 'database_service.dart';

class UserService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ─── Fetch all users ──────────────────────────────────────────────
  Future<List<AppUser>> fetchUsers() async {
    try {
      return await _supabase.safeExecute(() async {
        final response = await _supabase
            .from('profiles')
            .select()
            .order('role', ascending: true);
        return (response as List).map((json) => AppUser.fromJson(json)).toList();
      });
    } catch (e) {
      rethrow;
    }
  }

  // ─── Fetch a single user's profile by ID ──────────────────────────
  Future<AppUser?> fetchUserProfile(String userId) async {
    try {
      return await _supabase.safeExecute(() async {
        final response = await _supabase
            .from('profiles')
            .select()
            .eq('id', userId)
            .maybeSingle();

        if (response == null) return null;
        return AppUser.fromJson(response);
      });
    } catch (e) {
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
    final currentUserId = _supabase.auth.currentUser?.id;
    if (role != null && currentUserId == userId) {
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

      if (data.isEmpty) return;

      data['updated_at'] = DateTime.now().toIso8601String();

      await _supabase.safeExecute(() async {
        await _supabase
            .from('profiles')
            .update(data)
            .eq('id', userId);
      });
    } catch (e) {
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
      await updateProfile(
        userId,
        displayName: displayName,
        phone: phone,
        role: role,
      );
    } catch (e) {
      rethrow;
    }
  }

  // ─── Delete a user profile (admin only) ──────────────────────────
  Future<void> deleteUser(String userId) async {
    try {
      await _supabase.safeExecute(() async {
        await _supabase.from('profiles').delete().eq('id', userId);
      });
    } catch (e) {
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

      return _supabase.storage.from('avatars').getPublicUrl(path);
    } catch (e) {
      return null;
    }
  }

  // ─── Update last_login_at on login ──────────────────────────────
  Future<void> updateLastLogin(String userId) async {
    try {
      await _supabase.safeExecute(() async {
        await _supabase
            .from('profiles')
            .update({
              'last_login_at': DateTime.now().toUtc().toIso8601String(),
            })
            .eq('id', userId);
      });
    } catch (e) {
      // silent
    }
  }

  // ─── Clear last_login_at on logout ──────────────────────────────
  Future<void> clearLastLogin(String userId) async {
    try {
      await _supabase.safeExecute(() async {
        await _supabase
            .from('profiles')
            .update({'last_login_at': null})
            .eq('id', userId);
      });
    } catch (e) {
      // silent
    }
  }

  // ─── Update last_activity_at (for online status) ───────────────────
  Future<void> updateLastActivity(String userId) async {
    try {
      await _supabase.safeExecute(() async {
        await _supabase
            .from('profiles')
            .update({
              'last_activity_at': DateTime.now().toUtc().toIso8601String(),
            })
            .eq('id', userId);
      });
    } catch (e) {
      // silent
    }
  }

  // ─── Clear last_activity_at (on logout) ────────────────────────────
  Future<void> clearLastActivity(String userId) async {
    try {
      await _supabase.safeExecute(() async {
        await _supabase
            .from('profiles')
            .update({'last_activity_at': null})
            .eq('id', userId);
      });
    } catch (e) {
      // silent
    }
  }

  // ─── Get last viewed stock movements timestamp ──────────────────
  Future<DateTime?> getLastViewedStockMovements(String userId) async {
    try {
      return await _supabase.safeExecute(() async {
        final response = await _supabase
            .from('profiles')
            .select('last_viewed_stock_movements_at')
            .eq('id', userId)
            .maybeSingle();
        if (response == null) return null;
        final timestamp = response['last_viewed_stock_movements_at'] as String?;
        return timestamp != null ? DateTime.parse(timestamp).toLocal() : null;
      });
    } catch (e) {
      return null;
    }
  }

  // ─── Update last viewed stock movements timestamp ────────────────
  Future<void> updateLastViewedStockMovements(String userId) async {
    try {
      await _supabase.safeExecute(() async {
        await _supabase
            .from('profiles')
            .update({
              'last_viewed_stock_movements_at': DateTime.now().toUtc().toIso8601String(),
            })
            .eq('id', userId);
      });
    } catch (e) {
      // silent
    }
  }
}