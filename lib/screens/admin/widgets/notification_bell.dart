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
              // ─── Animated Bell Icon ──────────────────────────────
              Animate(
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
                      offset: const Offset(4, 0), // horizontal shake in pixels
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
      elevation: AppDimensions.elevationHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
      ),
      color: AppColors.surface,
    );
  }

  Widget _buildDropdownContent(List<SystemNotification> notifications) {
    // Responsive width: never exceed screen width minus padding
    final screenWidth = MediaQuery.of(context).size.width;
    final effectiveWidth = (widget.dropdownWidth > screenWidth - 32)
        ? screenWidth - 32
        : widget.dropdownWidth;

    return Animate(
      effects: [
        SlideEffect(
          begin: const Offset(0, -0.08),
          end: Offset.zero,
          curve: Curves.easeOutCubic,
          duration: 400.ms,
        ),
        FadeEffect(
          begin: 0,
          end: 1,
          duration: 400.ms,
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
              color: AppColors.cardShadow.withValues(alpha: 0.08),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ─── Header ──────────────────────────────────────────────
            _buildHeader(notifications),
            // ─── List ──────────────────────────────────────────────────
            Expanded(
              child: notifications.isEmpty
                  ? _buildEmptyState()
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppDimensions.xs,
                        horizontal: AppDimensions.xs,
                      ),
                      itemCount: notifications.length,
                      separatorBuilder: (_, __) => Divider(
                        color: AppColors.border.withValues(alpha: 0.3),
                        height: 1,
                        indent: AppDimensions.md,
                        endIndent: AppDimensions.md,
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

  // ─── Header ──────────────────────────────────────────────────────────
  Widget _buildHeader(List<SystemNotification> notifications) {
    final hasUnread = notifications.where((n) => !n.isRead).isNotEmpty;
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.md,
        AppDimensions.md,
        AppDimensions.md,
        AppDimensions.sm,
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
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              PhosphorIcons.bell,
              size: 18,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: AppDimensions.sm),
          Flexible(
            child: Text(
              'Notifications',
              style: AppTypography.titleLarge.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                fontSize: isMobile ? 16 : 18,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (hasUnread) ...[
            const SizedBox(width: AppDimensions.sm),
            TextButton.icon(
              onPressed: () => widget.service.markAllAsRead(),
              icon: Icon(
                PhosphorIcons.checkCircle,
                size: isMobile ? 14 : 16,
                color: AppColors.primary,
              ),
              label: Text(
                isMobile ? 'Mark read' : 'Mark all read',
                style: AppTypography.labelMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                  fontSize: isMobile ? 10 : 12,
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 6 : 8,
                  vertical: isMobile ? 2 : 4,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.borderLight.withValues(alpha: 0.4),
              shape: BoxShape.circle,
            ),
            child: Icon(
              PhosphorIcons.bellSlash,
              size: 40,
              color: AppColors.textMuted.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: AppDimensions.md),
          Text(
            'No notifications yet',
            style: AppTypography.headingMedium.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: AppDimensions.xs),
          Text(
            'We\'ll notify you when something happens.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textMuted,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationItem(SystemNotification notif, int index) {
    final localTime = notif.createdAt.toLocal();
    final formattedTime = DateFormat('MMM dd, h:mm a').format(localTime);

    return Animate(
      delay: (50 * index).ms,
      effects: [
        SlideEffect(
          begin: const Offset(-0.08, 0),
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
      child: InkWell(
        onTap: () => widget.service.markAsRead(notif.id),
        splashColor: AppColors.primary.withValues(alpha: 0.05),
        highlightColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.md,
            vertical: AppDimensions.sm,
          ),
          decoration: BoxDecoration(
            color: notif.isRead
                ? Colors.transparent
                : AppColors.primary.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 2),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: notif.color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  notif.icon,
                  size: 18,
                  color: notif.color,
                ),
              ),
              const SizedBox(width: AppDimensions.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notif.title,
                            style: AppTypography.bodyMedium.copyWith(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: notif.isRead
                                  ? AppColors.textSecondary
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (!notif.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(left: 4),
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      notif.message,
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 13,
                        color: notif.isRead
                            ? AppColors.textMuted
                            : AppColors.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          PhosphorIcons.clock,
                          size: 12,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          formattedTime,
                          style: AppTypography.caption.copyWith(
                            fontSize: 11,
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