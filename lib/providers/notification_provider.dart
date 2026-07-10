import 'package:flutter/material.dart';

/// Manages badge counts for sidebar navigation items.
/// You can increment, reset, or set counts.
class NotificationProvider extends ChangeNotifier {
  // Key: tab identifier (e.g., 'Sales'), value: current badge number
  final Map<String, int> _badges = {
    'Sales': 0,
    'Stock': 0,
    // Add more keys as needed
  };

  /// Get the current badge count for a given key.
  int getBadge(String key) => _badges[key] ?? 0;

  /// Get all badges as a map (read-only copy).
  Map<String, int> get allBadges => Map.unmodifiable(_badges);

  /// Increment the badge count for a key by a specific amount (default 1).
  void increment(String key, [int amount = 1]) {
    if (_badges.containsKey(key) && amount > 0) {
      _badges[key] = (_badges[key] ?? 0) + amount;
      notifyListeners();
    }
  }

  /// Decrement the badge count for a key by a specific amount (default 1),
  /// but never below 0.
  void decrement(String key, [int amount = 1]) {
    if (_badges.containsKey(key) && amount > 0) {
      final current = _badges[key] ?? 0;
      _badges[key] = (current - amount).clamp(0, current);
      notifyListeners();
    }
  }

  /// Reset the badge for a key to 0.
  void reset(String key) {
    if (_badges.containsKey(key)) {
      _badges[key] = 0;
      notifyListeners();
    }
  }

  /// Set the badge to a specific value (useful for server‑pushed counts).
  void setBadge(String key, int count) {
    if (_badges.containsKey(key)) {
      _badges[key] = count.clamp(0, count);
      notifyListeners();
    }
  }

  /// Set multiple badges at once from a map.
  void setBadges(Map<String, int> badges) {
    bool changed = false;
    for (final entry in badges.entries) {
      if (_badges.containsKey(entry.key)) {
        final newValue = entry.value.clamp(0, entry.value);
        if (_badges[entry.key] != newValue) {
          _badges[entry.key] = newValue;
          changed = true;
        }
      }
    }
    if (changed) notifyListeners();
  }

  /// Get the total sum of all badges.
  int getTotalBadges() {
    return _badges.values.fold(0, (sum, count) => sum + count);
  }

  /// Clear all badges.
  void clearAll() {
    for (final key in _badges.keys) {
      _badges[key] = 0;
    }
    notifyListeners();
  }
}