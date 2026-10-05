// lib/widgets/global_search_bar.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../providers/search_provider.dart';
import '../models/search_result.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_typography.dart';

/// Clean, modern search bar with a native iOS/macOS look.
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
  late Animation<double> _scaleAnimation;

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
      duration: const Duration(milliseconds: 200),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    );
    _scaleAnimation = Tween<double>(begin: 0.97, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutCubic,
      ),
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
            child: ScaleTransition(
              scale: _scaleAnimation,
              alignment: Alignment.topCenter,
              child: Material(
                elevation: 0,
                color: Colors.transparent,
                child: _buildDropdownContent(),
              ),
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
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
            border: Border.all(
              color: AppColors.border.withValues(alpha: 0.5),
              width: 0.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 20,
                offset: const Offset(0, 8),
                spreadRadius: -4,
              ),
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header strip
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.md,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant.withValues(alpha: 0.5),
                    border: Border(
                      bottom: BorderSide(
                        color: AppColors.divider.withValues(alpha: 0.4),
                        width: 0.5,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        PhosphorIcons.magnifyingGlass,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        results.isEmpty
                            ? 'No matches'
                            : '${results.length} result${results.length == 1 ? '' : 's'}',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
                if (results.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.lg,
                      vertical: 32,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          PhosphorIcons.magnifyingGlassMinus,
                          size: 32,
                          color: AppColors.textMuted.withValues(alpha: 0.6),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No results found',
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Try a different term or filter',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 6,
                      ),
                      shrinkWrap: true,
                      itemCount: results.length,
                      separatorBuilder: (_, __) => Divider(
                        color: AppColors.divider.withValues(alpha: 0.3),
                        height: 1,
                        indent: 56,
                        endIndent: 12,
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
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hasFocus = _focusNode.hasFocus;
    final bool hasText = _controller.text.isNotEmpty;

    return CompositedTransformTarget(
      link: _layerLink,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
          border: Border.all(
            color: hasFocus
                ? AppColors.primary.withValues(alpha: 0.8)
                : AppColors.border.withValues(alpha: 0.5),
            width: hasFocus ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: hasFocus
                  ? AppColors.primary.withValues(alpha: 0.1)
                  : Colors.black.withValues(alpha: 0.04),
              blurRadius: hasFocus ? 12 : 8,
              offset: const Offset(0, 2),
              spreadRadius: hasFocus ? 0 : 0,
            ),
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.4),
              blurRadius: 4,
              spreadRadius: -1,
              offset: const Offset(0, -1),
            ),
          ],
        ),
        child: Row(
          children: [
            const SizedBox(width: 12),
            // Search icon (always full opacity)
            Icon(
              PhosphorIcons.magnifyingGlass,
              color: hasFocus ? AppColors.primary : AppColors.textSecondary,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.2,
                ),
                cursorColor: AppColors.primary,
                cursorWidth: 1.5,
                decoration: InputDecoration(
                  hintText: 'Search products, orders, cashiers…',
                  hintStyle: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textMuted.withValues(alpha: 0.85),
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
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
            // Clear button (animated)
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 160),
              transitionBuilder: (child, animation) {
                return ScaleTransition(
                  scale: animation,
                  child: FadeTransition(opacity: animation, child: child),
                );
              },
              child: hasText
                  ? IconButton(
                      key: const ValueKey('clear'),
                      icon: Icon(
                        PhosphorIcons.xCircle,
                        color: AppColors.textMuted,
                        size: 20,
                      ),
                      onPressed: () {
                        _controller.clear();
                        context.read<SearchProvider>().clear();
                        _removeOverlay();
                      },
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      tooltip: 'Clear',
                      splashRadius: 16,
                    )
                  : const SizedBox(width: 4, key: ValueKey('empty')),
            ),
            // Loading indicator
            Consumer<SearchProvider>(
              builder: (context, provider, _) {
                if (provider.isLoading) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary.withValues(alpha: 0.8),
                      ),
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
            // Filter button
            Consumer<SearchProvider>(
              builder: (context, provider, _) {
                final bool isFiltered = provider.filter != 'all';
                return PopupMenuButton<String>(
                  onSelected: (value) {
                    context.read<SearchProvider>().setFilter(value);
                  },
                  offset: const Offset(0, 44),
                  color: AppColors.surface,
                  elevation: 8,
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(AppDimensions.radiusMedium),
                    side: BorderSide(
                      color: AppColors.border.withValues(alpha: 0.5),
                      width: 0.5,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isFiltered
                            ? AppColors.primary.withValues(alpha: 0.1)
                            : Colors.transparent,
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusMedium),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.tune_rounded,
                            color: isFiltered
                                ? AppColors.primary
                                : AppColors.textSecondary,
                            size: 20,
                          ),
                          if (isFiltered) ...[
                            const SizedBox(width: 4),
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  itemBuilder: (context) {
                    final currentFilter = provider.filter;
                    return _filterOptions.map((option) {
                      final isSelected = currentFilter == option.value;
                      return PopupMenuItem<String>(
                        value: option.value,
                        height: 38,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 0,
                        ),
                        child: Row(
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isSelected
                                    ? AppColors.primary
                                    : Colors.transparent,
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.textMuted
                                          .withValues(alpha: 0.5),
                                  width: 1.5,
                                ),
                              ),
                              child: isSelected
                                  ? const Icon(
                                      Icons.check,
                                      size: 11,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              option.label,
                              style: AppTypography.bodyMedium.copyWith(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.textPrimary,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList();
                  },
                );
              },
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

// ─── Result Tile ──────────────────────────────────────────────────

class _ResultTile extends StatefulWidget {
  final SearchResult result;
  final bool isSelected;
  final VoidCallback onTap;

  const _ResultTile({
    required this.result,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_ResultTile> createState() => _ResultTileState();
}

class _ResultTileState extends State<_ResultTile> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final bool highlight = widget.isSelected || _isHovered;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            color: highlight
                ? AppColors.highlight.withValues(alpha: 0.9)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          ),
          child: Row(
            children: [
              // Icon container
              AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: widget.result.color.withValues(
                    alpha: highlight ? 0.18 : 0.1,
                  ),
                  borderRadius:
                      BorderRadius.circular(AppDimensions.radiusMedium),
                ),
                child: Icon(
                  widget.result.icon,
                  color: widget.result.color,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              // Text content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.result.title,
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        fontSize: 13.5,
                        letterSpacing: -0.15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (widget.result.subtitle.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          widget.result.subtitle,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
              ),
              // Subtle arrow
              AnimatedOpacity(
                duration: const Duration(milliseconds: 140),
                opacity: highlight ? 1.0 : 0.3,
                child: Icon(
                  PhosphorIcons.caretRight,
                  color: AppColors.textMuted,
                  size: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Helper ───────────────────────────────────────────────────────

class FilterOption {
  final String label;
  final String value;

  const FilterOption({required this.label, required this.value});
}