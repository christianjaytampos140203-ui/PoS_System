// lib/services/notification_service_locator.dart
import 'notification_stream_service.dart';

class NotificationServiceLocator {
  static NotificationStreamService? _instance;

  static void init(NotificationStreamService instance) {
    _instance = instance;
  }

  static NotificationStreamService get I {
    if (_instance == null) {
      throw Exception('NotificationStreamService not initialized. Call init() first.');
    }
    return _instance!;
  }
}