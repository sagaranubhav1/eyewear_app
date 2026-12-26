import '../../core/utils/json_converters.dart';
import '../../core/utils/money.dart';
import 'enums.dart';

class SaleLine {
  const SaleLine({
    required this.productId,
    required this.name,
    required this.sku,
    required this.quantity,
    required this.unitPrice,
    this.discount = 0,
    this.taxRate = 0,
  });

  final String productId;
  final String name;
  final String sku;
  final int quantity;
  final double unitPrice;
  final double discount;
  final double taxRate;

  double get lineNet => Money.round((unitPrice * quantity) - discount);
  double get lineTax => Money.round(lineNet * taxRate / 100);
  double get lineTotal => Money.round(lineNet + lineTax);

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'name': name,
        'sku': sku,
        'quantity': quantity,
        'unitPrice': unitPrice,
        'discount': discount,
        'taxRate': taxRate,
      };

  factory SaleLine.fromJson(Map<String, dynamic> json) => SaleLine(
        productId: asString(json['productId']),
        name: asString(json['name']),
        sku: asString(json['sku']),
        quantity: asInt(json['quantity'], 1),
        unitPrice: asDouble(json['unitPrice']),
        discount: asDouble(json['discount']),
        taxRate: asDouble(json['taxRate']),
      );
}

class Payment {
  const Payment({
    required this.id,
    required this.amount,
    required this.method,
    required this.at,
    required this.staffId,
    this.reference = '',
  });

  final String id;
  final double amount;
  final PaymentMethod method;
  final DateTime at;
  final String staffId;
  final String reference;

  Map<String, dynamic> toJson() => {
        'id': id,
        'amount': amount,
        'method': method.name,
        'at': dateToJson(at),
        'staffId': staffId,
        'reference': reference,
      };

  factory Payment.fromJson(Map<String, dynamic> json) => Payment(
        id: asString(json['id']),
        amount: asDouble(json['amount']),
        method: enumByName(PaymentMethod.values, json['method'], PaymentMethod.cash),
        at: parseDate(json['at']),
        staffId: asString(json['staffId']),
        reference: asString(json['reference']),
      );
}

class Sale {
  const Sale({
    required this.id,
    required this.number,
    required this.type,
    required this.lines,
    required this.payments,
    required this.createdAt,
    required this.staffId,
    this.customerId,
    this.orderId,
    this.discount = 0,
    this.notes = '',
    this.status = SaleStatus.completed,
  });

  final String id;
  final String number;
  final SaleType type;
  final List<SaleLine> lines;
  final List<Payment> payments;
  final DateTime createdAt;
  final String staffId;
  final String? customerId;
  final String? orderId;
  final double discount;
  final String notes;
  final SaleStatus status;

  double get subtotal =>
      Money.round(lines.fold<double>(0, (sum, line) => sum + line.lineNet));
  double get tax =>
      Money.round(lines.fold<double>(0, (sum, line) => sum + line.lineTax));
  double get total => Money.round(subtotal + tax - discount);
  double get paid =>
      Money.round(payments.fold<double>(0, (sum, payment) => sum + payment.amount));
  double get balance => Money.round((total - paid).clamp(0, double.infinity));

  Sale copyWith({
    List<Payment>? payments,
    SaleStatus? status,
    String? notes,
  }) {
    return Sale(
      id: id,
      number: number,
      type: type,
      lines: lines,
      payments: payments ?? this.payments,
      createdAt: createdAt,
      staffId: staffId,
      customerId: customerId,
      orderId: orderId,
      discount: discount,
      notes: notes ?? this.notes,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'number': number,
        'type': type.name,
        'lines': lines.map((e) => e.toJson()).toList(),
        'payments': payments.map((e) => e.toJson()).toList(),
        'createdAt': dateToJson(createdAt),
        'staffId': staffId,
        'customerId': customerId,
        'orderId': orderId,
        'discount': discount,
        'notes': notes,
        'status': status.name,
      };

  factory Sale.fromJson(Map<String, dynamic> json) => Sale(
        id: asString(json['id']),
        number: asString(json['number']),
        type: enumByName(SaleType.values, json['type'], SaleType.overTheCounter),
        lines: asMapList(json['lines']).map(SaleLine.fromJson).toList(),
        payments: asMapList(json['payments']).map(Payment.fromJson).toList(),
        createdAt: parseDate(json['createdAt']),
        staffId: asString(json['staffId']),
        customerId: json['customerId'] as String?,
        orderId: json['orderId'] as String?,
        discount: asDouble(json['discount']),
        notes: asString(json['notes']),
        status: enumByName(SaleStatus.values, json['status'], SaleStatus.completed),
      );
}

class FittingMeasurements {
  const FittingMeasurements({
    this.distancePd = 0,
    this.nearPd = 0,
    this.rightPd = 0,
    this.leftPd = 0,
    this.rightHeight = 0,
    this.leftHeight = 0,
    this.vertex = 12,
    this.pantoscopic = 8,
    this.wrap = 5,
    this.a = 0,
    this.b = 0,
    this.dbl = 0,
    this.ed = 0,
    this.temple = 0,
  });

