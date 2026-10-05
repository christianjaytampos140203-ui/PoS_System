// lib/admin/users/widgets/table/users_pagination.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class UsersPagination extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final int pageSize;
  final int totalItems;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onPageSizeChanged;
  final bool isSmall;

  const UsersPagination({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.pageSize,
    required this.totalItems,
    required this.onPageChanged,
    required this.onPageSizeChanged,
    required this.isSmall,
  });

  @override
  Widget build(BuildContext context) {
    if (totalPages <= 1 && totalItems <= pageSize) {
      return const SizedBox.shrink();
    }

    final startItem = currentPage * pageSize + 1;
    final endItem = (startItem + pageSize - 1).clamp(0, totalItems);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppDimensions.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Page size selector
          Row(
            children: [
              Text(
                'Rows per page:',
                style: AppTypography.bodySmall,
              ),
              const SizedBox(width: AppDimensions.xs),
              DropdownButton<int>(
                value: pageSize,
                items: const [5, 10, 25, 50].map((size) {
                  return DropdownMenuItem(
                    value: size,
                    child: Text('$size'),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) onPageSizeChanged(value);
                },
                underline: const SizedBox.shrink(),
                icon: Icon(PhosphorIcons.caretDown, size: 14),
                style: AppTypography.bodySmall,
              ),
            ],
          ),
          // Info and navigation
          Row(
            children: [
              Text(
                '$startItem–$endItem of $totalItems',
                style: AppTypography.bodySmall,
              ),
              const SizedBox(width: AppDimensions.md),
              IconButton(
                icon: Icon(PhosphorIcons.caretLeft, size: isSmall ? 16 : 20),
                onPressed: currentPage > 0 ? () => onPageChanged(currentPage - 1) : null,
                tooltip: 'Previous page',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
              IconButton(
                icon: Icon(PhosphorIcons.caretRight, size: isSmall ? 16 : 20),
                onPressed: currentPage < totalPages - 1 ? () => onPageChanged(currentPage + 1) : null,
                tooltip: 'Next page',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            ],
          ),
        ],
      ),
    );
  }
}