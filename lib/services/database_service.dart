import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

extension SupabaseSafeExecute on SupabaseClient {
  /// Executes a database request with built‑in retry for clock‑skew (PGRST303).
  Future<T> safeExecute<T>(
    Future<T> Function() query, {
    int maxRetries = 15, // increased for maximum resilience
  }) async {
    int attempts = 0;
    while (true) {
      try {
        return await query();
      } on PostgrestException catch (e) {
        final code = e.code?.toString() ?? '';
        final msg = (e.message ?? '').toLowerCase();
        final isClockSkew = code == 'PGRST303' ||
            msg.contains('jwt issued at future') ||
            msg.contains('pgrst303');

        if (isClockSkew && attempts < maxRetries) {
          attempts++;
          // Exponential backoff, capped at 120 seconds
          int delaySec = 1 << (attempts + 1); // 4,8,16,32,64,128,...
          if (delaySec > 120) delaySec = 120;
          debugPrint('🔄 Clock‑skew (attempt $attempts/$maxRetries) → waiting ${delaySec}s and refreshing session...');

          await Future.delayed(Duration(seconds: delaySec));
          await _refreshSessionWithRetry();
          // Additional pause after refresh to allow propagation
          await Future.delayed(const Duration(seconds: 2));

          debugPrint('🔄 Retrying after refresh...');
        } else {
          debugPrint('❌ Non‑retryable PostgrestException: ${e.message}');
          rethrow;
        }
      } catch (e) {
        // Non‑Postgrest exceptions are not retried
        debugPrint('❌ Unhandled exception in safeExecute: $e');
        rethrow;
      }
    }
  }

  /// Helper to refresh the session with its own retry logic.
  Future<void> _refreshSessionWithRetry() async {
    int attempts = 0;
    const maxRetries = 6;
    while (true) {
      try {
        await auth.refreshSession();
        return;
      } catch (e) {
        final isClockSkew = e is PostgrestException &&
            (e.code == 'PGRST303' ||
                (e.message.toLowerCase().contains('jwt issued at future') ?? false));
        if (isClockSkew && attempts < maxRetries) {
          attempts++;
          int delaySec = 1 << (attempts + 2); // 8,16,32,64,128,...
          if (delaySec > 120) delaySec = 120;
          debugPrint('🔄 Refresh attempt $attempts failed with clock skew, waiting ${delaySec}s...');
          await Future.delayed(Duration(seconds: delaySec));
        } else {
          debugPrint('❌ Refresh failed: $e');
          rethrow;
        }
      }
    }
  }
}