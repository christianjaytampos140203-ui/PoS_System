// lib/services/authorization_service.dart
import '../providers/auth_provider.dart';

/// Service for handling role-based authorization checks.
/// Provides convenient methods to check permissions for various actions.
class AuthorizationService {
  final AuthProvider authProvider;

  AuthorizationService(this.authProvider);

  // ─── Basic role checks ──────────────────────────────────────────

  bool get isAdmin => authProvider.user?.role == 'admin';
  bool get isCashier => authProvider.user?.role == 'cashier';
  bool get isAuthenticated => authProvider.isAuthenticated;

  bool hasRole(String role) => authProvider.user?.role == role;

  // ─── Page access ──────────────────────────────────────────────

  bool canAccessAdminPage() => isAdmin;
  bool canAccessCashierPage() => isCashier || isAdmin;

  // ─── User management ──────────────────────────────────────────

  bool canManageUsers() => isAdmin;
  bool canManageRoles() => isAdmin;

  // ─── Product management ──────────────────────────────────────

  bool canManageProducts() => isAdmin;
  bool canCreateProduct() => isAdmin;
  bool canEditProduct() => isAdmin;
  bool canDeleteProduct() => isAdmin;
  bool canArchiveProduct() => isAdmin;

  // ─── Category management ──────────────────────────────────────

  bool canManageCategories() => isAdmin;
  bool canCreateCategory() => isAdmin;
  bool canEditCategory() => isAdmin;
  bool canDeleteCategory() => isAdmin;
  bool canArchiveCategory() => isAdmin;

  // ─── Supplier management ──────────────────────────────────────

  bool canManageSuppliers() => isAdmin;
  bool canCreateSupplier() => isAdmin;
  bool canEditSupplier() => isAdmin;
  bool canDeleteSupplier() => isAdmin;
  bool canArchiveSupplier() => isAdmin;

  // ─── Inventory and stock ──────────────────────────────────────

  bool canAdjustStock() => isAdmin;
  bool canViewStockMovements() => isAdmin;
  bool canRestock() => isAdmin;

  // ─── Sales ────────────────────────────────────────────────────

  bool canCreateSales() => isCashier || isAdmin;
  bool canViewSales() => isCashier || isAdmin;
  bool canViewAllSales() => isAdmin; // cashiers can only see their own sales
  bool canRefundSales() => isAdmin;

  // ─── Reports ──────────────────────────────────────────────────

  bool canViewReports() => isAdmin;

  // ─── Settings ──────────────────────────────────────────────────

  bool canManageSettings() => isAdmin;

  // ─── Require methods (throw exceptions) ──────────────────────

  void requireAdmin() {
    if (!isAdmin) throw Exception('Admin access required');
  }

  void requireAuthenticated() {
    if (!isAuthenticated) throw Exception('Authentication required');
  }

  void requireRole(String role) {
    if (!hasRole(role)) throw Exception('Role "$role" required');
  }

  // ─── Utility ──────────────────────────────────────────────────

  /// Returns a list of roles the user has (currently only one).
  List<String> getUserRoles() {
    final role = authProvider.user?.role;
    return role != null ? [role] : [];
  }
}