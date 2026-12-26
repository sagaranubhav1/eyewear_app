import '../../core/utils/json_converters.dart';
import 'enums.dart';

class RepairTicket {
  const RepairTicket({
    required this.id,
    required this.number,
    required this.customerId,
    required this.itemDescription,
    required this.issue,
    required this.status,
    required this.receivedAt,
    this.assignedStaffId,
    this.quote = 0,
    this.promisedAt,
    this.notes = '',
    this.underWarranty = false,
    this.collectedAt,
  });

  final String id;
  final String number;
  final String customerId;
  final String itemDescription;
  final String issue;
  final RepairStatus status;
  final DateTime receivedAt;
  final String? assignedStaffId;
  final double quote;
  final DateTime? promisedAt;
  final String notes;
  final bool underWarranty;
  final DateTime? collectedAt;

  RepairTicket copyWith({
    RepairStatus? status,
    String? assignedStaffId,
    double? quote,
    String? notes,
    DateTime? collectedAt,
  }) {
    return RepairTicket(
      id: id,
      number: number,
      customerId: customerId,
      itemDescription: itemDescription,
      issue: issue,
      status: status ?? this.status,
      receivedAt: receivedAt,
      assignedStaffId: assignedStaffId ?? this.assignedStaffId,
      quote: quote ?? this.quote,
      promisedAt: promisedAt,
      notes: notes ?? this.notes,
      underWarranty: underWarranty,
      collectedAt: collectedAt ?? this.collectedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'number': number,
        'customerId': customerId,
        'itemDescription': itemDescription,
        'issue': issue,
        'status': status.name,
        'receivedAt': dateToJson(receivedAt),
        'assignedStaffId': assignedStaffId,
        'quote': quote,
        'promisedAt': dateToJsonOrNull(promisedAt),
        'notes': notes,
        'underWarranty': underWarranty,
        'collectedAt': dateToJsonOrNull(collectedAt),
      };

  factory RepairTicket.fromJson(Map<String, dynamic> json) => RepairTicket(
        id: asString(json['id']),
        number: asString(json['number']),
        customerId: asString(json['customerId']),
        itemDescription: asString(json['itemDescription']),
        issue: asString(json['issue']),
        status: enumByName(
          RepairStatus.values,
          json['status'],
          RepairStatus.received,
        ),
        receivedAt: parseDate(json['receivedAt']),
        assignedStaffId: json['assignedStaffId'] as String?,
        quote: asDouble(json['quote']),
        promisedAt: parseDateOrNull(json['promisedAt']),
        notes: asString(json['notes']),
        underWarranty: asBool(json['underWarranty']),
        collectedAt: parseDateOrNull(json['collectedAt']),
      );
}

class WarrantyClaim {
  const WarrantyClaim({
    required this.id,
    required this.repairId,
    required this.reason,
    required this.status,
    required this.createdAt,
    this.decidedBy,
    this.decisionNote = '',
  });

  final String id;
  final String repairId;
  final String reason;
  final WarrantyStatus status;
  final DateTime createdAt;
  final String? decidedBy;
  final String decisionNote;

  WarrantyClaim copyWith({
    WarrantyStatus? status,
    String? decidedBy,
    String? decisionNote,
  }) {
    return WarrantyClaim(
      id: id,
      repairId: repairId,
      reason: reason,
      status: status ?? this.status,
      createdAt: createdAt,
      decidedBy: decidedBy ?? this.decidedBy,
      decisionNote: decisionNote ?? this.decisionNote,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'repairId': repairId,
        'reason': reason,
        'status': status.name,
        'createdAt': dateToJson(createdAt),
        'decidedBy': decidedBy,
        'decisionNote': decisionNote,
      };

  factory WarrantyClaim.fromJson(Map<String, dynamic> json) => WarrantyClaim(
        id: asString(json['id']),
        repairId: asString(json['repairId']),
        reason: asString(json['reason']),
        status: enumByName(
          WarrantyStatus.values,
          json['status'],
          WarrantyStatus.pending,
        ),
        createdAt: parseDate(json['createdAt']),
        decidedBy: json['decidedBy'] as String?,
        decisionNote: asString(json['decisionNote']),
      );
}

class Appointment {
  const Appointment({
    required this.id,
    required this.customerId,
    required this.type,
    required this.startsAt,
    required this.status,
    this.staffId,
    this.durationMinutes = 30,
    this.notes = '',
  });

  final String id;
  final String customerId;
  final AppointmentType type;
  final DateTime startsAt;
  final AppointmentStatus status;
  final String? staffId;
  final int durationMinutes;
  final String notes;

  DateTime get endsAt => startsAt.add(Duration(minutes: durationMinutes));

  Appointment copyWith({
    AppointmentStatus? status,
    String? staffId,
    DateTime? startsAt,
    String? notes,
  }) {
    return Appointment(
      id: id,
      customerId: customerId,
      type: type,
      startsAt: startsAt ?? this.startsAt,
      status: status ?? this.status,
      staffId: staffId ?? this.staffId,
      durationMinutes: durationMinutes,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'customerId': customerId,
        'type': type.name,
        'startsAt': dateToJson(startsAt),
        'status': status.name,
        'staffId': staffId,
        'durationMinutes': durationMinutes,
        'notes': notes,
      };

  factory Appointment.fromJson(Map<String, dynamic> json) => Appointment(
        id: asString(json['id']),
        customerId: asString(json['customerId']),
        type: enumByName(
          AppointmentType.values,
          json['type'],
          AppointmentType.eyeExam,
        ),
        startsAt: parseDate(json['startsAt']),
        status: enumByName(
          AppointmentStatus.values,
          json['status'],
          AppointmentStatus.scheduled,
        ),
        staffId: json['staffId'] as String?,
        durationMinutes: asInt(json['durationMinutes'], 30),
        notes: asString(json['notes']),
      );
}

class Expense {
  const Expense({
    required this.id,
    required this.category,
    required this.amount,
    required this.at,
    required this.staffId,
    this.note = '',
  });

