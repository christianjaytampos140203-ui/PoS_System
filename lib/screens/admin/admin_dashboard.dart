import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notification_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../theme/app_dimensions.dart';
import 'tabs/overview_tab.dart';
import 'tabs/products_tab.dart';
import 'tabs/categories_tab.dart';
import 'tabs/supplier_tab.dart';
import 'tabs/stock_movement_tab.dart';
import 'tabs/sales_tab.dart';
import 'tabs/users_tab.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedIndex = 0;

  final List<Widget> _tabs = const [
    OverviewTab(),
    ProductsTab(),
    CategoriesTab(),
    SuppliersTab(),
    StockMovementsTab(),
    SalesTab(),
    UsersTab(),
  ];

  final List<Map<String, dynamic>> _navItems = [
    {
      'icon': PhosphorIcons.house,
      'selectedIcon': PhosphorIconsFill.house,
      'label': 'Overview',
      'index': 0,
    },
    {
      'icon': PhosphorIcons.package,
      'selectedIcon': PhosphorIconsFill.package,
      'label': 'Products',
      'index': 1,
    },
    {
      'icon': PhosphorIcons.folder,
      'selectedIcon': PhosphorIconsFill.folder,
      'label': 'Categories',
      'index': 2,
    },
    {
      'icon': PhosphorIcons.truck,
      'selectedIcon': PhosphorIconsFill.truck,
      'label': 'Suppliers',
      'index': 3,
    },
    {
      'icon': PhosphorIcons.clock,
      'selectedIcon': PhosphorIconsFill.clock,
      'label': 'Stock',
      'index': 4,
      'badgeKey': 'Stock',
    },
    {
      'icon': PhosphorIcons.receipt,
      'selectedIcon': PhosphorIconsFill.receipt,
      'label': 'Sales',
      'index': 5,
      'badgeKey': 'Sales',
    },
    {
      'icon': PhosphorIcons.users,
      'selectedIcon': PhosphorIconsFill.users,
      'label': 'Users',
      'index': 6,
    },
  ];

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final notificationProvider = Provider.of<NotificationProvider>(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 800;
    final isTablet = screenWidth >= 800 && screenWidth < 1200;
    final isDesktop = screenWidth >= 1200;

    double sidebarWidth = isDesktop ? 260 : (isTablet ? 240 : 220);

    // ─── Test: Manually increment Stock badge ──────────────────────
    void testIncrementStock() {
      notificationProvider.increment('Stock');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Stock badge incremented!')),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(isMobile ? 56 : AppDimensions.appBarHeight),
        child: _buildAppBar(isMobile, isTablet),
      ),
      body: Row(
        children: [
          if (!isMobile)
            _buildSidebar(
              authProvider,
              notificationProvider,
              sidebarWidth,
              isTablet,
            ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: Container(
                key: ValueKey(_selectedIndex),
                margin: EdgeInsets.all(isMobile ? AppDimensions.md : AppDimensions.lg),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(
                    isMobile ? AppDimensions.radiusMedium : AppDimensions.radiusLarge,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.cardShadow.withValues(alpha: 0.05),
                      blurRadius: 20,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                    isMobile ? AppDimensions.radiusMedium : AppDimensions.radiusLarge,
                  ),
                  child: _tabs[_selectedIndex],
                ),
              ),
            ),
          ),
        ],
      ),
      drawer: isMobile ? _buildMobileDrawer(authProvider, notificationProvider) : null,
      floatingActionButton: !isMobile
          ? FloatingActionButton.small(
              onPressed: testIncrementStock,
              tooltip: 'Test Stock Badge',
              backgroundColor: AppColors.primary,
              child: const Icon(PhosphorIcons.bell, color: Colors.white),
            )
          : null,
    );
  }

  PreferredSizeWidget _buildAppBar(bool isMobile, bool isTablet) {
    final titleFontSize = isMobile ? 16.0 : (isTablet ? 18.0 : 20.0);

    return AppBar(
      backgroundColor: AppColors.surface,
      elevation: 0,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppDimensions.sm),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary, AppColors.primaryLight],
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.storefront_rounded,
              color: Colors.white,
              size: isMobile ? AppDimensions.iconSmall : AppDimensions.iconMedium,
            ),
          ),
          const SizedBox(width: AppDimensions.sm),
          Text(
            isMobile ? 'Store POS' : 'Lasay Store Point of Sale',
            style: AppTypography.headingSmall.copyWith(fontSize: titleFontSize),
          ),
        ],
      ),
    );
  }

  // ─── Sidebar ──────────────────────────────────────────────────────────
  Widget _buildSidebar(
    AuthProvider authProvider,
    NotificationProvider notificationProvider,
    double width,
    bool isTablet,
  ) {
    final user = authProvider.user;
    final email = user?.email ?? 'admin@store.com';
    final displayName = user?.displayName ?? email.split('@').first;
    final avatarUrl = user?.avatarUrl;

    return Container(
      width: width,
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(2, 0),
          ),
        ],
        border: Border(
          right: BorderSide(color: AppColors.border.withValues(alpha: 0.3), width: 1),
        ),
      ),
      child: Column(
        children: [
          // ─── Profile Section ──────────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(
              vertical: AppDimensions.md,
              horizontal: AppDimensions.md,
            ),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.border.withValues(alpha: 0.3)),
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.borderLight,
                  backgroundImage: (avatarUrl != null && avatarUrl.isNotEmpty)
                      ? NetworkImage(avatarUrl)
                      : null,
                  child: (avatarUrl == null || avatarUrl.isEmpty)
                      ? Text(
                          displayName.isNotEmpty ? displayName[0].toUpperCase() : 'A',
                          style: AppTypography.headingMedium.copyWith(
                            color: AppColors.primary,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: AppDimensions.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        style: AppTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        email,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 4),

          // ─── Navigation Items ──────────────────────────────────────────
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              itemCount: _navItems.length,
              itemBuilder: (context, index) {
                final item = _navItems[index];
                final isSelected = _selectedIndex == item['index'];
                final badgeKey = item['badgeKey'] as String?;
                final badgeCount = badgeKey != null
                    ? notificationProvider.getBadge(badgeKey)
                    : 0;
                return _buildNavItem(
                  icon: isSelected ? item['selectedIcon'] : item['icon'],
                  label: item['label'],
                  isSelected: isSelected,
                  badgeCount: badgeCount,
                  onTap: () {
                    if (badgeKey != null && badgeCount > 0) {
                      notificationProvider.reset(badgeKey);
                    }
                    setState(() {
                      _selectedIndex = item['index'];
                    });
                  },
                );
              },
            ),
          ),

          // ─── Logout Button ─────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: ListTile(
              leading: Icon(
                PhosphorIcons.signOut,
                color: AppColors.error,
                size: 20,
              ),
              title: Text(
                'Logout',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.error,
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                ),
              ),
              onTap: () => authProvider.logout(),
              dense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.md,
                vertical: 2,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              ),
              tileColor: Colors.transparent,
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
        ],
      ),
    );
  }

  // ─── Nav Item with enhanced animated badge ─────────────────────────
  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    int badgeCount = 0,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 1),
      child: Stack(
        children: [
          if (isSelected)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(
                width: 3,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: const BorderRadius.horizontal(
                    right: Radius.circular(4),
                  ),
                ),
              ),
            ),
          ListTile(
            leading: Icon(
              icon,
              color: isSelected ? AppColors.primary : AppColors.textSecondary,
              size: 20,
            ),
            title: Text(
              label,
              style: AppTypography.bodyMedium.copyWith(
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
            trailing: badgeCount > 0
                ? AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.error.withValues(alpha: 0.4),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      badgeCount > 99 ? '99+' : '$badgeCount',
                      style: AppTypography.labelSmall.copyWith(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                : null,
            onTap: onTap,
            dense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.md,
              vertical: 2,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
            ),
            tileColor: isSelected
                ? AppColors.primary.withValues(alpha: 0.08)
                : Colors.transparent,
            selectedTileColor: Colors.transparent,
            selected: isSelected,
          ),
        ],
      ),
    );
  }

  // ─── Mobile Drawer ──────────────────────────────────────────────────
  Widget _buildMobileDrawer(
    AuthProvider authProvider,
    NotificationProvider notificationProvider,
  ) {
    final user = authProvider.user;
    final email = user?.email ?? 'admin@store.com';
    final displayName = user?.displayName ?? email.split('@').first;
    final avatarUrl = user?.avatarUrl;

    return Drawer(
      child: Container(
        color: AppColors.surface,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryLight],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    backgroundImage: (avatarUrl != null && avatarUrl.isNotEmpty)
                        ? NetworkImage(avatarUrl)
                        : null,
                    child: (avatarUrl == null || avatarUrl.isEmpty)
                        ? Text(
                            displayName.isNotEmpty ? displayName[0].toUpperCase() : 'A',
                            style: AppTypography.headingMedium.copyWith(
                              color: AppColors.primary,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  Text(
                    displayName,
                    style: AppTypography.headingMedium.copyWith(
                      color: Colors.white,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    email,
                    style: AppTypography.bodyMedium.copyWith(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            ..._navItems.map((item) {
              final isSelected = _selectedIndex == item['index'];
              final badgeKey = item['badgeKey'] as String?;
              final badgeCount = badgeKey != null
                  ? notificationProvider.getBadge(badgeKey)
                  : 0;
              return ListTile(
                leading: Icon(
                  isSelected ? item['selectedIcon'] : item['icon'],
                  color: isSelected ? AppColors.primary : AppColors.textSecondary,
                  size: 22,
                ),
                title: Text(
                  item['label'],
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected ? AppColors.primary : AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
                trailing: badgeCount > 0
                    ? Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.error.withValues(alpha: 0.4),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          badgeCount > 99 ? '99+' : '$badgeCount',
                          style: AppTypography.labelSmall.copyWith(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      )
                    : null,
                selected: isSelected,
                selectedTileColor: const Color(0xFFE8EDF3),
                onTap: () {
                  if (badgeKey != null && badgeCount > 0) {
                    notificationProvider.reset(badgeKey);
                  }
                  setState(() {
                    _selectedIndex = item['index'];
                  });
                  Navigator.pop(context);
                },
              );
            }),
            const Divider(),
            ListTile(
              leading: Icon(
                PhosphorIcons.signOut,
                color: AppColors.error,
                size: 22,
              ),
              title: Text(
                'Logout',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.error,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                authProvider.logout();
              },
            ),
            const SizedBox(height: AppDimensions.md),
          ],
        ),
      ),
    );
  }
}