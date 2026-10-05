// Improved bento grid with proper row grouping
import 'package:flutter/material.dart';
import 'package:retail_pos/theme/app_dimensions.dart';

class DashboardGridItem {
  final int span;
  final Widget child;
  const DashboardGridItem({required this.span, required this.child});
}

class DashboardBentoGrid extends StatelessWidget {
  final List<DashboardGridItem> children;
  final bool isSmall;

  const DashboardBentoGrid({
    super.key,
    required this.children,
    required this.isSmall,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double spacing = AppDimensions.md;
        final double totalWidth = constraints.maxWidth;
        final int maxCols = isSmall ? 1 : 2;

        // Build rows by grouping items
        List<List<DashboardGridItem>> rows = [];
        List<DashboardGridItem> currentRow = [];
        int currentSpanSum = 0;

        for (var item in children) {
          if (isSmall) {
            // Single column: each item takes full width
            rows.add([item]);
          } else {
            if (currentSpanSum + item.span <= maxCols) {
              currentRow.add(item);
              currentSpanSum += item.span;
            } else {
              if (currentRow.isNotEmpty) {
                rows.add(currentRow);
              }
              currentRow = [item];
              currentSpanSum = item.span;
            }
          }
        }
        if (currentRow.isNotEmpty) {
          rows.add(currentRow);
        }

        // Build row widgets
        List<Widget> rowWidgets = [];
        for (var row in rows) {
          final rowChildren = <Widget>[];
          for (var item in row) {
            double itemWidth;
            if (isSmall) {
              itemWidth = totalWidth;
            } else {
              // Calculate width based on span ratio
              // For span=2 -> full width
              // For span=1 -> half minus spacing
              if (row.length == 1 && row.first.span == 2) {
                itemWidth = totalWidth;
              } else {
                // if there are two span=1 items, each takes half
                // if there is one span=1 item, it takes full? Actually if only one item in row, it should take full.
                if (row.length == 1) {
                  itemWidth = totalWidth;
                } else {
                  // multiple items: divide equally among spans
                  final totalSpan = row.fold(0, (sum, e) => sum + e.span);
                  itemWidth = (totalWidth - (row.length - 1) * spacing) * (item.span / totalSpan);
                }
              }
            }
            rowChildren.add(
              SizedBox(
                width: itemWidth,
                child: item.child,
              ),
            );
          }
          rowWidgets.add(
            Padding(
              padding: EdgeInsets.only(bottom: spacing),
              child: Row(
                children: rowChildren,
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: rowWidgets,
        );
      },
    );
  }
}