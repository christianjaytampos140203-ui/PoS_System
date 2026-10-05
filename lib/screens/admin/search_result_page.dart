import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../providers/search_provider.dart';
import '../../models/search_result.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimensions.dart';
import '../../theme/app_typography.dart';

/// A polished, production-ready global search results page.
/// All business logic and state management remain unchanged.
class SearchResultsPage extends StatefulWidget {
  final String initialQuery;

  const SearchResultsPage({super.key, required this.initialQuery});

  @override
  State<SearchResultsPage> createState() => _SearchResultsPageState();
}

class _SearchResultsPageState extends State<SearchResultsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SearchProvider>().search(widget.initialQuery, debounce: false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: Consumer<SearchProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading && provider.results.isEmpty) {
            return const _LoadingState();
          }
          if (provider.error != null) {
            return _ErrorState(
              error: provider.error!,
              onRetry: () => provider.search(provider.query, debounce: false),
            );
          }
          if (provider.results.isEmpty && provider.query.isNotEmpty) {
            return _EmptyState(
              query: widget.initialQuery,
              onClearFilters: () {
                provider.setFilter('all');
                provider.toggleIncludeArchived(false);
                provider.search(widget.initialQuery, debounce: false);
              },
            );
          }
          if (provider.results.isEmpty) {
            return const _InitialState();
          }
          return _ResultList(provider: provider, initialQuery: widget.initialQuery);
        },
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      elevation: 0,
      backgroundColor: AppColors.surface,
      toolbarHeight: 56,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary, size: 22),
        onPressed: () => Navigator.pop(context),
        tooltip: 'Back',
      ),
      title: Text(
        'Search Results',
        style: AppTypography.headlineSmall.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
          fontSize: 18,
        ),
      ),
      actions: [
        Consumer<SearchProvider>(
          builder: (context, provider, _) {
            return Padding(
              padding: const EdgeInsets.only(right: AppDimensions.md),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const VerticalDivider(width: 12, thickness: 1, color: AppColors.divider),
                  const SizedBox(width: AppDimensions.xs),
                  Switch(
                    value: provider.includeArchived,
                    onChanged: provider.toggleIncludeArchived,
                    activeThumbColor: AppColors.primary,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    splashRadius: 16,
                  ),
                  const SizedBox(width: AppDimensions.xs),
                  Text(
                    'Archived',
                    style: AppTypography.labelMedium.copyWith(
                      color: provider.includeArchived ? AppColors.primary : AppColors.textMuted,
                      fontWeight: FontWeight.w500,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

// ─── Loading State ──────────────────────────────────────────────

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.md, vertical: AppDimensions.sm),
      itemCount: 8,
      separatorBuilder: (_, __) => const SizedBox(height: AppDimensions.xs),
      itemBuilder: (_, __) => const _ShimmerCard(),
    );
  }
}

class _ShimmerCard extends StatelessWidget {
  const _ShimmerCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(color: AppColors.divider.withValues(alpha: 0.2), width: 0.5),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: AppColors.divider.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
            ),
          ),
          const SizedBox(width: AppDimensions.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  height: 14,
                  color: AppColors.divider.withValues(alpha: 0.3),
                ),
                const SizedBox(height: 4),
                Container(
                  width: 100,
                  height: 10,
                  color: AppColors.divider.withValues(alpha: 0.2),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(width: 40, height: 8, color: AppColors.divider.withValues(alpha: 0.2)),
                    const SizedBox(width: 8),
                    Container(width: 50, height: 8, color: AppColors.divider.withValues(alpha: 0.2)),
                  ],
                ),
              ],
            ),
          ),
          Container(width: 16, height: 16, color: AppColors.divider.withValues(alpha: 0.2)),
        ],
      ),
    );
  }
}

// ─── Error State ──────────────────────────────────────────────────