  final double distancePd;
  final double nearPd;
  final double rightPd;
  final double leftPd;
  final double rightHeight;
  final double leftHeight;
  final double vertex;
  final double pantoscopic;
  final double wrap;
  final double a;
  final double b;
  final double dbl;
  final double ed;
  final double temple;

  Map<String, dynamic> toJson() => {
        'distancePd': distancePd,
        'nearPd': nearPd,
        'rightPd': rightPd,
        'leftPd': leftPd,
        'rightHeight': rightHeight,
        'leftHeight': leftHeight,
        'vertex': vertex,
        'pantoscopic': pantoscopic,
        'wrap': wrap,
        'a': a,
        'b': b,
        'dbl': dbl,
        'ed': ed,
        'temple': temple,
      };

  factory FittingMeasurements.fromJson(Map<String, dynamic> json) =>
      FittingMeasurements(
        distancePd: asDouble(json['distancePd']),
        nearPd: asDouble(json['nearPd']),
        rightPd: asDouble(json['rightPd']),
        leftPd: asDouble(json['leftPd']),
        rightHeight: asDouble(json['rightHeight']),
        leftHeight: asDouble(json['leftHeight']),
        vertex: asDouble(json['vertex'], 12),
        pantoscopic: asDouble(json['pantoscopic'], 8),
        wrap: asDouble(json['wrap'], 5),
        a: asDouble(json['a']),
        b: asDouble(json['b']),
        dbl: asDouble(json['dbl']),
        ed: asDouble(json['ed']),
        temple: asDouble(json['temple']),
      );
}

class OpticalOrder {
  const OpticalOrder({
    required this.id,
    required this.number,
    required this.customerId,
    required this.saleId,
    required this.createdAt,
    required this.status,
    this.prescriptionId,
    this.frameProductId,
    this.lensProductId,
    this.coatingProductIds = const [],
    this.labName = 'In-house lab',
    this.measurements = const FittingMeasurements(),
    this.promisedAt,
    this.notes = '',
    this.qcNotes = '',
    this.frameSource = 'Stock',
  });

  final String id;
  final String number;
  final String customerId;
  final String saleId;
  final DateTime createdAt;
  final LabStatus status;
  final String? prescriptionId;
  final String? frameProductId;
  final String? lensProductId;
  final List<String> coatingProductIds;
  final String labName;
  final FittingMeasurements measurements;
  final DateTime? promisedAt;
  final String notes;
  final String qcNotes;
  final String frameSource;

  bool get isOverdue =>
      promisedAt != null &&
      status != LabStatus.collected &&
      promisedAt!.isBefore(DateTime.now());

