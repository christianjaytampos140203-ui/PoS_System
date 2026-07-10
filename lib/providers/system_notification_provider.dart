import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/system_notification.dart';
import '../services/system_notification_service.dart';

class SystemNotificationProvider extends ChangeNotifier {
  static const int _maxNotifications = 50; // limit to prevent memory bloat

  final SystemNotificationService _service = SystemNotificationService();

  List<SystemNotification> _notifications = [];
  bool _isLoading = false;
  String? _error;
  String? _currentUserId;
  RealtimeChannel? _channel;
  bool _isDisposed = false;
  Timer? _debounceTimer;
  final int _lastUnreadCount = 0;
  final int _lastListLength = 0;

  List<SystemNotification> get notifications => _notifications;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  void init(String userId) {
    if (_currentUserId != userId) {
      _currentUserId = userId;
      _subscribeToRealtime();
      loadNotifications();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _debounceTimer?.cancel();
    _channel?.unsubscribe();
    super.dispose();
  }

  // ─── Real‑time subscription – only on INSERT ────────────────────
  void _subscribeToRealtime() {
    if (_currentUserId == null) return;
    final supabase = Supabase.instance.client;

    final channelName = 'system_notifications_user_${_currentUserId!}';
    _channel = supabase
        .channel(channelName)
        .onPostgresChanges(
          event: PostgresChangeEvent.insert, // ✅ only on new notifications
          schema: 'public',
          table: 'system_notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: _currentUserId!,
          ),
          callback: (payload) {
            debugPrint('🔔 New system notification inserted');
            _scheduleRefresh();
          },
        )
        .subscribe((status, [error]) {
          if (error != null) {
            debugPrint('❌ System notification real‑time error: $error');
            Future.delayed(const Duration(seconds: 10), () {
              if (!_isDisposed && _channel != null) {
                debugPrint('🔄 Retrying real‑time subscription...');
                _channel?.subscribe();
              }
            });
          } else {
            debugPrint('✅ Subscribed to system_notifications (INSERT only)');
          }
        });
  }

  // ─── Debounced refresh with change detection ────────────────────
  void _scheduleRefresh() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(seconds: 1), () {
      if (!_isDisposed) {
        _refreshNotifications();
      }
    });
  }

  Future<void> _refreshNotifications() async {
    if (_currentUserId == null) return;
    try {
      final fresh = await _service.fetchNotifications(
        _currentUserId!,
        limit: _maxNotifications,
      );

      // Only update if the list actually changed
      final currentIds = _notifications.map((n) => n.id).toSet();
      final freshIds = fresh.map((n) => n.id).toSet();

      // Check if there are new notifications or count changed
      final hasNew = freshIds.difference(currentIds).isNotEmpty;
      final countChanged = fresh.length != _notifications.length;
      final unreadChanged = fresh.where((n) => !n.isRead).length != unreadCount;

      if (hasNew || countChanged || unreadChanged) {
        _notifications = fresh;
        notifyListeners();
        debugPrint('📬 Notifications updated: ${_notifications.length} total, $unreadCount unread');
      } else {
        debugPrint('⏭️ No changes to notifications – skipping rebuild');
      }
    } catch (e) {
      debugPrint('❌ Notification refresh error: $e');
    }
  }

  // ─── Public methods ──────────────────────────────────────────────

  Future<void> loadNotifications() async {
    if (_currentUserId == null) return;
    _setLoading(true);
    try {
      _notifications = await _service.fetchNotifications(
        _currentUserId!,
        limit: _maxNotifications,
      );
      _error = null;
    } catch (e) {
      _error = e.toString();
      _notifications = [];
    } finally {
      _setLoading(false);
    }
  }

  Future<void> markAsRead(String id) async {
    try {
      await _service.markAsRead(id);
      final index = _notifications.indexWhere((n) => n.id == id);
      if (index != -1) {
        _notifications[index] = _notifications[index].copyWith(isRead: true);
        notifyListeners();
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
      notifyListeners();
    } catch (e) {
      debugPrint('❌ markAllAsRead error: $e');
    }
  }

  Future<void> addNotification({
    required String title,
    required String message,
    String icon = 'bell',
    String color = 'primary',
  }) async {
    if (_currentUserId == null) return;
    try {
      final newNotification = await _service.createNotification(
        userId: _currentUserId!,
        title: title,
        message: message,
        icon: icon,
        color: color,
      );
      // Insert at top and respect limit
      _notifications.insert(0, newNotification);
      if (_notifications.length > _maxNotifications) {
        _notifications = _notifications.take(_maxNotifications).toList();
      }
      notifyListeners();
    } catch (e) {
      debugPrint('❌ addNotification error: $e');
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}