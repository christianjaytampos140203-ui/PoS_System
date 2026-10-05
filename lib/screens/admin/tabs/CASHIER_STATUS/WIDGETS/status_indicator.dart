// lib/screens/admin/tabs/CASHIER_STATUS/WIDGETS/status_indicator.dart
import 'package:flutter/material.dart';
import 'package:retail_pos/theme/app_colors.dart';

class StatusIndicator extends StatelessWidget {
  final bool isOnline;
  final bool isIdle;
  final bool isOffline;

  const StatusIndicator({
    super.key,
    required this.isOnline,
    required this.isIdle,
    required this.isOffline,
  });

  @override
  Widget build(BuildContext context) {
    Color color;
    bool animate = false;
    if (isOnline) {
      color = AppColors.success;
      animate = true;
    } else if (isIdle) {
      color = AppColors.warning;
      animate = false;
    } else {
      color = AppColors.textMuted;
      animate = false;
    }
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: animate
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.4),
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
              ]
            : [],
      ),
    );
  }
}