// lib/widgets/notification_bell.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/models/system_notification.dart';
import 'package:retail_pos/services/notification_stream_service.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

/// A polished notification bell with real‑time counter and a dropdown
/// that displays the list of notifications.
class NotificationBell extends StatefulWidget {
  final NotificationStreamService service;
  final bool isMobile;
  final Color iconColor;
  final double dropdownWidth;
  final double dropdownHeight;

  const NotificationBell({
    super.key,
    required this.service,
    this.isMobile = false,
    this.iconColor = Colors.white,
    this.dropdownWidth = 480,
    this.dropdownHeight = 560,
  });

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  int _bellAnimationTrigger = 0;
  int _badgeAnimationTrigger = 0;
  int _previousUnreadCount = 0;

  // ─── Hover state ──────────────────────────────────────────────────
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<SystemNotification>>(
      stream: widget.service.notificationsStream,
      initialData: widget.service.notifications,
      builder: (context, snapshot) {
        final notifications = snapshot.data ?? [];
        final unreadCount = notifications.where((n) => !n.isRead).length;

        // Trigger animations on count change
        if (unreadCount > _previousUnreadCount) {
          _bellAnimationTrigger++;
          _badgeAnimationTrigger++;
        } else if (unreadCount < _previousUnreadCount) {
          _badgeAnimationTrigger++;
        }
        _previousUnreadCount = unreadCount;

        return SizedBox(
          width: 48,
          height: 48,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // ─── Animated Bell Icon with Hover ────────────────────
              MouseRegion(
                onEnter: (_) => setState(() => _isHovered = true),
                onExit: (_) => setState(() => _isHovered = false),
                child: AnimatedScale(
                  scale: _isHovered ? 1.1 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  child: Animate(
                    key: ValueKey('bell_$_bellAnimationTrigger'),
                    effects: [
                      if (unreadCount > 0 && _bellAnimationTrigger > 0)
                        ScaleEffect(
                          begin: const Offset(1, 1),
                          end: const Offset(1.25, 1.25),
                          curve: Curves.elasticOut,
                          duration: 600.ms,
                        ),
                      if (unreadCount > 0 && _bellAnimationTrigger > 0)
                        ShakeEffect(
                          duration: 600.ms,
                          curve: Curves.easeInOut,
                          hz: 4,
                          offset: const Offset(4, 0),
                        ),
                    ],
                    child: IconButton(
                      icon: Icon(
                        PhosphorIcons.bell,
                        size: widget.isMobile ? 22 : 26,
                        color: widget.iconColor,
                      ),
                      onPressed: () {
                        _showNotificationDropdown(context, notifications);
                      },
                      tooltip: 'Notifications',
                      padding: const EdgeInsets.all(8.0),
                    ),
                  ),
                ),
              ),

              // ─── Animated Badge ──────────────────────────────────
              if (unreadCount > 0)
                Positioned(
                  right: 4,
                  top: 4,
                  child: Animate(
                    key: ValueKey('badge_$_badgeAnimationTrigger'),
                    effects: [
                      ScaleEffect(
                        begin: const Offset(0.5, 0.5),
                        end: const Offset(1, 1),
                        curve: Curves.elasticOut,
                        duration: 500.ms,
                      ),
                      FadeEffect(
                        begin: 0.4,
                        end: 1,
                        duration: 400.ms,
                      ),
                    ],
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                      child: Center(
                        child: Text(
                          unreadCount > 9 ? '9+' : '$unreadCount',
                          style: AppTypography.labelSmall.copyWith(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  void _showNotificationDropdown(BuildContext context, List<SystemNotification> notifications) {
    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final Offset offset = renderBox.localToGlobal(Offset.zero);
    final double x = offset.dx - (widget.dropdownWidth / 2) + 24;
    final double y = offset.dy + (widget.isMobile ? 56 : 70);

    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(x, y, 0, 0),
      items: [
        PopupMenuItem(
          padding: EdgeInsets.zero,
          child: _buildDropdownContent(notifications),
        ),
      ],
      elevation: AppDimensions.elevationMedium,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
      ),
      color: AppColors.surface,
    );
  }

  Widget _buildDropdownContent(List<SystemNotification> notifications) {
    final screenWidth = MediaQuery.of(context).size.width;
    final effectiveWidth = (widget.dropdownWidth > screenWidth - 32)
        ? screenWidth - 32
        : widget.dropdownWidth;

    return Animate(
      effects: [
        SlideEffect(
          begin: const Offset(0, -0.05),
          end: Offset.zero,
          curve: Curves.easeOutCubic,
          duration: 350.ms,
        ),
        FadeEffect(
          begin: 0,
          end: 1,
          duration: 300.ms,
        ),
      ],
      child: Container(
        width: effectiveWidth,
        height: widget.dropdownHeight,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
          boxShadow: [
            BoxShadow(
              color: AppColors.cardShadow.withValues(alpha: 0.06),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ─── Minimal Header ──────────────────────────────────────
            _buildHeader(notifications),
            // ─── List ──────────────────────────────────────────────────
            Expanded(
              child: notifications.isEmpty
                  ? _buildEmptyState()
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        vertical: 4,
                        horizontal: 4,
                      ),
                      itemCount: notifications.length,
                      separatorBuilder: (_, __) => Divider(
                        color: AppColors.border.withValues(alpha: 0.3),
                        height: 1,
                        indent: 12,
                        endIndent: 12,
                      ),
                      itemBuilder: (context, index) {
                        final notif = notifications[index];
                        return _buildNotificationItem(notif, index);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Minimal Header ──────────────────────────────────────────────
  Widget _buildHeader(List<SystemNotification> notifications) {
    final hasUnread = notifications.where((n) => !n.isRead).isNotEmpty;
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.md,
        AppDimensions.sm,
        AppDimensions.md,
        AppDimensions.xs,
      ),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: AppColors.border,
            width: 0.5,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              PhosphorIcons.bell,
              size: 14,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: AppDimensions.sm),
          Text(
            'Notifications',
            style: AppTypography.titleMedium.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: isMobile ? 15 : 16,
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          if (hasUnread)
            TextButton(
              onPressed: () => widget.service.markAllAsRead(),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                ),
              ),
              child: Text(
                isMobile ? 'Read all' : 'Mark all read',
                style: AppTypography.labelMedium.copyWith(
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary,
                  fontSize: isMobile ? 10 : 11,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            PhosphorIcons.bellSlash,
            size: 36,
            color: AppColors.textMuted.withValues(alpha: 0.4),
          ),
          const SizedBox(height: AppDimensions.sm),
          Text(
            'No notifications',
            style: AppTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppDimensions.xs),
          Text(
            'We\'ll let you know when something happens.',
            style: AppTypography.caption.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Helper: map notification to icon based on content ──────────
  IconData _getIconForNotification(SystemNotification notif) {
    // If the service already provided a specific icon (not the default bell), use it
    if (notif.icon != PhosphorIcons.bell && notif.icon != PhosphorIconsFill.bell) {
      return notif.icon;
    }

    // Otherwise, infer from title or message
    final text = (notif.title + ' ' + notif.message).toLowerCase();

    if (text.contains('archiv')) {
      return PhosphorIcons.archive;
    } else if (text.contains('restock') || text.contains('stock') && text.contains('add')) {
      return PhosphorIcons.plusCircle;
    } else if (text.contains('sale') || text.contains('order') || text.contains('transaction')) {
      return PhosphorIcons.shoppingCart;
    } else if (text.contains('return')) {
      return PhosphorIcons.arrowCounterClockwise;
    } else if (text.contains('adjustment') || text.contains('adjust')) {
      return PhosphorIcons.scales;
    } else if (text.contains('user') || text.contains('cashier')) {
      return PhosphorIcons.user;
    } else if (text.contains('product') || text.contains('item')) {
      return PhosphorIcons.package;
    } else if (text.contains('category')) {
      return PhosphorIcons.folder;
    } else if (text.contains('supplier')) {
      return PhosphorIcons.truck;
    } else if (text.contains('warning') || text.contains('alert') || text.contains('critical')) {
      return PhosphorIcons.warning;
    } else if (text.contains('info') || text.contains('update')) {
      return PhosphorIcons.info;
    } else {
      // fallback
      return PhosphorIcons.bell;
    }
  }

  // ─── Minimal Notification Item ────────────────────────────────────
  Widget _buildNotificationItem(SystemNotification notif, int index) {
    final localTime = notif.createdAt.toLocal();
    final formattedTime = DateFormat('MMM d, h:mm a').format(localTime);
    final icon = _getIconForNotification(notif);

    return Animate(
      delay: (30 * index).ms,
      effects: [
        SlideEffect(
          begin: const Offset(-0.03, 0),
          end: Offset.zero,
          curve: Curves.easeOutCubic,
          duration: 300.ms,
        ),
        FadeEffect(
          begin: 0,
          end: 1,
          duration: 250.ms,
        ),
      ],
      child: InkWell(
        onTap: () => widget.service.markAsRead(notif.id),
        splashColor: AppColors.primary.withValues(alpha: 0.04),
        highlightColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.sm,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon – smaller and more subtle
              Container(
                margin: const EdgeInsets.only(top: 1),
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: notif.color.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 14,
                  color: notif.color,
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              // Content – more compact
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notif.title,
                            style: AppTypography.bodySmall.copyWith(
                              fontWeight: notif.isRead ? FontWeight.w400 : FontWeight.w600,
                              fontSize: 13,
                              color: notif.isRead
                                  ? AppColors.textSecondary
                                  : AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (!notif.isRead)
                          Container(
                            width: 6,
                            height: 6,
                            margin: const EdgeInsets.only(left: 4),
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 1),
                    Text(
                      notif.message,
                      style: AppTypography.caption.copyWith(
                        fontSize: 12,
                        color: notif.isRead
                            ? AppColors.textMuted
                            : AppColors.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          PhosphorIcons.clock,
                          size: 10,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          formattedTime,
                          style: AppTypography.caption.copyWith(
                            fontSize: 9,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}