// services/status_service.dart
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/cashier_status.dart';

class StatusService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Fetches cashier status for the given date.
  /// If [selectedDate] is null, uses today's date.
  Future<List<CashierStatus>> fetchCashierStatus({DateTime? selectedDate}) async {
    final date = selectedDate ?? DateTime.now();
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    // 1. Get all cashiers with their last_login_at and last_activity_at
    final profiles = await _supabase
        .from('profiles')
        .select('id, display_name, avatar_url, last_login_at, last_activity_at')
        .eq('role', 'cashier');

    // 2. For each cashier, fetch sales data for the selected date
    final List<CashierStatus> statuses = [];
    for (var profile in profiles as List) {
      final id = profile['id'] as String;
      final displayName = profile['display_name'] as String? ?? 'Unknown';
      final avatarUrl = profile['avatar_url'] as String?;

      final lastLoginAt = profile['last_login_at'] as String?;
      final lastActivityAt = profile['last_activity_at'] as String?;
      final lastLogin = lastLoginAt != null
          ? DateTime.parse(lastLoginAt).toLocal()
          : null;
      final lastActivity = lastActivityAt != null
          ? DateTime.parse(lastActivityAt).toLocal()
          : null;

      // Get sales for the selected date (including both bounds)
      final sales = await _supabase
          .from('sales')
          .select('total')
          .eq('cashier_id', id)
          .gte('created_at', startOfDay.toIso8601String())
          .lt('created_at', endOfDay.toIso8601String());

      final todaySales = sales as List;
      final todayRevenue = todaySales.fold(0.0, (sum, sale) => sum + (sale['total'] as num).toDouble());

      statuses.add(CashierStatus(
        id: id,
        displayName: displayName,
        avatarUrl: avatarUrl,
        lastLogin: lastLogin,           // NEW: for duration
        lastActivity: lastActivity,     // now from last_activity_at
        todaySalesCount: todaySales.length,
        todayRevenue: todayRevenue,
      ));
    }

    // Sort by active status first, then by last activity descending
    statuses.sort((a, b) {
      if (a.isActive && !b.isActive) return -1;
      if (!a.isActive && b.isActive) return 1;
      if (a.lastActivity == null && b.lastActivity != null) return 1;
      if (a.lastActivity != null && b.lastActivity == null) return -1;
      if (a.lastActivity != null && b.lastActivity != null) {
        return b.lastActivity!.compareTo(a.lastActivity!);
      }
      return 0;
    });

    return statuses;
  }
}