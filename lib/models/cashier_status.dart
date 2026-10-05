// models/cashier_status.dart
class CashierStatus {
  final String id;
  final String displayName;
  final String? avatarUrl;
  final String? email;
  final DateTime? lastLogin;       // NEW: when user logged in (for duration)
  final DateTime? lastActivity;    // UPDATED: now from last_activity_at (for online status)
  final int todaySalesCount;
  final double todayRevenue;

  // ─── Constructor ──────────────────────────────────────────────
  CashierStatus({
    required this.id,
    required this.displayName,
    this.avatarUrl,
    this.email,
    this.lastLogin,
    this.lastActivity,
    required this.todaySalesCount,
    required this.todayRevenue,
  });

  // ─── Computed properties ──────────────────────────────────────
  /// True if the cashier has been active within the last 2 minutes.
  bool get isActive {
    if (lastActivity == null) return false;
    return DateTime.now().difference(lastActivity!).inMinutes < 2;
  }

  /// Human‑readable time since last activity (e.g. "5m ago", "2h ago").
  String get activeDuration {
    if (lastActivity == null) return 'Never';
    final diff = DateTime.now().difference(lastActivity!);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'Just now';
  }

  /// Human‑readable total online time since login (e.g. "2h 15m").
  String get onlineDuration {
    if (lastLogin == null) return 'Never logged in';
    final diff = DateTime.now().difference(lastLogin!);
    if (diff.inDays > 0) return '${diff.inDays}d ${diff.inHours % 24}h';
    if (diff.inHours > 0) return '${diff.inHours}h ${diff.inMinutes % 60}m';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m';
    return 'Just now';
  }

  CashierStatus copyWith({
    String? id,
    String? displayName,
    String? avatarUrl,
    DateTime? lastLogin,
    DateTime? lastActivity,
    int? todaySalesCount,
    double? todayRevenue,
  }) {
    return CashierStatus(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      lastLogin: lastLogin ?? this.lastLogin,
      lastActivity: lastActivity ?? this.lastActivity,
      todaySalesCount: todaySalesCount ?? this.todaySalesCount,
      todayRevenue: todayRevenue ?? this.todayRevenue,
    );
  }

  @override
  String toString() {
    return 'CashierStatus(id: $id, displayName: $displayName, avatarUrl: $avatarUrl, lastLogin: $lastLogin, lastActivity: $lastActivity, todaySalesCount: $todaySalesCount, todayRevenue: $todayRevenue)';
  }
}