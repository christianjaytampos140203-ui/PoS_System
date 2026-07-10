import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/theme/app_colors.dart';

class SearchResult {
  final String id;
  final String type; // 'product', 'category', 'sale', 'cashier', 'stock_movement', 'notification'
  final String title;
  final String subtitle;
  final String iconName;
  final String colorName;
  final DateTime createdAt;
  final Map<String, dynamic> metadata;

  SearchResult({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.iconName,
    required this.colorName,
    required this.createdAt,
    required this.metadata,
  });

  factory SearchResult.fromJson(Map<String, dynamic> json) {
    return SearchResult(
      id: json['id'] as String,
      // The SQL function returns the column as 'result_type' to avoid ambiguity
      type: json['result_type'] as String? ?? json['type'] as String? ?? 'unknown',
      title: json['title'] as String,
      subtitle: json['subtitle'] as String ?? '',
      iconName: json['icon'] as String ?? 'bell',
      colorName: json['color'] as String ?? 'primary',
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      metadata: json['metadata'] as Map<String, dynamic>? ?? {},
    );
  }

  /// Map icon name to PhosphorIconData
  IconData get icon {
    switch (iconName) {
      case 'package':
        return PhosphorIcons.package;
      case 'folder':
        return PhosphorIcons.folder;
      case 'receipt':
        return PhosphorIcons.receipt;
      case 'user':
        return PhosphorIcons.user;
      case 'clock':
        return PhosphorIcons.clock;
      case 'bell':
        return PhosphorIcons.bell;
      default:
        return PhosphorIcons.magnifyingGlass;
    }
  }

  /// Map color name to a MaterialColor or specific color
  Color get color {
    switch (colorName) {
      case 'primary':
        return AppColors.primary;
      case 'success':
        return AppColors.success;
      case 'warning':
        return AppColors.warning;
      case 'error':
        return AppColors.error;
      case 'info':
        return AppColors.info;
      default:
        return AppColors.primary;
    }
  }
}