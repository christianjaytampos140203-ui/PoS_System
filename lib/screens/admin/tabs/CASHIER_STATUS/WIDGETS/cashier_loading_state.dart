// widgets/cashier_loading_state.dart
import 'package:flutter/material.dart';
import 'package:retail_pos/theme/app_colors.dart';

class CashierLoadingState extends StatelessWidget {
  const CashierLoadingState({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // KPI cards skeleton (5 cards)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(5, (_) => _buildSkeletonCard()),
          ),
        ),
        // Toolbar skeleton
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              _buildSkeletonBox(width: 200, height: 36),
              const SizedBox(width: 8),
              _buildSkeletonBox(width: 100, height: 36),
              const SizedBox(width: 8),
              _buildSkeletonBox(width: 120, height: 36),
              const Spacer(),
              _buildSkeletonBox(width: 120, height: 36),
              const SizedBox(width: 8),
              _buildSkeletonBox(width: 80, height: 36),
            ],
          ),
        ),
        // Table header skeleton
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildSkeletonBox(height: 40),
        ),
        // Rows skeleton (5 rows)
        Expanded(
          child: ListView.separated(
            itemCount: 5,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, __) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildSkeletonBox(height: 50),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSkeletonCard() {
    return Container(
      width: 140,
      height: 70,
      decoration: BoxDecoration(
        color: AppColors.borderLight,
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  Widget _buildSkeletonBox({double? width, double? height = 20}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.borderLight,
        borderRadius: BorderRadius.circular(6),
      ),
    );
  }
}