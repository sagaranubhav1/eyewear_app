enum StaffRole { owner, manager, optometrist, dispenser, technician }

enum ProductCategory { frame, sunglasses, lens, contactLens, accessory, coating, service }

enum LensDesign { singleVision, bifocal, progressive, occupational, plano }

enum PrescriptionType { spectacle, contactLens }

enum SaleType { overTheCounter, prescriptionOrder }

enum SaleStatus { completed, partial, unpaid, refunded, cancelled }

enum PaymentMethod { cash, card, upi, bankTransfer, wallet, insurance }

enum LabStatus { draft, sent, inLab, qualityCheck, ready, collected, remake }

enum RepairStatus {
  received,
  diagnosing,
  awaitingParts,
  inRepair,
  ready,
  collected,
  cancelled,
}

enum AppointmentType {
  eyeExam,
  contactFit,
  collection,
  adjustment,
  repairPickup,
  walkIn,
}

enum AppointmentStatus {
  scheduled,
  confirmed,
  checkedIn,
  inProgress,
  completed,
  noShow,
  cancelled,
}

enum PurchaseStatus { draft, ordered, partial, received, cancelled }

enum StockReason { sale, purchase, adjustment, returnIn, transfer, stocktake, lab }

enum WarrantyStatus { pending, approved, rejected }

enum CashSessionStatus { open, closed }

extension StaffRoleX on StaffRole {
  String get label => switch (this) {
        StaffRole.owner => 'Owner',
        StaffRole.manager => 'Manager',
        StaffRole.optometrist => 'Optometrist',
        StaffRole.dispenser => 'Dispenser',
        StaffRole.technician => 'Technician',
      };

  bool get canSeeFinance =>
      this == StaffRole.owner || this == StaffRole.manager;

  bool get canManageStaff => this == StaffRole.owner;

  bool get canDispense =>
      this == StaffRole.owner ||
      this == StaffRole.manager ||
      this == StaffRole.dispenser;

  bool get canExamine =>
      this == StaffRole.owner ||
      this == StaffRole.manager ||
      this == StaffRole.optometrist;

  bool get canWorkshop =>
      this == StaffRole.owner ||
      this == StaffRole.manager ||
      this == StaffRole.technician;
}

extension ProductCategoryX on ProductCategory {
  String get label => switch (this) {
        ProductCategory.frame => 'Frames',
        ProductCategory.sunglasses => 'Sunglasses',
        ProductCategory.lens => 'Lenses',
        ProductCategory.contactLens => 'Contact lenses',
        ProductCategory.accessory => 'Accessories',
        ProductCategory.coating => 'Coatings',
        ProductCategory.service => 'Services',
      };
}

extension LabStatusX on LabStatus {
  String get label => switch (this) {
        LabStatus.draft => 'Draft',
        LabStatus.sent => 'Sent to lab',
        LabStatus.inLab => 'In lab',
        LabStatus.qualityCheck => 'Quality check',
        LabStatus.ready => 'Ready',
        LabStatus.collected => 'Collected',
        LabStatus.remake => 'Remake',
      };

  LabStatus? get next => switch (this) {
        LabStatus.draft => LabStatus.sent,
        LabStatus.sent => LabStatus.inLab,
        LabStatus.inLab => LabStatus.qualityCheck,
        LabStatus.qualityCheck => LabStatus.ready,
        LabStatus.ready => LabStatus.collected,
        LabStatus.remake => LabStatus.sent,
        LabStatus.collected => null,
      };
}

extension RepairStatusX on RepairStatus {
  String get label => switch (this) {
        RepairStatus.received => 'Received',
        RepairStatus.diagnosing => 'Diagnosing',
        RepairStatus.awaitingParts => 'Awaiting parts',
        RepairStatus.inRepair => 'In repair',
        RepairStatus.ready => 'Ready',
        RepairStatus.collected => 'Collected',
        RepairStatus.cancelled => 'Cancelled',
      };
}

extension AppointmentTypeX on AppointmentType {
  String get label => switch (this) {
        AppointmentType.eyeExam => 'Eye exam',
        AppointmentType.contactFit => 'Contact lens fit',
        AppointmentType.collection => 'Collection',
        AppointmentType.adjustment => 'Adjustment',
        AppointmentType.repairPickup => 'Repair pickup',
        AppointmentType.walkIn => 'Walk-in',
      };
}

extension SaleTypeX on SaleType {
  String get label => switch (this) {
        SaleType.overTheCounter => 'Counter sale',
        SaleType.prescriptionOrder => 'Rx order',
      };
}

extension SaleStatusX on SaleStatus {
  String get label => switch (this) {
        SaleStatus.completed => 'Paid',
        SaleStatus.partial => 'Part paid',
        SaleStatus.unpaid => 'Unpaid',
        SaleStatus.refunded => 'Refunded',
        SaleStatus.cancelled => 'Cancelled',
      };
}

extension PaymentMethodX on PaymentMethod {
  String get label => switch (this) {
        PaymentMethod.cash => 'Cash',
        PaymentMethod.card => 'Card',
        PaymentMethod.upi => 'UPI',
        PaymentMethod.bankTransfer => 'Bank transfer',
        PaymentMethod.wallet => 'Wallet',
        PaymentMethod.insurance => 'Insurance',
      };
}
