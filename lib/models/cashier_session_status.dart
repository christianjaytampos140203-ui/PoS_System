// lib/models/cashier_session_status.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'cashier_status.dart';
import '../theme/app_colors.dart';

class CashierSessionStatus {
  final CashierStatus status;
  final String? email;
  final String? currentSessionId;
  final DateTime? sessionStart;
  final DateTime? sessionEnd;
  final Duration? sessionDuration;

  CashierSessionStatus({
    required this.status,
    this.email,
    this.currentSessionId,
    this.sessionStart,
    this.sessionEnd,
    this.sessionDuration,
  });

  // ─── Computed status ──────────────────────────────────────────
  /// Returns the status label based on session info and last activity.
  /// Possible values: Online, Idle, Disconnected, Logged Out, Never logged in.
  String get statusLabel {
    // 1. No session at all
    if (sessionStart == null) {
      return 'Never logged in';
    }

    // 2. Session explicitly ended
    if (sessionEnd != null) {
      return 'Logged Out';
    }

    // 3. Session is active (sessionStart != null && sessionEnd == null)
    //    We need to check last activity to determine if they are truly online.
    final now = DateTime.now();

    // If we have no last activity, treat as disconnected.
    if (status.lastActivity == null) {
      return 'Disconnected';
    }

    final diff = now.difference(status.lastActivity!);
    if (diff.inMinutes < 2) {
      return 'Online';
    } else if (diff.inMinutes < 15) {
      return 'Idle';
    } else {
      return 'Disconnected';
    }
  }

  Color get statusColor {
    switch (statusLabel) {
      case 'Online':
        return AppColors.success;
      case 'Idle':
        return AppColors.warning;
      case 'Disconnected':
        return AppColors.error;
      case 'Logged Out':
        return AppColors.textMuted;
      case 'Never logged in':
        return AppColors.textMuted;
      default:
        return AppColors.textMuted;
    }
  }

  IconData get statusIcon {
    switch (statusLabel) {
      case 'Online':
        return PhosphorIcons.circleFill;
      case 'Idle':
        return PhosphorIcons.pause;
      case 'Disconnected':
        return PhosphorIcons.wifiSlash;
      case 'Logged Out':
        return PhosphorIcons.signOut;
      case 'Never logged in':
        return PhosphorIcons.power;
      default:
        return PhosphorIcons.question;
    }
  }

  String get sessionDurationFormatted {
    if (sessionDuration != null) {
      return _formatDuration(sessionDuration!);
    }
    if (sessionStart != null && sessionEnd == null) {
      return _formatDuration(DateTime.now().difference(sessionStart!));
    }
    return '--';
  }

  String _formatDuration(Duration d) {
    if (d.inDays > 0) return '${d.inDays}d ${d.inHours % 24}h';
    if (d.inHours > 0) return '${d.inHours}h ${d.inMinutes % 60}m';
    if (d.inMinutes > 0) return '${d.inMinutes}m';
    return '${d.inSeconds}s';
  }

  // ─── Human-readable formatted dates ─────────────────────────────
  String get formattedLastLogin {
    if (status.lastLogin == null) return 'Never';
    final formatter = DateFormat('MMMM d, yyyy • h:mm a', 'en_US');
    return formatter.format(status.lastLogin!);
  }

  /// Full formatted last activity (including date and time)
  String get formattedLastActivityFull {
    if (status.lastActivity == null) return 'No activity recorded';
    final formatter = DateFormat('MMMM d, yyyy • h:mm a', 'en_US');
    return formatter.format(status.lastActivity!);
  }

  /// Compact formatted last activity (time only if today, else date+time)
  String get formattedLastActivity {
    if (status.lastActivity == null) return 'Never';
    final now = DateTime.now();
    final activity = status.lastActivity!;
    if (activity.year == now.year && activity.month == now.month && activity.day == now.day) {
      return DateFormat('h:mm a', 'en_US').format(activity);
    } else {
      return DateFormat('MMM d, yyyy • h:mm a', 'en_US').format(activity);
    }
  }

  // ─── Relative time helpers ──────────────────────────────────
  /// Returns a relative time string like "5 min ago" or "Never" if no activity.
  String get relativeLastActivity {
    if (status.lastActivity == null) return 'Never';
    final diff = DateTime.now().difference(status.lastActivity!);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'Just now';
  }

  // ─── Performance metrics ──────────────────────────────────────────
  String get averageBasket {
    if (todaySalesCount == 0) return '-';
    return '₱${(todayRevenue / todaySalesCount).toStringAsFixed(2)}';
  }

  String get salesPerHour => '-';

  // expose original properties for convenience
  String get id => status.id;
  String get displayName => status.displayName;
  String? get avatarUrl => status.avatarUrl;
  DateTime? get lastLogin => status.lastLogin;
  DateTime? get lastActivity => status.lastActivity;
  int get todaySalesCount => status.todaySalesCount;
  double get todayRevenue => status.todayRevenue;
}