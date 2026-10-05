// lib/services/status_service.dart
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/cashier_status.dart';
import '../models/cashier_session_status.dart';

class StatusService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ─── Original method ──────────────────────────────────────────────────
  Future<List<CashierStatus>> fetchCashierStatus({DateTime? selectedDate}) async {
    final date = selectedDate ?? DateTime.now();
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final profiles = await _supabase
        .from('profiles')
        .select('id, display_name, avatar_url, last_login_at, last_activity_at')
        .eq('role', 'cashier');

    final salesList = await _supabase
        .from('sales')
        .select('cashier_id, total')
        .gte('created_at', startOfDay.toIso8601String())
        .lt('created_at', endOfDay.toIso8601String());

    final salesMap = <String, List<Map<String, dynamic>>>{};
    for (var sale in salesList) {
      final cId = sale['cashier_id'] as String;
      salesMap.putIfAbsent(cId, () => []).add(sale);
    }

    final statuses = <CashierStatus>[];
    for (var p in profiles) {
      final id = p['id'] as String;
      final displayName = p['display_name'] as String? ?? 'Unknown';
      final avatarUrl = p['avatar_url'] as String?;
      final lastLogin = p['last_login_at'] != null
          ? DateTime.parse(p['last_login_at']).toLocal()
          : null;
      final lastActivity = p['last_activity_at'] != null
          ? DateTime.parse(p['last_activity_at']).toLocal()
          : null;

      final todaySales = salesMap[id] ?? [];
      final revenue = todaySales.fold(0.0, (sum, s) => sum + (s['total'] as num).toDouble());

      statuses.add(CashierStatus(
        id: id,
        displayName: displayName,
        avatarUrl: avatarUrl,
        lastLogin: lastLogin,
        lastActivity: lastActivity,
        todaySalesCount: todaySales.length,
        todayRevenue: revenue,
      ));
    }
    return statuses;
  }

  // ─── Extended method – uses last_activity_at for online detection ──
  Future<List<CashierSessionStatus>> fetchCashierSessionStatus({DateTime? selectedDate}) async {
    final date = selectedDate ?? DateTime.now();
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    // 1. Profiles (including email)
    final profiles = await _supabase
        .from('profiles')
        .select('id, display_name, email, avatar_url, last_login_at, last_activity_at')
        .eq('role', 'cashier');

    // 2. Get open sessions from cashier_sessions (for duration and session ID)
    //    This is the source of truth for session start/end.
    Map<String, Map<String, dynamic>> openSessions = {};
    try {
      final sessionsQuery = await _supabase
          .from('cashier_sessions')
          .select('cashier_id, id, login_time, logout_time')
          .filter('logout_time', 'is', 'null')
          .order('login_time', ascending: false);

      for (var s in sessionsQuery) {
        final cId = s['cashier_id'] as String;
        if (!openSessions.containsKey(cId)) {
          openSessions[cId] = s;
        }
      }
    } catch (e) {
      // silently ignore
    }

    // 3. Sales for the selected date
    final salesList = await _supabase
        .from('sales')
        .select('cashier_id, total')
        .gte('created_at', startOfDay.toIso8601String())
        .lt('created_at', endOfDay.toIso8601String());

    final salesMap = <String, List<Map<String, dynamic>>>{};
    for (var sale in salesList) {
      final cId = sale['cashier_id'] as String;
      salesMap.putIfAbsent(cId, () => []).add(sale);
    }

    final result = <CashierSessionStatus>[];
    final now = DateTime.now();

    for (var p in profiles) {
      final id = p['id'] as String;
      final displayName = p['display_name'] as String? ?? 'Unknown';
      final email = p['email'] as String?;
      final avatarUrl = p['avatar_url'] as String?;
      final lastLogin = p['last_login_at'] != null
          ? DateTime.parse(p['last_login_at']).toLocal()
          : null;
      final lastActivity = p['last_activity_at'] != null
          ? DateTime.parse(p['last_activity_at']).toLocal()
          : null;

      // ─── Determine session start ──────────────────────────────
      // Use cashier_sessions as the authoritative source for active sessions.
      DateTime? sessionStart;
      String? sessionId;
      DateTime? sessionEnd;
      Duration? sessionDuration;

      final sessionData = openSessions[id];
      if (sessionData != null) {
        sessionStart = DateTime.parse(sessionData['login_time']).toLocal();
        sessionId = sessionData['id'] as String;
        if (sessionData['logout_time'] != null) {
          sessionEnd = DateTime.parse(sessionData['logout_time']).toLocal();
          sessionDuration = sessionEnd.difference(sessionStart);
        }
      }
      // Do NOT fallback to last_login_at – it is a different event.

      final todaySales = salesMap[id] ?? [];
      final revenue = todaySales.fold(0.0, (sum, s) => sum + (s['total'] as num).toDouble());

      final baseStatus = CashierStatus(
        id: id,
        displayName: displayName,
        avatarUrl: avatarUrl,
        lastLogin: lastLogin,
        lastActivity: lastActivity,
        todaySalesCount: todaySales.length,
        todayRevenue: revenue,
      );

      result.add(CashierSessionStatus(
        status: baseStatus,
        email: email,
        currentSessionId: sessionId,
        sessionStart: sessionStart,
        sessionEnd: sessionEnd,
        sessionDuration: sessionDuration,
      ));
    }

    // Sort: Online first, then Idle, Disconnected, Offline, Never logged in
    result.sort((a, b) {
      final order = {'Online': 0, 'Idle': 1, 'Disconnected': 2, 'Offline': 3, 'Never logged in': 4};
      final aOrder = order[a.statusLabel] ?? 5;
      final bOrder = order[b.statusLabel] ?? 5;
      if (aOrder != bOrder) return aOrder.compareTo(bOrder);
      if (a.lastActivity == null && b.lastActivity != null) return 1;
      if (a.lastActivity != null && b.lastActivity == null) return -1;
      if (a.lastActivity != null && b.lastActivity != null) {
        return b.lastActivity!.compareTo(a.lastActivity!);
      }
      return a.displayName.compareTo(b.displayName);
    });

    return result;
  }

  // ─── Session management methods ─────────────────────────────
  Future<void> logSessionStart(String cashierId, {Map<String, dynamic>? deviceInfo}) async {
    try {
      final nowUtc = DateTime.now().toUtc();
      await _supabase.from('cashier_sessions').insert({
        'cashier_id': cashierId,
        'login_time': nowUtc.toIso8601String(),
        'device_info': deviceInfo,
      });
      // We do NOT update last_login_at here – that's a separate event.
      // last_login_at should be updated on actual login, not on session start.
    } catch (e) {
      // silently ignore
    }
  }

  Future<void> logSessionEnd(String cashierId) async {
    try {
      final sessions = await _supabase
          .from('cashier_sessions')
          .select('id')
          .eq('cashier_id', cashierId)
          .filter('logout_time', 'is', 'null')
          .order('login_time', ascending: false)
          .limit(1);

      if (sessions.isNotEmpty) {
        final sessionId = sessions.first['id'] as String;
        final nowUtc = DateTime.now().toUtc();
        await _supabase
            .from('cashier_sessions')
            .update({
              'logout_time': nowUtc.toIso8601String(),
            })
            .eq('id', sessionId);
      }
    } catch (e) {
      // silently ignore
    }
  }

  // ─── Update last activity (heartbeat) ────────────────────────────
  Future<void> updateLastActivity(String cashierId) async {
    try {
      final nowUtc = DateTime.now().toUtc();
      await _supabase
          .from('profiles')
          .update({'last_activity_at': nowUtc.toIso8601String()})
          .eq('id', cashierId);
    } catch (e) {
      // silently ignore
    }
  }
}