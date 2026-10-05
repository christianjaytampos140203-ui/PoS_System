// lib/screens/cashier/widgets/held_orders_dialog.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../providers/held_order_provider.dart';
import '../../../providers/cart_provider.dart';
import '../../../providers/product_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';

class HeldOrdersDialog extends StatefulWidget {
  const HeldOrdersDialog({super.key});

  @override
  State<HeldOrdersDialog> createState() => _HeldOrdersDialogState();
}

class _HeldOrdersDialogState extends State<HeldOrdersDialog> with SingleTickerProviderStateMixin {
  bool _isResuming = false;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final heldProvider = Provider.of<HeldOrderProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.id;
      if (userId != null) {
        heldProvider.loadHeldOrders(userId);
      }
      _animationController.forward();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final heldProvider = Provider.of<HeldOrderProvider>(context);
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final productProvider = Provider.of<ProductProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.user?.id;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
      ),
      insetPadding: const EdgeInsets.all(AppDimensions.md),
      backgroundColor: AppColors.surface,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: 580,
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        padding: const EdgeInsets.all(AppDimensions.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppDimensions.sm),
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                  ),
                  child: Icon(
                    PhosphorIcons.clockCounterClockwise,
                    color: Colors.white,
                    size: AppDimensions.iconMedium,
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Text(
                  'Held Orders',
                  style: AppTypography.headingMedium.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(PhosphorIcons.x, color: AppColors.textSecondary),
                  onPressed: () => Navigator.pop(context),
                  splashRadius: 20,
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),
            // Body
            Expanded(
              child: FadeTransition(
                opacity: _animationController,
                child: _buildContent(
                  context,
                  heldProvider,
                  userId,
                  cartProvider,
                  productProvider,
                ),
              ),
            ),
            if (!heldProvider.isLoading)
              Padding(
                padding: const EdgeInsets.only(top: AppDimensions.sm),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                      ),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    HeldOrderProvider provider,
    String? userId,
    CartProvider cartProvider,
    ProductProvider productProvider,
  ) {
    if (provider.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (provider.error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(PhosphorIcons.warning, color: AppColors.error, size: 48),
            const SizedBox(height: AppDimensions.md),
            Text(
              'Error loading held orders',
              style: AppTypography.headingSmall.copyWith(color: AppColors.error),
            ),
            const SizedBox(height: AppDimensions.xs),
            Text(
              provider.error!,
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppDimensions.sm),
            ElevatedButton(
              onPressed: () {
                if (userId != null) provider.loadHeldOrders(userId);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final orders = provider.heldOrders;
    if (orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(PhosphorIcons.clockCounterClockwise, size: 64, color: AppColors.textMuted),
            const SizedBox(height: AppDimensions.md),
            Text(
              'No held orders',
              style: AppTypography.headingSmall.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppDimensions.xs),
            Text(
              'Orders you place on hold will appear here.',
              style: AppTypography.bodyMedium.copyWith(color: AppColors.textMuted),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      itemCount: orders.length,
      separatorBuilder: (_, __) => const Divider(color: AppColors.border, height: 1),
      itemBuilder: (context, index) {
        final order = orders[index];
        final itemCount = order.items.length;
        final total = order.total;
        final createdAt = order.createdAt;
        final formattedTime = DateFormat('h:mm a, MMM d').format(createdAt);
        final customer = order.customerName ?? 'Guest';

        // Build tooltip content: list of items
        final tooltipContent = order.items.map((item) {
          final variantText = item.variantName != null ? ' (${item.variantName})' : '';
          return '${item.quantity}× ${item.productName}$variantText @ ₱${item.unitPrice.toStringAsFixed(2)}';
        }).join('\n');

        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: AppDimensions.xs),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
            side: BorderSide(color: AppColors.border.withValues(alpha: 0.3)),
          ),
          child: Tooltip(
            message: tooltipContent,
            preferBelow: false,
            verticalOffset: 20,
            textStyle: AppTypography.bodySmall.copyWith(color: Colors.white),
            decoration: BoxDecoration(
              color: AppColors.textPrimary,
              borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: AppDimensions.md, vertical: AppDimensions.xs),
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '$itemCount',
                    style: AppTypography.headingSmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              title: Text(
                customer,
                style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '₱${total.toStringAsFixed(2)} · $itemCount item${itemCount > 1 ? 's' : ''}',
                    style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
                  ),
                  Text(
                    formattedTime,
                    style: AppTypography.caption.copyWith(color: AppColors.textMuted, fontSize: 10),
                  ),
                ],
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(PhosphorIcons.trash, color: AppColors.error, size: 18),
                    onPressed: _isResuming
                        ? null
                        : () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (_) => AlertDialog(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                                ),
                                title: const Text('Delete Held Order?'),
                                content: const Text('This action cannot be undone.'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context, false),
                                    child: const Text('Cancel'),
                                  ),
                                  ElevatedButton(
                                    onPressed: () => Navigator.pop(context, true),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.error,
                                      foregroundColor: Colors.white,
                                    ),
                                    child: const Text('Delete'),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true && userId != null) {
                              await provider.deleteOrder(order.id, userId);
                            }
                          },
                    tooltip: 'Delete',
                  ),
                  const SizedBox(width: AppDimensions.xs),
                  ElevatedButton(
                    onPressed: _isResuming
                        ? null
                        : () async {
                            // ... (same resume logic with conflict handling)
                            if (cartProvider.items.isNotEmpty) {
                              final action = await showDialog<String>(
                                context: context,
                                builder: (_) => AlertDialog(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                                  ),
                                  title: const Text('Current Cart Has Items'),
                                  content: const Text(
                                    'Your current cart contains items. What would you like to do?',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context, 'cancel'),
                                      child: const Text('Cancel'),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.pop(context, 'discard'),
                                      child: const Text('Discard Current'),
                                    ),
                                    ElevatedButton(
                                      onPressed: () => Navigator.pop(context, 'hold'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        foregroundColor: Colors.white,
                                      ),
                                      child: const Text('Hold Current & Resume'),
                                    ),
                                  ],
                                ),
                              );
                              if (action == null || action == 'cancel') return;
                              if (action == 'hold') {
                                final heldProvider = Provider.of<HeldOrderProvider>(context, listen: false);
                                final auth = Provider.of<AuthProvider>(context, listen: false);
                                final cashierId = auth.user?.id;
                                if (cashierId != null) {
                                  final newOrder = await heldProvider.holdCurrentOrder(
                                    cashierId: cashierId,
                                    cartProvider: cartProvider,
                                  );
                                  if (newOrder == null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Failed to hold current cart: ${heldProvider.error}'),
                                        backgroundColor: AppColors.error,
                                      ),
                                    );
                                    return;
                                  }
                                }
                              }
                              if (action == 'discard') {
                                cartProvider.clearCart();
                              }
                            }

                            setState(() => _isResuming = true);
                            final success = await provider.resumeOrder(
                              heldOrderId: order.id,
                              cartProvider: cartProvider,
                              productProvider: productProvider,
                              cashierId: userId!,
                            );
                            setState(() => _isResuming = false);
                            if (success) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Order resumed successfully'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Failed to resume order: ${provider.error}'),
                                  backgroundColor: AppColors.error,
                                ),
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.md, vertical: AppDimensions.xs),
                    ),
                    child: _isResuming
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            'Resume',
                            style: AppTypography.labelSmall.copyWith(
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}