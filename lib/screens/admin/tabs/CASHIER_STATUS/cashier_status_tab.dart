// lib/screens/admin/tabs/CASHIER_STATUS/cashier_status_tab.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:retail_pos/screens/admin/tabs/CASHIER_STATUS/WIDGETS/cashier_status_controller.dart';
import 'package:retail_pos/screens/admin/tabs/CASHIER_STATUS/WIDGETS/cashier_status_header.dart';
import 'package:retail_pos/screens/admin/tabs/CASHIER_STATUS/WIDGETS/cashier_status_table.dart';
import 'package:retail_pos/screens/admin/tabs/CASHIER_STATUS/WIDGETS/cashier_summary_section.dart';
import 'package:retail_pos/screens/admin/tabs/CASHIER_STATUS/WIDGETS/cashier_toolbar.dart';
import 'package:retail_pos/screens/admin/tabs/CASHIER_STATUS/WIDGETS/cashier_empty_state.dart';
import 'package:retail_pos/screens/admin/tabs/CASHIER_STATUS/WIDGETS/cashier_error_state.dart';
import 'package:retail_pos/screens/admin/tabs/CASHIER_STATUS/WIDGETS/cashier_loading_state.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';

class CashierStatusTab extends StatelessWidget {
  const CashierStatusTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CashierStatusController(),
      child: Consumer<CashierStatusController>(
        builder: (context, controller, child) {
          if (controller.loading && controller.rawStatuses.isEmpty) {
            return const CashierLoadingState();
          }
          if (controller.error != null) {
            return CashierErrorState(
              error: controller.error!,
              onRetry: controller.refresh,
            );
          }
          // Show empty state only if there are NO cashiers at all (unfiltered list is empty)
          if (controller.rawStatuses.isEmpty) {
            return const CashierEmptyState();
          }
          return RefreshIndicator(
            onRefresh: controller.refresh,
            color: AppColors.primary,
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.md), // increased from sm
              child: Column(
                children: [
                  const CashierStatusHeader(),
                  const SizedBox(height: AppDimensions.md), // increased from sm
                  const CashierSummarySection(),
                  const SizedBox(height: AppDimensions.md),
                  const CashierToolbar(),
                  const SizedBox(height: AppDimensions.md),
                  const Expanded(child: CashierStatusTable()),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}