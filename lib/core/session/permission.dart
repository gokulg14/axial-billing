import 'role.dart';

/// Granular application permissions checked by services and route guards.
enum Permission {
  viewDashboardProfit,
  createSale,
  editCancelSale,
  createPurchase,
  editCancelPurchase,
  editItems,
  viewItems,
  editParties,
  addParty,
  viewSalesRegister,
  viewPurchaseRegister,
  viewGstReports,
  editSettings,
  manageUsers,
  backupRestore,
  viewAuditLog,
  ownerTools,
}

/// Role-based permission matrix from M2.
extension RolePermissions on Role {
  /// Returns whether this role may perform [p].
  bool can(Permission p, {bool purchaseByUser = false}) {
    switch (this) {
      case Role.owner:
        return true;
      case Role.admin:
        return p != Permission.ownerTools;
      case Role.user:
        switch (p) {
          case Permission.createSale:
          case Permission.viewItems:
          case Permission.addParty:
          case Permission.viewSalesRegister:
            return true;
          case Permission.createPurchase:
            return purchaseByUser;
          case Permission.viewDashboardProfit:
          case Permission.editCancelSale:
          case Permission.editCancelPurchase:
          case Permission.editItems:
          case Permission.editParties:
          case Permission.viewPurchaseRegister:
          case Permission.viewGstReports:
          case Permission.editSettings:
          case Permission.manageUsers:
          case Permission.backupRestore:
          case Permission.viewAuditLog:
          case Permission.ownerTools:
            return false;
        }
    }
  }
}
