import 'package:flutter/material.dart';

class AppColors {
  // ─── Brand ──────────────────────────────────────────────────────────
  static const Color primary = Color(0xFF0A1628);
  static const Color primaryLight = Color(0xFF1E3A5F);
  static const Color secondary = Color(0xFF475569);

  // ─── Background ────────────────────────────────────────────────────
  static const Color background = Color(0xFFF0F4F8);
  static const Color surface = Colors.white;

  // ─── Text ──────────────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF0A1628);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color textLight = Colors.white;

  // ─── Borders ──────────────────────────────────────────────────────
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderLight = Color(0xFFF1F5F9);

  // ─── Status ──────────────────────────────────────────────────────
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF97316);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // ─── Chart / UI ──────────────────────────────────────────────────
  static const Color cardShadow = Color(0xFF0A1628);

  // ─── Category Colors ──────────────────────────────────────────────
  static const Map<String, List<Color>> categoryGradients = {
    'Washing Essentials': [Color(0xFF0EA5E9), Color(0xFF06B6D4)],
    'Junk Foods': [Color(0xFFF97316), Color(0xFFFB923C)],
    'Grains': [Color(0xFF92400E), Color(0xFFD97706)],
    'Explosives': [Color(0xFFDC2626), Color(0xFFEF4444)],
    'Condiments': [Color(0xFF16A34A), Color(0xFF22C55E)],
    'Beverage': [Color(0xFF0891B2), Color(0xFF06B6D4)],
    'All': [Color(0xFF0A1628), Color(0xFF1E3A5F)],
  };

  // ─── Stock Status Colors ──────────────────────────────────────────
  static const Map<String, List<Color>> stockGradients = {
    'All': [Color(0xFF0A1628), Color(0xFF1E3A5F)],
    'Low Stock': [Color(0xFFF97316), Color(0xFFFB923C)],
    'Out of Stock': [Color(0xFFDC2626), Color(0xFFEF4444)],
  };

  // ─── Helper: Get category gradient ──────────────────────────────
  static List<Color> getCategoryGradient(String category) {
    return categoryGradients[category] ?? [Color(0xFF6B7280), Color(0xFF9CA3AF)];
  }

  // ─── Helper: Get stock gradient ──────────────────────────────────
  static List<Color> getStockGradient(String filter) {
    return stockGradients[filter] ?? [Color(0xFF0A1628), Color(0xFF1E3A5F)];
  }

  // ─── Pre‑defined Gradients ──────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF0A1628), Color(0xFF1E3A5F)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient primaryLightGradient = LinearGradient(
    colors: [Color(0xFF1E3A5F), Color(0xFF0EA5E9)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient successGradient = LinearGradient(
    colors: [Color(0xFF16A34A), Color(0xFF22C55E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient warningGradient = LinearGradient(
    colors: [Color(0xFFEA580C), Color(0xFFF97316)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient errorGradient = LinearGradient(
    colors: [Color(0xFFDC2626), Color(0xFFEF4444)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient infoGradient = LinearGradient(
    colors: [Color(0xFF2563EB), Color(0xFF3B82F6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient purpleGradient = LinearGradient(
    colors: [Color(0xFF7C3AED), Color(0xFF8B5CF6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}