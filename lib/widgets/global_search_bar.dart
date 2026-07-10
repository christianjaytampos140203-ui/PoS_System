// lib/widgets/global_search_bar.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../providers/search_provider.dart';
import '../models/search_result.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_typography.dart';

/// A clean, modern search bar with real‑time suggestions.
/// All business logic (search, overlay, navigation) remains unchanged.
class GlobalSearchBar extends StatefulWidget {
  final VoidCallback? onNavigateToResults;

  const GlobalSearchBar({super.key, this.onNavigateToResults});

  @override
  State<GlobalSearchBar> createState() => _GlobalSearchBarState();
}

class _GlobalSearchBarState extends State<GlobalSearchBar>
    with SingleTickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  // Filter options for popup menu
  final List<FilterOption> _filterOptions = const [
    FilterOption(label: 'All', value: 'all'),
    FilterOption(label: 'Products', value: 'product'),
    FilterOption(label: 'Categories', value: 'category'),
    FilterOption(label: 'Orders', value: 'sale'),
    FilterOption(label: 'Cashiers', value: 'cashier'),
    FilterOption(label: 'Stock', value: 'stock_movement'),
    FilterOption(label: 'Notifications', value: 'notification'),
  ];

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _focusNode.removeListener(_onFocusChanged);
    _controller.dispose();
    _focusNode.dispose();
    _removeOverlay();
    _animationController.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    context.read<SearchProvider>().search(_controller.text);
    _updateOverlay();
  }

  void _onFocusChanged() {
    if (_focusNode.hasFocus && _controller.text.isNotEmpty) {
      _showOverlay();
    } else {
      _removeOverlay();
    }
  }

  // ─── FIX: Always show overlay when focused and text is non‑empty ──
  void _updateOverlay() {
    if (_focusNode.hasFocus && _controller.text.isNotEmpty) {
      _showOverlay();
    } else {
      _removeOverlay();
    }
  }

  void _showOverlay() {
    if (_overlayEntry != null) return;
    final overlay = Overlay.of(context);
    final renderBox = context.findRenderObject() as RenderBox;
    final size = renderBox.size;

    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        width: size.width,
        child: CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: Offset(0, size.height + 8),
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Material(
              elevation: AppDimensions.elevationHigh,
              borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
              color: AppColors.surface,
              child: _buildDropdownContent(),
            ),
          ),
        ),
      ),
    );
    overlay.insert(_overlayEntry!);
    _animationController.forward(from: 0);
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    _animationController.reset();
  }

  Widget _buildDropdownContent() {
    return Consumer<SearchProvider>(
      builder: (context, provider, _) {
        final results = provider.results;
        return Container(
          constraints: const BoxConstraints(maxHeight: 420),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
            border: Border.all(
              color: AppColors.border,
              width: 0.5,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (results.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppDimensions.lg),
                  child: Text(
                    'No results found',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.xs,
                      vertical: AppDimensions.xs,
                    ),
                    shrinkWrap: true,
                    itemCount: results.length,
                    separatorBuilder: (_, __) => Divider(
                      color: AppColors.divider.withValues(alpha: 0.4),
                      height: 1,
                      indent: AppDimensions.md,
                      endIndent: AppDimensions.md,
                    ),
                    itemBuilder: (context, index) {
                      final result = results[index];
                      final isSelected = index == provider.selectedIndex;
                      return _ResultTile(
                        result: result,
                        isSelected: isSelected,
                        onTap: () {
                          _controller.text = result.title;
                          _removeOverlay();
                          _focusNode.unfocus();
                          context
                              .read<SearchProvider>()
                              .search(_controller.text, debounce: false);
                          widget.onNavigateToResults?.call();
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hasFocus = _focusNode.hasFocus;

    return CompositedTransformTarget(
      link: _layerLink,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
          border: Border.all(
            color: hasFocus ? AppColors.primary : AppColors.border,
            width: hasFocus ? 1.5 : 0.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.cardShadow.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            const SizedBox(width: AppDimensions.sm),
            Padding(
              padding: const EdgeInsets.only(left: AppDimensions.sm),
              child: Icon(
                PhosphorIcons.magnifyingGlass,
                color: AppColors.textMuted,
                size: AppDimensions.iconMedium,
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  hintText: 'Search products, orders, cashiers…',
                  hintStyle: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 6,
                  ),
                ),
                onSubmitted: (_) {
                  if (_controller.text.isNotEmpty) {
                    _removeOverlay();
                    _focusNode.unfocus();
                    context
                        .read<SearchProvider>()
                        .search(_controller.text, debounce: false);
                    widget.onNavigateToResults?.call();
                  }
                },
                onChanged: (_) => _updateOverlay(),
              ),
            ),
            if (_controller.text.isNotEmpty)
              IconButton(
                icon: Icon(
                  PhosphorIcons.x,
                  color: AppColors.textMuted,
                  size: AppDimensions.iconMedium,
                ),
                onPressed: () {
                  _controller.clear();
                  context.read<SearchProvider>().clear();
                  _removeOverlay();
                },
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                tooltip: 'Clear search',
              ),
            Consumer<SearchProvider>(
              builder: (context, provider, _) {
                if (provider.isLoading) {
                  return const SizedBox(
                    width: AppDimensions.md,
                    height: AppDimensions.md,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
            // Filter button (popup menu)
            PopupMenuButton<String>(
              onSelected: (value) {
                context.read<SearchProvider>().setFilter(value);
              },
              icon: Icon(
                Icons.tune,
                color: AppColors.textMuted,
                size: AppDimensions.iconMedium,
              ),
              tooltip: 'Filter search results',
              color: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                side: BorderSide(color: AppColors.border, width: 0.5),
              ),
              elevation: AppDimensions.elevationHigh,
              offset: const Offset(0, 40),
              itemBuilder: (context) {
                final currentFilter = context.read<SearchProvider>().filter;
                return _filterOptions.map((option) {
                  final isSelected = currentFilter == option.value;
                  return PopupMenuItem<String>(
                    value: option.value,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.md,
                      vertical: AppDimensions.sm,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isSelected
                              ? Icons.check_circle
                              : Icons.circle_outlined,
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.textMuted,
                          size: AppDimensions.iconSmall,
                        ),
                        const SizedBox(width: AppDimensions.sm),
                        Text(
                          option.label,
                          style: AppTypography.bodyMedium.copyWith(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.textPrimary,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList();
              },
            ),
            const SizedBox(width: AppDimensions.sm),
          ],
        ),
      ),
    );
  }
}

// ─── Result Tile ──────────────────────────────────────────────────

class _ResultTile extends StatelessWidget {
  final SearchResult result;
  final bool isSelected;
  final VoidCallback onTap;

  const _ResultTile({
    required this.result,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.sm,
          vertical: AppDimensions.sm,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.highlight : Colors.transparent,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        ),
        child: Row(
          children: [
            // Icon with colored background
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: result.color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              ),
              child: Icon(
                result.icon,
                color: result.color,
                size: AppDimensions.iconMedium,
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    result.title,
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (result.subtitle.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        result.subtitle,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
            // Arrow indicator
            Icon(
              PhosphorIcons.caretRight,
              color: AppColors.textMuted,
              size: AppDimensions.iconSmall,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Helper class for filter options ─────────────────────────────

class FilterOption {
  final String label;
  final String value;

  const FilterOption({required this.label, required this.value});
}