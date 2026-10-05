// lib/models/system_notification.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../theme/app_colors.dart';

/// Represents a system‑wide notification for the current user.
class SystemNotification {
  final String id;
  final String userId;
  final String title;
  final String message;
  final DateTime createdAt;
  final String iconName;   // e.g. 'userPlus', 'chat', 'command', 'userCircle'
  final String colorName;  // e.g. 'success', 'info', 'warning', 'primary'
  final bool isRead;
  final String? entityType; // e.g. 'product', 'variant'
  final String? entityId;   // ID of the entity
  final Map<String, dynamic>? metadata; // additional context

  SystemNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.createdAt,
    required this.iconName,
    required this.colorName,
    this.isRead = false,
    this.entityType,
    this.entityId,
    this.metadata,
  });

  factory SystemNotification.fromJson(Map<String, dynamic> json) {
    return SystemNotification(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: json['title'] as String,
      message: json['message'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      iconName: json['icon'] as String? ?? 'bell',
      colorName: json['color'] as String? ?? 'primary',
      isRead: json['is_read'] as bool? ?? false,
      entityType: json['entity_type'] as String?,
      entityId: json['entity_id'] as String?,
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'title': title,
    'message': message,
    'created_at': createdAt.toIso8601String(),
    'icon': iconName,
    'color': colorName,
    'is_read': isRead,
    'entity_type': entityType,
    'entity_id': entityId,
    'metadata': metadata,
  };

  // ─── Computed ──────────────────────────────────────────────────────

  /// Returns the corresponding Phosphor icon data.
  IconData get icon {
    switch (iconName) {
      case 'userPlus':
        return PhosphorIcons.userPlus;
      case 'chat':
        return PhosphorIcons.chat;
      case 'command':
        return PhosphorIcons.command;
      case 'userCircle':
        return PhosphorIcons.userCircle;
      case 'warning':
        return PhosphorIcons.warning;
      case 'x_circle':
        return PhosphorIcons.xCircle;
      case 'check_circle':
        return PhosphorIcons.checkCircle;
      case 'bell':
      default:
        return PhosphorIcons.bell;
    }
  }

  /// Returns the color from the theme’s palette.
  Color get color {
    switch (colorName) {
      case 'success':
        return AppColors.success;
      case 'info':
        return AppColors.info;
      case 'warning':
        return AppColors.warning;
      case 'error':
        return AppColors.error;
      case 'primary':
      default:
        return AppColors.primary;
    }
  }

  String get timeAgo {
    final now = DateTime.now();
    final diff = now.difference(createdAt);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'Just now';
  }

  String get formattedTime {
    final format = DateFormat('MMM dd, hh:mm a');
    return format.format(createdAt);
  }

  SystemNotification copyWith({
    String? id,
    String? userId,
    String? title,
    String? message,
    DateTime? createdAt,
    String? iconName,
    String? colorName,
    bool? isRead,
    String? entityType,
    String? entityId,
    Map<String, dynamic>? metadata,
  }) {
    return SystemNotification(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      message: message ?? this.message,
      createdAt: createdAt ?? this.createdAt,
      iconName: iconName ?? this.iconName,
      colorName: colorName ?? this.colorName,
      isRead: isRead ?? this.isRead,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      metadata: metadata ?? this.metadata,
    );
  }
}