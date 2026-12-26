import '../../domain/entities/enums.dart';

class RoleAccess {
  const RoleAccess._();

  static bool canOpen(StaffRole role, String location) {
    if (location.startsWith('/billing') ||
        location.startsWith('/cash') ||
        location.startsWith('/reports') ||
        location.startsWith('/offers') ||
        location.startsWith('/purchasing') ||
        location.startsWith('/marketing')) {
      return role.canSeeFinance;
    }
    if (location.startsWith('/settings')) {
      return role.canSeeFinance;
    }
    if (location.startsWith('/pos') || location.startsWith('/collections')) {
      return role.canDispense;
    }
    if (location.startsWith('/face-size')) {
      return role.canDispense || role.canExamine;
    }
    if (location.startsWith('/lab')) {
      return role.canWorkshop || role.canExamine;
    }
    if (location.startsWith('/repairs')) {
      return role.canWorkshop || role.canDispense;
    }
    if (location.startsWith('/inventory') ||
        location.startsWith('/labels') ||
        location.startsWith('/lens-grid')) {
      return role.canSeeStock;
    }
    return true;
  }
}

extension StaffStockAccess on StaffRole {
  bool get canSeeStock =>
      this == StaffRole.owner ||
      this == StaffRole.manager ||
      this == StaffRole.dispenser ||
      this == StaffRole.technician;
}
