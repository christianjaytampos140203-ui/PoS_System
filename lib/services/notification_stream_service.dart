// lib/services/notification_stream_service.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:audioplayers/audioplayers.dart';
import '../models/system_notification.dart';
import '../services/system_notification_service.dart';

/// Singleton service that manages notifications via a broadcast stream.
/// This isolates notifications from the main UI tree to prevent freezes.
class NotificationStreamService {
  static final NotificationStreamService _instance = NotificationStreamService._internal();
  factory NotificationStreamService() => _instance;
  NotificationStreamService._internal();

  final SystemNotificationService _service = SystemNotificationService();

  // ─── Audio Player ──────────────────────────────────────────────────
  final AudioPlayer _audioPlayer = AudioPlayer();
  static const String _notificationSound = 'sounds/notification.mp3';

  // ─── Stream Controller ──────────────────────────────────────────
  final _controller = StreamController<List<SystemNotification>>.broadcast();
  Stream<List<SystemNotification>> get notificationsStream => _controller.stream;

  // ─── State ──────────────────────────────────────────────────────
  List<SystemNotification> _notifications = [];
  String? _currentUserId;
  RealtimeChannel? _channel;
  bool _isDisposed = false;
  Timer? _debounceTimer;
  bool _skipNextRefresh = false; // Prevents double refresh after local add

  // ─── Getters ──────────────────────────────────────────────────────
  List<SystemNotification> get notifications => List.unmodifiable(_notifications);
  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  // ─── Initialize ──────────────────────────────────────────────────
  void init(String userId) {
    if (_currentUserId == userId && _notifications.isNotEmpty) return;
    _currentUserId = userId;
    _subscribeToRealtime();
    _loadNotifications();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _debounceTimer?.cancel();
    _channel?.unsubscribe();
    _audioPlayer.dispose();
    _controller.close();
  }

  // ─── Load initial notifications ──────────────────────────────────
  Future<void> _loadNotifications() async {
    if (_currentUserId == null) return;
    try {
      _notifications = await _service.fetchNotifications(_currentUserId!, limit: 50);
      _controller.add(_notifications);
    } catch (e) {
      debugPrint('❌ Load notifications error: $e');
    }
  }

  // ─── Play notification sound ────────────────────────────────────
  Future<void> _playNotificationSound() async {
    try {
      await _audioPlayer.play(AssetSource(_notificationSound));
      debugPrint('🔊 Notification sound played');
    } catch (e) {
      debugPrint('⚠️ Failed to play notification sound: $e');
    }
  }

  // ─── Refresh (used by real‑time) ──────────────────────────────────
  Future<void> _refresh() async {
    if (_currentUserId == null || _skipNextRefresh) {
      _skipNextRefresh = false; // reset the flag
      return;
    }

    try {
      final fresh = await _service.fetchNotifications(_currentUserId!, limit: 50);

      // Detect meaningful changes: different count, new IDs, or unread count changed
      final oldIds = _notifications.map((n) => n.id).toSet();
      final newIds = fresh.map((n) => n.id).toSet();
      final oldUnread = _notifications.where((n) => !n.isRead).length;
      final newUnread = fresh.where((n) => !n.isRead).length;

      final hasChanges = (oldIds.length != newIds.length) ||
                         !oldIds.containsAll(newIds) ||
                         oldUnread != newUnread;

      if (hasChanges) {
        _notifications = fresh;
        _controller.add(_notifications);
        debugPrint('📬 Notifications updated: ${_notifications.length} total, $unreadCount unread');
        // Play sound when new notifications arrive
        await _playNotificationSound();
      } else {
        debugPrint('⏭️ No changes to notifications – skipping rebuild');
      }
    } catch (e) {
      debugPrint('❌ Refresh error: $e');
    }
  }

  // ─── Real‑time subscription (only on INSERT) ────────────────────
  void _subscribeToRealtime() {
    if (_currentUserId == null || _isDisposed) return;
    final supabase = Supabase.instance.client;

    final channelName = 'notifications_user_${_currentUserId!}';
    _channel = supabase
        .channel(channelName)
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'system_notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: _currentUserId!,
          ),
          callback: (_) {
            debugPrint('🔔 New notification received');
            _scheduleRefresh();
          },
        )
        .subscribe((status, [error]) {
          if (error != null) {
            debugPrint('❌ Real‑time error: $error');
            // Retry after a delay if not disposed
            Future.delayed(const Duration(seconds: 10), () {
              if (!_isDisposed && _channel != null) {
                _channel?.subscribe();
              }
            });
          } else {
            debugPrint('✅ Subscribed to notifications');
          }
        });
  }

  // ─── Debounce ──────────────────────────────────────────────────────
  void _scheduleRefresh() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(seconds: 1), _refresh);
  }

  // ─── Mark as read ──────────────────────────────────────────────────
  Future<void> markAsRead(String id) async {
    try {
      await _service.markAsRead(id);
      final index = _notifications.indexWhere((n) => n.id == id);
      if (index != -1) {
        _notifications[index] = _notifications[index].copyWith(isRead: true);
        _controller.add(_notifications);
      }
    } catch (e) {
      debugPrint('❌ markAsRead error: $e');
    }
  }

  Future<void> markAllAsRead() async {
    if (_currentUserId == null) return;
    try {
      await _service.markAllAsRead(_currentUserId!);
      _notifications = _notifications.map((n) => n.copyWith(isRead: true)).toList();
      _controller.add(_notifications);
    } catch (e) {
      debugPrint('❌ markAllAsRead error: $e');
    }
  }

  // ─── Add notification (used by other providers) ────────────────────
  /// Adds a new notification to the database and updates the stream.
  /// The `_skipNextRefresh` flag prevents the real‑time callback from
  /// triggering an extra refresh immediately after this local insert.
  Future<void> addNotification({
    required String title,
    required String message,
    String icon = 'bell',
    String color = 'primary',
  }) async {
    if (_currentUserId == null) return;

    // Prevent the upcoming real‑time INSERT event from causing a refresh
    _skipNextRefresh = true;

    try {
      final newNotification = await _service.createNotification(
        userId: _currentUserId!,
        title: title,
        message: message,
        icon: icon,
        color: color,
      );

      // Insert at the top and keep only the latest 50
      _notifications.insert(0, newNotification);
      if (_notifications.length > 50) _notifications.removeLast();

      _controller.add(_notifications);
      debugPrint('🔔 Local notification added: $title');
      // Play sound for local notifications as well
      await _playNotificationSound();

      // Re‑enable refresh after a short delay (in case of multiple rapid events)
      Future.delayed(const Duration(milliseconds: 1500), () {
        _skipNextRefresh = false;
      });
    } catch (e) {
      _skipNextRefresh = false; // reset on error
      debugPrint('❌ addNotification error: $e');
    }
  }
}