// lib/services/notification_stream_service.dart
import 'dart:async';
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
  bool _skipNextRefresh = false;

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
      // silent
    }
  }

  // ─── Play notification sound ────────────────────────────────────
  Future<void> _playNotificationSound() async {
    try {
      await _audioPlayer.play(AssetSource(_notificationSound));
    } catch (e) {
      // silent
    }
  }

  // ─── Refresh (used by real‑time) ──────────────────────────────────
  Future<void> _refresh() async {
    if (_currentUserId == null || _skipNextRefresh) {
      _skipNextRefresh = false;
      return;
    }

    try {
      final fresh = await _service.fetchNotifications(_currentUserId!, limit: 50);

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
        await _playNotificationSound();
      }
    } catch (e) {
      // silent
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
            _scheduleRefresh();
          },
        )
        .subscribe((status, [error]) {
          if (error != null) {
            Future.delayed(const Duration(seconds: 10), () {
              if (!_isDisposed && _channel != null) {
                _channel?.subscribe();
              }
            });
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
      // silent
    }
  }

  Future<void> markAllAsRead() async {
    if (_currentUserId == null) return;
    try {
      await _service.markAllAsRead(_currentUserId!);
      _notifications = _notifications.map((n) => n.copyWith(isRead: true)).toList();
      _controller.add(_notifications);
    } catch (e) {
      // silent
    }
  }

  // ─── Add notification (used by other providers) ────────────────────
  Future<void> addNotification({
    required String title,
    required String message,
    String icon = 'bell',
    String color = 'primary',
    String? entityType,
    String? entityId,
    Map<String, dynamic>? metadata,
  }) async {
    if (_currentUserId == null) return;

    _skipNextRefresh = true;

    try {
      final newNotification = await _service.createNotification(
        userId: _currentUserId!,
        title: title,
        message: message,
        icon: icon,
        color: color,
        entityType: entityType,
        entityId: entityId,
        metadata: metadata,
      );

      _notifications.insert(0, newNotification);
      if (_notifications.length > 50) _notifications.removeLast();

      _controller.add(_notifications);
      await _playNotificationSound();

      Future.delayed(const Duration(milliseconds: 1500), () {
        _skipNextRefresh = false;
      });
    } catch (e) {
      _skipNextRefresh = false;
    }
  }
}