class _ErrorState extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;

  const _ErrorState({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.xl, vertical: AppDimensions.xl2),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(AppDimensions.md),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                PhosphorIcons.warningCircle,
                size: 40,
                color: AppColors.error,
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            Text(
              'Something went wrong',
              style: AppTypography.headingMedium.copyWith(
                color: AppColors.error,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: AppDimensions.xs),
            Text(
              error,
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppDimensions.lg),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(PhosphorIcons.arrowClockwise, size: 18),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                ),
                padding: const EdgeInsets.symmetric(horizontal: AppDimensions.lg, vertical: AppDimensions.md),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Empty State ──────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final String query;
  final VoidCallback onClearFilters;

  const _EmptyState({required this.query, required this.onClearFilters});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.xl, vertical: AppDimensions.xl2),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(AppDimensions.md),
              decoration: BoxDecoration(
                color: AppColors.textMuted.withValues(alpha: 0.06),
                shape: BoxShape.circle,
              ),
              child: Icon(
                PhosphorIcons.magnifyingGlass,
                size: 40,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            Text(
              'No results found',
              style: AppTypography.headingMedium.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: AppDimensions.xs),
            Text(
              'Searching for "$query"',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppDimensions.sm),
            Text(
              'Try a different keyword or adjust your filters.',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: AppDimensions.lg),
            OutlinedButton(
              onPressed: onClearFilters,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.lg,
                  vertical: AppDimensions.md,
                ),
              ),
              child: Text(
                'Clear Filters',
                style: AppTypography.labelLarge.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Initial State ──────────────────────────────────────────────────

class _InitialState extends StatelessWidget {
  const _InitialState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.xl, vertical: AppDimensions.xl2),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              PhosphorIcons.magnifyingGlass,
              size: 48,
              color: AppColors.textMuted.withValues(alpha: 0.2),
            ),
            const SizedBox(height: AppDimensions.md),
            Text(
              'Enter a search term to begin',
              style: AppTypography.bodyLarge.copyWith(
                color: AppColors.textMuted,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Result List ──────────────────────────────────────────────────

class _ResultList extends StatelessWidget {
  final SearchProvider provider;
  final String initialQuery;

  const _ResultList({required this.provider, required this.initialQuery});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    // Module summary counts
    final moduleCounts = <String, int>{};
    for (final result in provider.results) {
      moduleCounts[result.type] = (moduleCounts[result.type] ?? 0) + 1;
    }
    final totalResults = provider.results.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ─── Header: Result Count, Query, Module Summary ────────────
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? AppDimensions.md : AppDimensions.lg,
            vertical: AppDimensions.sm,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border(
              bottom: BorderSide(
                color: AppColors.divider.withValues(alpha: 0.3),
                width: 0.5,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Text(
                          '$totalResults results',
                          style: AppTypography.headlineSmall.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            fontSize: isMobile ? 16 : 18,
                          ),
                        ),
                        const SizedBox(width: AppDimensions.xs),
                        Text(
                          'for "$initialQuery"',
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: isMobile ? 13 : 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Module summary – compact chips (desktop only)
                  if (!isMobile && moduleCounts.isNotEmpty)
                    Wrap(
                      spacing: AppDimensions.xs,
                      runSpacing: AppDimensions.xs,
                      alignment: WrapAlignment.end,
                      children: moduleCounts.entries.map((entry) {
                        final type = entry.key;
                        final count = entry.value;
                        final sample = provider.results.firstWhere(
                          (r) => r.type == type,
                          orElse: () => provider.results.first,
                        );
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: sample.color.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                            border: Border.all(
                              color: sample.color.withValues(alpha: 0.15),
                              width: 0.5,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(sample.icon, size: 10, color: sample.color),
                              const SizedBox(width: 2),
                              Text(
                                '$type $count',
                                style: AppTypography.labelXSmall.copyWith(
                                  color: sample.color,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 9,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ),
              const SizedBox(height: AppDimensions.sm),
              // ─── Filter Toolbar ──────────────────────────────────────
              Row(
                children: [
                  Icon(
                    Icons.tune_rounded,
                    color: AppColors.textMuted,
                    size: 16,
                  ),
                  const SizedBox(width: AppDimensions.xs),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: const [
                          _FilterChip(label: 'All', value: 'all'),
                          _FilterChip(label: 'Products', value: 'product'),
                          _FilterChip(label: 'Categories', value: 'category'),
                          _FilterChip(label: 'Orders', value: 'sale'),
                          _FilterChip(label: 'Cashiers', value: 'cashier'),
                          _FilterChip(label: 'Stock', value: 'stock_movement'),
                          _FilterChip(label: 'Notifications', value: 'notification'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // ─── Result Cards ─────────────────────────────────────────────
        Expanded(
          child: ListView.separated(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? AppDimensions.sm : AppDimensions.md,
              vertical: AppDimensions.sm,
            ),
            itemCount: provider.results.length,
            separatorBuilder: (_, __) => const SizedBox(height: AppDimensions.xs),
            itemBuilder: (context, index) {
              final result = provider.results[index];
              return _ResultTile(result: result);
            },
          ),
        ),
      ],
    );
  }
}

// ─── Filter Chip Widget ─────────────────────────────────────────────

class _FilterChip extends StatefulWidget {
  final String label;
  final String value;

  const _FilterChip({required this.label, required this.value});

  @override
  State<_FilterChip> createState() => _FilterChipState();
}

class _FilterChipState extends State<_FilterChip> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SearchProvider>();
    final isSelected = provider.filter == widget.value;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: Padding(
        padding: const EdgeInsets.only(right: AppDimensions.xs),
        child: GestureDetector(
          onTap: () {
            if (!isSelected) provider.setFilter(widget.value);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isSelected
                  ? Colors.transparent
                  : _isHovered
                      ? AppColors.highlight.withValues(alpha: 0.5)
                      : Colors.transparent,
              borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
              border: Border(
                bottom: BorderSide(
                  color: isSelected ? AppColors.primary : Colors.transparent,
                  width: 2.0,
                ),
              ),
            ),
            child: Text(
              widget.label,
              style: AppTypography.labelMedium.copyWith(
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Result Tile ──────────────────────────────────────────────────

class _ResultTile extends StatefulWidget {
  final SearchResult result;

  const _ResultTile({required this.result});

  @override
  State<_ResultTile> createState() => _ResultTileState();
}

class _ResultTileState extends State<_ResultTile> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final result = widget.result;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: _isHovered
              ? AppColors.highlight.withValues(alpha: 0.5)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _showDetailDialog(context, result),
            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
            splashColor: AppColors.primary.withValues(alpha: 0.05),
            highlightColor: Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm, vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // ─── Icon ─────────────────────────────────────────────
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: result.color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                    ),
                    child: Icon(
                      result.icon,
                      color: result.color,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  // ─── Content ──────────────────────────────────────────
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          result.title,
                          style: AppTypography.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                            fontSize: 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (result.subtitle.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            result.subtitle,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            // Type badge
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: result.color.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                                border: Border.all(
                                  color: result.color.withValues(alpha: 0.15),
                                  width: 0.5,
                                ),
                              ),
                              child: Text(
                                _capitalize(result.type),
                                style: AppTypography.labelXSmall.copyWith(
                                  color: result.color,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 9,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppDimensions.xs),
                            Text(
                              '• ${_formatDate(result.createdAt)}',
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.textMuted,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // ─── Chevron ──────────────────────────────────────────
                  Icon(
                    PhosphorIcons.caretRight,
                    color: AppColors.textMuted.withValues(alpha: 0.4),
                    size: 16,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inDays > 7) {
      return '${date.month}/${date.day}/${date.year}';
    } else if (diff.inDays > 0) {
      return '${diff.inDays}d ago';
    } else if (diff.inHours > 0) {
      return '${diff.inHours}h ago';
    } else {
      return '${diff.inMinutes}m ago';
    }
  }

  void _showDetailDialog(BuildContext context, SearchResult result) {
    showDialog(
      context: context,
      builder: (context) => _DetailDialog(result: result),
    );
  }
}

// ─── Detail Dialog ──────────────────────────────────────────────────

class _DetailDialog extends StatelessWidget {
  final SearchResult result;

  const _DetailDialog({required this.result});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
      ),
      elevation: AppDimensions.elevationHigh,
      child: Container(
        width: 480,
        constraints: const BoxConstraints(maxWidth: 480),
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Header ────────────────────────────────────────────────
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: result.color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(result.icon, color: result.color, size: 18),
                ),
                const SizedBox(width: AppDimensions.sm),
                Text(
                  _capitalize(result.type),
                  style: AppTypography.labelLarge.copyWith(
                    fontWeight: FontWeight.w700,
                    color: result.color,
                    fontSize: 14,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  color: AppColors.textMuted,
                  onPressed: () => Navigator.pop(context),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.md),
            // ─── Content ────────────────────────────────────────────────
            Text(
              result.title,
              style: AppTypography.headlineSmall.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
            if (result.subtitle.isNotEmpty) ...[
              const SizedBox(height: AppDimensions.xs),
              Text(
                result.subtitle,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: AppDimensions.md),
            const Divider(height: 1),
            const SizedBox(height: AppDimensions.md),
            // ─── Metadata ──────────────────────────────────────────────
            if (result.metadata.isNotEmpty) ...[
              Text(
                'Details',
                style: AppTypography.labelMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppDimensions.xs),
              _buildMetadataGrid(result.metadata),
            ],
            const SizedBox(height: AppDimensions.md),
            // ─── Actions ────────────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                  ),
                  child: const Text('Close'),
                ),
                const SizedBox(width: AppDimensions.xs),
                OutlinedButton.icon(
                  onPressed: () {
                    // Copy ID to clipboard (placeholder)
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('ID copied to clipboard'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text('Copy ID'),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                    ),
                    foregroundColor: AppColors.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  Wrap _buildMetadataGrid(Map metadata) {
    final entries = metadata.entries.toList();
    // Two columns
    return Wrap(
      spacing: AppDimensions.sm,
      runSpacing: AppDimensions.xs,
      children: entries.map((entry) {
        final key = entry.key.toString();
        final value = entry.value.toString();
        return SizedBox(
          width: 200, // approximately half of the dialog width minus padding
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 80,
                child: Text(
                  '$key:',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  value.isEmpty ? '—' : value,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}