  final String id;
  final String category;
  final double amount;
  final DateTime at;
  final String staffId;
  final String note;

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'amount': amount,
        'at': dateToJson(at),
        'staffId': staffId,
        'note': note,
      };

  factory Expense.fromJson(Map<String, dynamic> json) => Expense(
        id: asString(json['id']),
        category: asString(json['category']),
        amount: asDouble(json['amount']),
        at: parseDate(json['at']),
        staffId: asString(json['staffId']),
        note: asString(json['note']),
      );
}

class CashSession {
  const CashSession({
    required this.id,
    required this.openedAt,
    required this.openedBy,
    required this.openingFloat,
    required this.status,
    this.closedAt,
    this.closedBy,
    this.countedCash,
    this.notes = '',
  });

  final String id;
  final DateTime openedAt;
  final String openedBy;
  final double openingFloat;
  final CashSessionStatus status;
  final DateTime? closedAt;
  final String? closedBy;
  final double? countedCash;
  final String notes;

  CashSession copyWith({
    CashSessionStatus? status,
    DateTime? closedAt,
    String? closedBy,
    double? countedCash,
    String? notes,
  }) {
    return CashSession(
      id: id,
      openedAt: openedAt,
      openedBy: openedBy,
      openingFloat: openingFloat,
      status: status ?? this.status,
      closedAt: closedAt ?? this.closedAt,
      closedBy: closedBy ?? this.closedBy,
      countedCash: countedCash ?? this.countedCash,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'openedAt': dateToJson(openedAt),
        'openedBy': openedBy,
        'openingFloat': openingFloat,
        'status': status.name,
        'closedAt': dateToJsonOrNull(closedAt),
        'closedBy': closedBy,
        'countedCash': countedCash,
        'notes': notes,
      };

  factory CashSession.fromJson(Map<String, dynamic> json) => CashSession(
        id: asString(json['id']),
        openedAt: parseDate(json['openedAt']),
        openedBy: asString(json['openedBy']),
        openingFloat: asDouble(json['openingFloat']),
        status: enumByName(
          CashSessionStatus.values,
          json['status'],
          CashSessionStatus.open,
        ),
        closedAt: parseDateOrNull(json['closedAt']),
        closedBy: json['closedBy'] as String?,
        countedCash: json['countedCash'] == null
            ? null
            : asDouble(json['countedCash']),
        notes: asString(json['notes']),
      );
}

class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.at,
    required this.staffId,
    required this.action,
    required this.detail,
  });

  final String id;
  final DateTime at;
  final String staffId;
  final String action;
  final String detail;

  Map<String, dynamic> toJson() => {
        'id': id,
        'at': dateToJson(at),
        'staffId': staffId,
        'action': action,
        'detail': detail,
      };

  factory AuditEntry.fromJson(Map<String, dynamic> json) => AuditEntry(
        id: asString(json['id']),
        at: parseDate(json['at']),
        staffId: asString(json['staffId']),
        action: asString(json['action']),
        detail: asString(json['detail']),
      );
}

class ShopSettings {
  const ShopSettings({
    this.name = 'Lumen Optical',
    this.tagline = 'Precision optics. Calm retail.',
    this.phone = '',
    this.email = '',
    this.address = '',
    this.gstin = '',
    this.currency = 'INR',
    this.taxRate = 18,
    this.branchName = 'Main store',
    this.receiptFooter = 'Thank you for choosing Lumen Optical.',
    this.lowStockDigest = true,
  });

  final String name;
  final String tagline;
  final String phone;
  final String email;
  final String address;
  final String gstin;
  final String currency;
  final double taxRate;
  final String branchName;
  final String receiptFooter;
  final bool lowStockDigest;

  ShopSettings copyWith({
    String? name,
    String? tagline,
    String? phone,
    String? email,
    String? address,
    String? gstin,
    String? currency,
    double? taxRate,
    String? branchName,
    String? receiptFooter,
    bool? lowStockDigest,
  }) {
    return ShopSettings(
      name: name ?? this.name,
      tagline: tagline ?? this.tagline,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      gstin: gstin ?? this.gstin,
      currency: currency ?? this.currency,
      taxRate: taxRate ?? this.taxRate,
      branchName: branchName ?? this.branchName,
      receiptFooter: receiptFooter ?? this.receiptFooter,
      lowStockDigest: lowStockDigest ?? this.lowStockDigest,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'tagline': tagline,
        'phone': phone,
        'email': email,
        'address': address,
        'gstin': gstin,
        'currency': currency,
        'taxRate': taxRate,
        'branchName': branchName,
        'receiptFooter': receiptFooter,
        'lowStockDigest': lowStockDigest,
      };

  factory ShopSettings.fromJson(Map<String, dynamic> json) => ShopSettings(
        name: asString(json['name'], 'Lumen Optical'),
        tagline: asString(json['tagline'], 'Precision optics. Calm retail.'),
        phone: asString(json['phone']),
        email: asString(json['email']),
        address: asString(json['address']),
        gstin: asString(json['gstin']),
        currency: asString(json['currency'], 'INR'),
        taxRate: asDouble(json['taxRate'], 18),
        branchName: asString(json['branchName'], 'Main store'),
        receiptFooter: asString(
          json['receiptFooter'],
          'Thank you for choosing Lumen Optical.',
        ),
        lowStockDigest: asBool(json['lowStockDigest'], true),
      );
}