  OpticalOrder copyWith({
    LabStatus? status,
    String? labName,
    DateTime? promisedAt,
    String? notes,
    String? qcNotes,
  }) {
    return OpticalOrder(
      id: id,
      number: number,
      customerId: customerId,
      saleId: saleId,
      createdAt: createdAt,
      status: status ?? this.status,
      prescriptionId: prescriptionId,
      frameProductId: frameProductId,
      lensProductId: lensProductId,
      coatingProductIds: coatingProductIds,
      labName: labName ?? this.labName,
      measurements: measurements,
      promisedAt: promisedAt ?? this.promisedAt,
      notes: notes ?? this.notes,
      qcNotes: qcNotes ?? this.qcNotes,
      frameSource: frameSource,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'number': number,
        'customerId': customerId,
        'saleId': saleId,
        'createdAt': dateToJson(createdAt),
        'status': status.name,
        'prescriptionId': prescriptionId,
        'frameProductId': frameProductId,
        'lensProductId': lensProductId,
        'coatingProductIds': coatingProductIds,
        'labName': labName,
        'measurements': measurements.toJson(),
        'promisedAt': dateToJsonOrNull(promisedAt),
        'notes': notes,
        'qcNotes': qcNotes,
        'frameSource': frameSource,
      };

  factory OpticalOrder.fromJson(Map<String, dynamic> json) => OpticalOrder(
        id: asString(json['id']),
        number: asString(json['number']),
        customerId: asString(json['customerId']),
        saleId: asString(json['saleId']),
        createdAt: parseDate(json['createdAt']),
        status: enumByName(LabStatus.values, json['status'], LabStatus.draft),
        prescriptionId: json['prescriptionId'] as String?,
        frameProductId: json['frameProductId'] as String?,
        lensProductId: json['lensProductId'] as String?,
        coatingProductIds: (json['coatingProductIds'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        labName: asString(json['labName'], 'In-house lab'),
        measurements: FittingMeasurements.fromJson(
          Map<String, dynamic>.from(json['measurements'] as Map? ?? {}),
        ),
        promisedAt: parseDateOrNull(json['promisedAt']),
        notes: asString(json['notes']),
        qcNotes: asString(json['qcNotes']),
        frameSource: asString(json['frameSource'], 'Stock'),
      );
}

class PurchaseLine {
  const PurchaseLine({
    required this.productId,
    required this.quantity,
    required this.unitCost,
    this.received = 0,
  });

  final String productId;
  final int quantity;
  final double unitCost;
  final int received;

  double get total => Money.round(quantity * unitCost);

  PurchaseLine copyWith({int? received}) => PurchaseLine(
        productId: productId,
        quantity: quantity,
        unitCost: unitCost,
        received: received ?? this.received,
      );

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'quantity': quantity,
        'unitCost': unitCost,
        'received': received,
      };

  factory PurchaseLine.fromJson(Map<String, dynamic> json) => PurchaseLine(
        productId: asString(json['productId']),
        quantity: asInt(json['quantity']),
        unitCost: asDouble(json['unitCost']),
        received: asInt(json['received']),
      );
}

class PurchaseOrder {
  const PurchaseOrder({
    required this.id,
    required this.number,
    required this.supplierId,
    required this.lines,
    required this.createdAt,
    required this.status,
    this.expectedAt,
    this.notes = '',
  });

  final String id;
  final String number;
  final String supplierId;
  final List<PurchaseLine> lines;
  final DateTime createdAt;
  final PurchaseStatus status;
  final DateTime? expectedAt;
  final String notes;

  double get total =>
      Money.round(lines.fold<double>(0, (sum, line) => sum + line.total));

  PurchaseOrder copyWith({
    List<PurchaseLine>? lines,
    PurchaseStatus? status,
  }) {
    return PurchaseOrder(
      id: id,
      number: number,
      supplierId: supplierId,
      lines: lines ?? this.lines,
      createdAt: createdAt,
      status: status ?? this.status,
      expectedAt: expectedAt,
      notes: notes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'number': number,
        'supplierId': supplierId,
        'lines': lines.map((e) => e.toJson()).toList(),
        'createdAt': dateToJson(createdAt),
        'status': status.name,
        'expectedAt': dateToJsonOrNull(expectedAt),
        'notes': notes,
      };

  factory PurchaseOrder.fromJson(Map<String, dynamic> json) => PurchaseOrder(
        id: asString(json['id']),
        number: asString(json['number']),
        supplierId: asString(json['supplierId']),
        lines: asMapList(json['lines']).map(PurchaseLine.fromJson).toList(),
        createdAt: parseDate(json['createdAt']),
        status: enumByName(
          PurchaseStatus.values,
          json['status'],
          PurchaseStatus.draft,
        ),
        expectedAt: parseDateOrNull(json['expectedAt']),
        notes: asString(json['notes']),
      );
}
