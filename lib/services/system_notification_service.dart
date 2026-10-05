// lib/services/system_notification_service.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/system_notification.dart';

class SystemNotificationService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Fetch all notifications for the current user.
  Future<List<SystemNotification>> fetchNotifications(
    String userId, {
    int limit = 50,
  }) async {
    try {
      final response = await _supabase
          .from('system_notifications')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(limit);
      return (response as List)
          .map((json) => SystemNotification.fromJson(json))
          .toList();
    } catch (e) {
      debugPrint('❌ fetchNotifications error: $e');
      rethrow;
    }
  }

  /// Mark a single notification as read.
  Future<void> markAsRead(String notificationId) async {
    try {
      await _supabase
          .from('system_notifications')
          .update({'is_read': true})
          .eq('id', notificationId);
    } catch (e) {
      debugPrint('❌ markAsRead error: $e');
      rethrow;
    }
  }

  /// Mark all notifications for the current user as read.
  Future<void> markAllAsRead(String userId) async {
    try {
      await _supabase
          .from('system_notifications')
          .update({'is_read': true})
          .eq('user_id', userId);
    } catch (e) {
      debugPrint('❌ markAllAsRead error: $e');
      rethrow;
    }
  }

  /// Create a new system notification.
  Future<SystemNotification> createNotification({
    required String userId,
    required String title,
    required String message,
    String icon = 'bell',
    String color = 'primary',
    String? entityType,
    String? entityId,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final data = {
        'user_id': userId,
        'title': title,
        'message': message,
        'icon': icon,
        'color': color,
        'is_read': false,
        'entity_type': entityType,
        'entity_id': entityId,
        'metadata': metadata,
      };
      final response = await _supabase
          .from('system_notifications')
          .insert(data)
          .select()
          .single();
      return SystemNotification.fromJson(response);
    } catch (e) {
      debugPrint('❌ createNotification error: $e');
      rethrow;
    }
  }

  /// Delete a notification (optional).
  Future<void> deleteNotification(String notificationId) async {
    try {
      await _supabase
          .from('system_notifications')
          .delete()
          .eq('id', notificationId);
    } catch (e) {
      debugPrint('❌ deleteNotification error: $e');
      rethrow;
    }
  }

  /// Count unread notifications for the user.
  Future<int> countUnread(String userId) async {
    try {
      final response = await _supabase
          .from('system_notifications')
          .select('id')
          .eq('user_id', userId)
          .eq('is_read', false);
      return (response as List).length;
    } catch (e) {
      debugPrint('❌ countUnread error: $e');
      return 0;
    }
  }
}