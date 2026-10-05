// lib/utils/logger.dart
import 'package:flutter/foundation.dart';

/// Simple structured logger – can be extended to send logs to remote service.
/// In production, you might send logs to a logging service (e.g., Firebase Crashlytics, Sentry, etc.)
/// but for now it prints to console in debug mode and can be extended.
class AppLogger {
  static const String _defaultTag = 'APP';

  /// Log an info message.
  static void info(String message, {String tag = _defaultTag}) {
    _log(message, tag: tag, level: 'INFO');
  }

  /// Log a warning message.
  static void warning(String message, {String tag = _defaultTag}) {
    _log(message, tag: tag, level: 'WARNING');
  }

  /// Log an error message with optional error object and stack trace.
  static void error(String message, {String tag = _defaultTag, Object? error, StackTrace? stackTrace}) {
    _log(message, tag: tag, level: 'ERROR', error: error, stackTrace: stackTrace);
  }

  /// Log a debug message (only shown in debug mode).
  static void debug(String message, {String tag = _defaultTag}) {
    if (kDebugMode) {
      _log(message, tag: tag, level: 'DEBUG');
    }
  }

  /// Internal logging method.
  static void _log(
    String message, {
    required String tag,
    required String level,
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (!kDebugMode) {
      // In production, you could send logs to a remote service.
      // For now, we only log in debug mode to avoid console spam.
      // But we still log errors even in production if you want to send them.
      // Uncomment below to log errors even in production:
      // if (level == 'ERROR') {
      //   // Send to remote service, e.g., Firebase Crashlytics
      //   // FirebaseCrashlytics.instance.recordError(message, stackTrace);
      // }
      return;
    }

    final timestamp = DateTime.now().toIso8601String();
    final buffer = StringBuffer()
      ..write('[$timestamp] ')
      ..write('[$level] ')
      ..write('[$tag] ')
      ..write(message);

    if (error != null) {
      buffer.write(' | Error: $error');
    }
    if (stackTrace != null) {
      buffer.write(' | StackTrace: $stackTrace');
    }

    // Use debugPrint to avoid truncation in Flutter console.
    debugPrint(buffer.toString());
  }

  /// Log a verbose message (only in debug mode).
  static void verbose(String message, {String tag = _defaultTag}) {
    if (kDebugMode) {
      _log(message, tag: tag, level: 'VERBOSE');
    }
  }

  /// Log a performance-related message.
  static void perf(String message, {String tag = _defaultTag}) {
    if (kDebugMode) {
      _log(message, tag: tag, level: 'PERF');
    }
  }

  /// Log a security-related message.
  static void security(String message, {String tag = _defaultTag}) {
    _log(message, tag: tag, level: 'SECURITY');
  }
}