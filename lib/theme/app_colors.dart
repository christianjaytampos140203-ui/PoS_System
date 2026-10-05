// lib/theme/app_colors.dart
import 'package:flutter/material.dart';

class AppColors {
  // ─── Brand (New Green Theme) ───────────────────────────────────────
  static const Color brandGreenDark = Color(0xFF004D40);
  static const Color brandGreenMedium = Color(0xFF00897B);
  static const Color brandGreenLight = Color(0xFF26A69A);
  static const Color brandGreenAccent = Color(0xFF4DB6AC);

  // ─── Old Brand (kept for backward compatibility) ──────────────────
  static const Color primary = Color(0xFF0A1628);
  static const Color highlightDark = Color(0xFF1E293B);
  static const Color primaryLight = Color(0xFF1E3A5F);
  static const Color primaryDark = Color(0xFF06101E);
  static const Color secondary = Color(0xFF475569);

  // ─── Additional brand shades ──────────────────────────────────────
  static const Color primarySurface = Color(0xFFE8EDF5);
  static const Color primaryContainer = Color(0xFFD4DCE8);
  static const Color onPrimary = Colors.white;
  static const Color onPrimaryLight = Color(0xFFB3C4D9);
  static const Color secondaryLight = Color(0xFF94A3B8);
  static const Color secondaryDark = Color(0xFF1E293B);

  // ─── Background ────────────────────────────────────────────────────
  static const Color background = Color(0xFFF0F4F8);
  static const Color surface = Colors.white;
  static const Color surfaceVariant = Color(0xFFF8FAFC);
  static const Color surfaceTint = Color(0xFFE2E8F0);

  // ─── NEW: Additional surface colors ────────────────────────────────
  static const Color surfaceAlt = Color(0xFFF5F7FA);
  static const Color surfaceRaised = Color(0xFFFAFBFC);

  // ─── Text ──────────────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF0A1628);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color textLight = Colors.white;
  static const Color textOnPrimary = Colors.white;

  // ─── Borders ──────────────────────────────────────────────────────
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderLight = Color(0xFFF1F5F9);
  static const Color borderDark = Color(0xFFCBD5E1);

  // ─── NEW: Subtle border ────────────────────────────────────────────
  static const Color borderSubtle = Color(0xFFE8ECF0);

  // ─── Status ──────────────────────────────────────────────────────
  static const Color success = Color(0xFF22C55E);
  static const Color successLight = Color(0xFF86EFAC);
  static const Color successDark = Color(0xFF15803D);
  static const Color warning = Color(0xFFF97316);
  static const Color warningLight = Color(0xFFFDBA74);
  static const Color warningDark = Color(0xFFC2410C);
  static const Color error = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFFCA5A5);
  static const Color errorDark = Color(0xFFB91C1C);
  static const Color info = Color(0xFF3B82F6);
  static const Color infoLight = Color(0xFF93C5FD);
  static const Color infoDark = Color(0xFF1D4ED8);

  // ─── Chart / UI ──────────────────────────────────────────────────
  static const Color cardShadow = Color(0xFF0A1628);
  static const Color overlay = Color(0x80000000);

  // ─── Additional semantic colors ──────────────────────────────────
  static const Color divider = Color(0xFFE2E8F0);
  static const Color highlight = Color(0xFFF1F5F9);
  static const Color disabled = Color(0xFFCBD5E1);
  static const Color shadow = Color(0x1A0A1628);

  // ─── Category Colors (extended) ──────────────────────────────────
  static const Map<String, List<Color>> categoryGradients = {
    'Washing Essentials': [Color(0xFF0EA5E9), Color(0xFF06B6D4)],
    'Junk Foods': [Color(0xFFF97316), Color(0xFFFB923C)],
    'Grains': [Color(0xFF92400E), Color(0xFFD97706)],
    'Explosives': [Color(0xFFDC2626), Color(0xFFEF4444)],
    'Condiments': [Color(0xFF16A34A), Color(0xFF22C55E)],
    'Beverage': [Color(0xFF0891B2), Color(0xFF06B6D4)],
    'All': [Color(0xFF0A1628), Color(0xFF1E3A5F)],
    'Dairy': [Color(0xFF7C3AED), Color(0xFF8B5CF6)],
    'Meat': [Color(0xFFDC2626), Color(0xFFEF4444)],
    'Vegetables': [Color(0xFF16A34A), Color(0xFF22C55E)],
    'Fruits': [Color(0xFFF97316), Color(0xFFFB923C)],
    'Bakery': [Color(0xFFB45309), Color(0xFFD97706)],
    'Snacks': [Color(0xFFE11D48), Color(0xFFFB7185)],
    'Frozen': [Color(0xFF0284C7), Color(0xFF38BDF8)],
    'Canned': [Color(0xFF475569), Color(0xFF94A3B8)],
    'Household': [Color(0xFF8B5CF6), Color(0xFFA78BFA)],
    'Personal Care': [Color(0xFFEC4899), Color(0xFFF472B6)],
  };

  // ─── Stock Status Colors ──────────────────────────────────────────
  static const Map<String, List<Color>> stockGradients = {
    'All': [Color(0xFF0A1628), Color(0xFF1E3A5F)],
    'Low Stock': [Color(0xFFF97316), Color(0xFFFB923C)],
    'Out of Stock': [Color(0xFFDC2626), Color(0xFFEF4444)],
  };

  // ─── Pre‑defined linear gradients ──────────────────────────────────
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

  static const LinearGradient neutralGradient = LinearGradient(
    colors: [Color(0xFF64748B), Color(0xFF94A3B8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient warmGradient = LinearGradient(
    colors: [Color(0xFFD97706), Color(0xFFF97316)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient coolGradient = LinearGradient(
    colors: [Color(0xFF0369A1), Color(0xFF06B6D4)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient vibrantGradient = LinearGradient(
    colors: [Color(0xFF7C3AED), Color(0xFFEC4899)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient dashboardGradient = LinearGradient(
    colors: [brandGreenDark, brandGreenLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ─── Helper: Get category gradient ────────────────────────────────
  static List<Color> getCategoryGradient(String category) {
    return categoryGradients[category] ?? [Color(0xFF6B7280), Color(0xFF9CA3AF)];
  }

  // ─── Helper: Get stock gradient ──────────────────────────────────
  static List<Color> getStockGradient(String filter) {
    return stockGradients[filter] ?? [Color(0xFF0A1628), Color(0xFF1E3A5F)];
  }

  // ─── Utility to get status color by string ──────────────────────
  static Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'success':
      case 'paid':
      case 'active':
      case 'in stock':
        return success;
      case 'warning':
      case 'pending':
      case 'low stock':
        return warning;
      case 'error':
      case 'failed':
      case 'out of stock':
      case 'archived':
        return error;
      case 'info':
      case 'processing':
        return info;
      default:
        return textSecondary;
    }
  }
}