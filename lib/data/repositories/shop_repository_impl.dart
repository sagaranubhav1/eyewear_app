import 'dart:convert';

import '../../core/error/failures.dart';
import '../../core/error/result.dart';
import '../../core/utils/id_generator.dart';
import '../../core/utils/money.dart';
import '../../domain/entities/catalog.dart';
import '../../domain/entities/commerce.dart';
import '../../domain/entities/enums.dart';
import '../../domain/entities/growth.dart';
import '../../domain/entities/marketing.dart';
import '../../domain/entities/operations.dart';
import '../../domain/entities/people.dart';
import '../../domain/entities/prescription.dart';
import '../../domain/entities/shop_snapshot.dart';
import '../../domain/repositories/shop_repository.dart';
import '../local/shop_local_data_source.dart';
import '../seed/seed_data.dart';

class ShopRepositoryImpl implements ShopRepository {
  ShopRepositoryImpl({
    required ShopLocalDataSource local,
    IdGenerator? ids,
  })  : _local = local,
        _ids = ids ?? IdGenerator();

  final ShopLocalDataSource _local;
  final IdGenerator _ids;
  ShopSnapshot _snapshot = SeedData.build();

  @override
  ShopSnapshot get snapshot => _snapshot;

  @override
  Future<void> load() async {
    await _local.init();
    final stored = _local.read();
    final needsReseed = stored == null || stored.sales.every((sale) => sale.id != 'sa-04');
    _snapshot = needsReseed ? SeedData.build() : stored;
    var dirty = needsReseed;
    if (_snapshot.offers.isEmpty) {
      _snapshot = _snapshot.copyWith(offers: SeedData.build().offers);
      dirty = true;
    }
    if (_snapshot.campaigns.isEmpty) {
      final seed = SeedData.build();
      _snapshot = _snapshot.copyWith(campaigns: seed.campaigns, adLeads: seed.adLeads);
      dirty = true;
    }
    if (_snapshot.products.every((item) => !item.isPowerBlank)) {
      final blanks = SeedData.build().products.where((item) => item.isPowerBlank);
      _snapshot = _snapshot.copyWith(products: [...blanks, ..._snapshot.products]);
      dirty = true;
    }
    if (dirty) {
      await persist();
    }
  }

  @override
  Future<void> persist() => _local.write(_snapshot);

  @override
  Future<void> resetDemoData() async {
    _snapshot = SeedData.build();
    await persist();
  }

  @override
  Result<StaffMember> authenticate(String staffId, String pin) {
    StaffMember? match;
    for (final member in _snapshot.staff) {
      if (member.id == staffId) {
        match = member;
        break;
      }
    }
    if (match == null || !match.active) {
      return const Err(AuthFailure('Staff account not found.'));
    }
    if (match.pin != pin) {
      return const Err(AuthFailure('Incorrect PIN.'));
    }
    return Success(match);
  }

  @override
  Future<Result<Customer>> saveCustomer(Customer customer) async {
    if (customer.name.trim().isEmpty || customer.phone.trim().isEmpty) {
      return const Err(ValidationFailure('Name and phone are required.'));
    }
    _snapshot = _snapshot.copyWith(
      customers: _upsert(_snapshot.customers, customer, (item) => item.id),
    );
    await _audit('system', 'customer.save', customer.name);
    await persist();
    return Success(customer);
  }

  @override
  Future<Result<Prescription>> savePrescription(Prescription prescription) async {
    if (prescription.customerId.isEmpty) {
      return const Err(ValidationFailure('Prescription must belong to a customer.'));
    }
    if (prescription.right.hasCylinder &&
        (prescription.right.axis < 1 || prescription.right.axis > 180)) {
      return const Err(ValidationFailure('Right axis must be between 1 and 180.'));
    }
    if (prescription.left.hasCylinder &&
        (prescription.left.axis < 1 || prescription.left.axis > 180)) {
      return const Err(ValidationFailure('Left axis must be between 1 and 180.'));
    }
    _snapshot = _snapshot.copyWith(
      prescriptions:
          _upsert(_snapshot.prescriptions, prescription, (item) => item.id),
    );
    await persist();
    return Success(prescription);
  }

  @override
  Future<Result<Product>> saveProduct(Product product) async {
    if (product.sku.trim().isEmpty || product.name.trim().isEmpty) {
      return const Err(ValidationFailure('SKU and name are required.'));
    }
    _snapshot = _snapshot.copyWith(
      products: _upsert(_snapshot.products, product, (item) => item.id),
    );
    await persist();
    return Success(product);
  }

  @override
  Future<Result<Supplier>> saveSupplier(Supplier supplier) async {
    if (supplier.name.trim().isEmpty) {
      return const Err(ValidationFailure('Supplier name is required.'));
    }
    _snapshot = _snapshot.copyWith(
      suppliers: _upsert(_snapshot.suppliers, supplier, (item) => item.id),
    );
    await persist();
    return Success(supplier);
  }

  @override
  Future<Result<StaffMember>> saveStaff(StaffMember staff) async {
    if (staff.pin.length < 4) {
      return const Err(ValidationFailure('PIN must be at least 4 digits.'));
    }
    _snapshot = _snapshot.copyWith(
      staff: _upsert(_snapshot.staff, staff, (item) => item.id),
    );
    await persist();
    return Success(staff);
  }

  @override
  Future<Result<ShopSettings>> saveSettings(ShopSettings settings) async {
    _snapshot = _snapshot.copyWith(settings: settings);
    await persist();
    return Success(settings);
  }

  @override
  Future<Result<Sale>> checkout(CheckoutRequest request) async {
    if (request.lines.isEmpty) {
      return const Err(ValidationFailure('Add at least one item.'));
    }
    if (request.createLabJob &&
        (request.customerId == null || request.prescriptionId == null)) {
      return const Err(
        ValidationFailure('A lab order needs a customer and prescription.'),
      );
    }

    final products = [..._snapshot.products];
    final movements = [..._snapshot.stockMovements];
    for (final line in request.lines) {
      final index = products.indexWhere((item) => item.id == line.productId);
      if (index < 0) {
        return Err(NotFoundFailure('Product ${line.name} is missing.'));
      }
      final product = products[index];
      if (product.tracksStock && product.stock < line.quantity) {
        return Err(
          StockFailure('${product.name} has only ${product.stock} in stock.'),
        );
      }
      if (product.tracksStock) {
        products[index] = product.copyWith(stock: product.stock - line.quantity);
        movements.add(
          StockMovement(
            id: _ids.next(),
            productId: product.id,
            quantity: -line.quantity,
            reason: StockReason.sale,
            at: DateTime.now(),
            staffId: request.staffId,
            reference: 'checkout',
          ),
        );
      }
    }

    var discount = request.discount;
    if (request.offerCode.trim().isNotEmpty) {
      Offer? offer;
      for (final item in _snapshot.offers) {
        if (item.active && item.code.toLowerCase() == request.offerCode.trim().toLowerCase()) {
          offer = item;
          break;
        }
      }
      if (offer == null) {
        return const Err(ValidationFailure('Offer code is not valid.'));
      }
      final subtotal = request.lines.fold<double>(0, (sum, line) => sum + line.lineNet);
      discount += offer.discountFor(subtotal);
    }

    var customers = [..._snapshot.customers];
    var loyaltyLog = [..._snapshot.loyaltyLog];
    if (request.customerId != null) {
      final customerIndex = customers.indexWhere((item) => item.id == request.customerId);
      if (customerIndex >= 0) {
        final customer = customers[customerIndex];
        if (request.loyaltyRedeem > customer.loyaltyPoints) {
          return const Err(ValidationFailure('Not enough loyalty points.'));
        }
        if (request.loyaltyRedeem > 0) {
          discount += request.loyaltyRedeem.toDouble();
          customers[customerIndex] = customer.copyWith(
            loyaltyPoints: customer.loyaltyPoints - request.loyaltyRedeem,
          );
          loyaltyLog = [
            LoyaltyEntry(
              id: _ids.next(),
              customerId: customer.id,
              points: -request.loyaltyRedeem,
              at: DateTime.now(),
              reason: 'Redeemed at checkout',
            ),
            ...loyaltyLog,
          ];
        }
      }
    }

    final saleSequence = _snapshot.saleSequence + 1;
    final saleId = _ids.next();
    var orderId = request.createLabJob ? _ids.next() : null;
    final sale = Sale(
      id: saleId,
      number: _ids.ticket('SO', saleSequence),
      type: request.type,
      lines: [...request.lines],
      payments: [...request.payments],
      createdAt: DateTime.now(),
      staffId: request.staffId,
      customerId: request.customerId,
      orderId: orderId,
      discount: discount,
      notes: request.notes,
      status: _statusFor(
        Sale(
          id: saleId,
          number: '',
          type: request.type,
          lines: [...request.lines],
          payments: [...request.payments],
          createdAt: DateTime.now(),
          staffId: request.staffId,
          discount: discount,
        ),
      ),
    );

    final orders = [..._snapshot.orders];
    var orderSequence = _snapshot.orderSequence;
    if (request.createLabJob) {
      orderSequence += 1;
      orders.add(
        OpticalOrder(
          id: orderId!,
          number: _ids.ticket('LB', orderSequence),
          customerId: request.customerId!,
          saleId: saleId,
          prescriptionId: request.prescriptionId,
          frameProductId: request.frameProductId,
          lensProductId: request.lensProductId,
          coatingProductIds: request.coatingProductIds,
          labName: request.labName,
          measurements: request.measurements,
          promisedAt: request.promisedAt,
          createdAt: DateTime.now(),
          status: LabStatus.draft,
          notes: request.notes,
        ),
      );
    }

    if (request.customerId != null) {
      final customerIndex = customers.indexWhere((item) => item.id == request.customerId);
      if (customerIndex >= 0) {
        final earned = (sale.total / 100).floor();
        if (earned > 0) {
          final customer = customers[customerIndex];
          customers[customerIndex] = customer.copyWith(
            loyaltyPoints: customer.loyaltyPoints + earned,
          );
          loyaltyLog = [
            LoyaltyEntry(
              id: _ids.next(),
              customerId: customer.id,
              points: earned,
              at: DateTime.now(),
              reason: 'Earned on ${sale.number}',
            ),
            ...loyaltyLog,
          ];
        }
      }
    }

    _snapshot = _snapshot.copyWith(
      products: products,
      stockMovements: movements,
      sales: [sale, ..._snapshot.sales],
      orders: orders,
      customers: customers,
      loyaltyLog: loyaltyLog,
      saleSequence: saleSequence,
      orderSequence: orderSequence,
    );
    await _audit(request.staffId, 'sale.checkout', sale.number);
    await persist();
    return Success(sale);
  }

  @override
  Future<Result<Sale>> takePayment({
    required String saleId,
    required Payment payment,
  }) async {
    final index = _snapshot.sales.indexWhere((item) => item.id == saleId);
    if (index < 0) return const Err(NotFoundFailure('Sale not found.'));
    if (payment.amount <= 0) {
      return const Err(ValidationFailure('Payment amount must be greater than zero.'));
    }
    final current = _snapshot.sales[index];
    if (payment.amount - current.balance > 0.05) {
      return const Err(ValidationFailure('Payment exceeds the outstanding balance.'));
    }
    final updated = current.copyWith(
      payments: [...current.payments, payment],
    );
    final withStatus = updated.copyWith(status: _statusFor(updated));
    final sales = [..._snapshot.sales]..[index] = withStatus;
    _snapshot = _snapshot.copyWith(sales: sales);
    await _audit(payment.staffId, 'sale.payment', current.number);
    await persist();
    return Success(withStatus);
  }

  @override
  Future<Result<Sale>> refundSale({
    required String saleId,
    required String staffId,
  }) async {
    final index = _snapshot.sales.indexWhere((item) => item.id == saleId);
    if (index < 0) return const Err(NotFoundFailure('Sale not found.'));
    final sale = _snapshot.sales[index];
    if (sale.status == SaleStatus.refunded) {
      return const Err(ValidationFailure('Sale is already refunded.'));
    }

    final products = [..._snapshot.products];
    final movements = [..._snapshot.stockMovements];
    for (final line in sale.lines) {
      final productIndex = products.indexWhere((item) => item.id == line.productId);
      if (productIndex < 0) continue;
      final product = products[productIndex];
      if (!product.tracksStock) continue;
      products[productIndex] =
          product.copyWith(stock: product.stock + line.quantity);
      movements.add(
        StockMovement(
          id: _ids.next(),
          productId: product.id,
          quantity: line.quantity,
          reason: StockReason.returnIn,
          at: DateTime.now(),
          staffId: staffId,
          reference: sale.number,
        ),
      );
    }

    final refunded = sale.copyWith(status: SaleStatus.refunded);
    final sales = [..._snapshot.sales]..[index] = refunded;
    _snapshot = _snapshot.copyWith(
      sales: sales,
      products: products,
      stockMovements: movements,
    );
    await _audit(staffId, 'sale.refund', sale.number);
    await persist();
    return Success(refunded);
  }

  @override
  Future<Result<OpticalOrder>> advanceLabJob({
    required String orderId,
    required String staffId,
    LabStatus? to,
    String qcNotes = '',
  }) async {
    final index = _snapshot.orders.indexWhere((item) => item.id == orderId);
    if (index < 0) return const Err(NotFoundFailure('Lab job not found.'));
    final current = _snapshot.orders[index];
    final next = to ?? current.status.next;
    if (next == null) {
      return const Err(ValidationFailure('This job is already complete.'));
    }
    final updated = current.copyWith(status: next, qcNotes: qcNotes);
    final orders = [..._snapshot.orders]..[index] = updated;
    _snapshot = _snapshot.copyWith(orders: orders);
    await _audit(staffId, 'lab.advance', '${current.number} → ${next.label}');
    await persist();
    return Success(updated);
  }

  @override
  Future<Result<OpticalOrder>> collectOrder({
    required String orderId,
    required String staffId,
  }) async {
    return advanceLabJob(
      orderId: orderId,
      staffId: staffId,
      to: LabStatus.collected,
    );
  }

  @override
  Future<Result<RepairTicket>> saveRepair(RepairTicket ticket) async {
    if (ticket.issue.trim().isEmpty) {
      return const Err(ValidationFailure('Describe the repair issue.'));
    }
    var repairs = [..._snapshot.repairs];
    var sequence = _snapshot.repairSequence;
    RepairTicket stored = ticket;
    final index = repairs.indexWhere((item) => item.id == ticket.id);
    if (index >= 0) {
      repairs[index] = ticket;
    } else {
      sequence += 1;
      stored = RepairTicket(
        id: ticket.id.isEmpty ? _ids.next() : ticket.id,
        number: ticket.number.isEmpty ? _ids.ticket('RP', sequence) : ticket.number,
        customerId: ticket.customerId,
        itemDescription: ticket.itemDescription,
        issue: ticket.issue,
        status: ticket.status,
        receivedAt: ticket.receivedAt,
        assignedStaffId: ticket.assignedStaffId,
        quote: ticket.quote,
        promisedAt: ticket.promisedAt,
        notes: ticket.notes,
        underWarranty: ticket.underWarranty,
      );
      repairs = [stored, ...repairs];
    }
    _snapshot = _snapshot.copyWith(repairs: repairs, repairSequence: sequence);
    await persist();
    return Success(stored);
  }

  @override
  Future<Result<WarrantyClaim>> saveWarranty(WarrantyClaim claim) async {
    _snapshot = _snapshot.copyWith(
      warranties: _upsert(_snapshot.warranties, claim, (item) => item.id),
    );
    await persist();
    return Success(claim);
  }

  @override
  Future<Result<Appointment>> saveAppointment(Appointment appointment) async {
    _snapshot = _snapshot.copyWith(
      appointments:
          _upsert(_snapshot.appointments, appointment, (item) => item.id),
    );
    await persist();
    return Success(appointment);
  }

  @override
  Future<Result<PurchaseOrder>> savePurchaseOrder(PurchaseOrder order) async {
    if (order.lines.isEmpty) {
      return const Err(ValidationFailure('Add at least one purchase line.'));
    }
    var orders = [..._snapshot.purchaseOrders];
    var sequence = _snapshot.purchaseSequence;
    var stored = order;
    final index = orders.indexWhere((item) => item.id == order.id);
    if (index >= 0) {
      orders[index] = order;
    } else {
      sequence += 1;
      stored = PurchaseOrder(
        id: order.id.isEmpty ? _ids.next() : order.id,
        number: order.number.isEmpty ? _ids.ticket('PO', sequence) : order.number,
        supplierId: order.supplierId,
        lines: order.lines,
        createdAt: order.createdAt,
        status: order.status,
        expectedAt: order.expectedAt,
        notes: order.notes,
      );
      orders = [stored, ...orders];
    }
    _snapshot = _snapshot.copyWith(
      purchaseOrders: orders,
      purchaseSequence: sequence,
    );
    await persist();
    return Success(stored);
  }

  @override
  Future<Result<PurchaseOrder>> receivePurchaseOrder({
    required String orderId,
    required String staffId,
  }) async {
    final index =
        _snapshot.purchaseOrders.indexWhere((item) => item.id == orderId);
    if (index < 0) return const Err(NotFoundFailure('Purchase order not found.'));
    final order = _snapshot.purchaseOrders[index];
    if (order.status == PurchaseStatus.received) {
      return const Err(ValidationFailure('Purchase order already received.'));
    }

    final products = [..._snapshot.products];
    final movements = [..._snapshot.stockMovements];
    final lines = <PurchaseLine>[];
    for (final line in order.lines) {
      final productIndex =
          products.indexWhere((item) => item.id == line.productId);
      if (productIndex >= 0) {
        final product = products[productIndex];
        final incoming = line.quantity - line.received;
        products[productIndex] = product.copyWith(stock: product.stock + incoming);
        movements.add(
          StockMovement(
            id: _ids.next(),
            productId: product.id,
            quantity: incoming,
            reason: StockReason.purchase,
            at: DateTime.now(),
            staffId: staffId,
            reference: order.number,
          ),
        );
      }
      lines.add(line.copyWith(received: line.quantity));
    }

    final received = order.copyWith(
      lines: lines,
      status: PurchaseStatus.received,
    );
    final orders = [..._snapshot.purchaseOrders]..[index] = received;
    _snapshot = _snapshot.copyWith(
      purchaseOrders: orders,
      products: products,
      stockMovements: movements,
    );
    await _audit(staffId, 'purchase.receive', order.number);
    await persist();
    return Success(received);
  }

  @override
  Future<Result<Product>> adjustStock({
    required String productId,
    required int delta,
    required String staffId,
    required StockReason reason,
    String note = '',
  }) async {
    final index = _snapshot.products.indexWhere((item) => item.id == productId);
    if (index < 0) return const Err(NotFoundFailure('Product not found.'));
    final product = _snapshot.products[index];
    final nextStock = product.stock + delta;
    if (nextStock < 0) {
      return const Err(StockFailure('Stock cannot go below zero.'));
    }
    final updated = product.copyWith(stock: nextStock);
    final products = [..._snapshot.products]..[index] = updated;
    _snapshot = _snapshot.copyWith(
      products: products,
      stockMovements: [
        StockMovement(
          id: _ids.next(),
          productId: productId,
          quantity: delta,
          reason: reason,
          at: DateTime.now(),
          staffId: staffId,
          note: note,
        ),
        ..._snapshot.stockMovements,
      ],
    );
    await persist();
    return Success(updated);
  }

  @override
  Future<Result<CashSession>> openCashSession({
    required String staffId,
    required double openingFloat,
  }) async {
    final alreadyOpen = _snapshot.cashSessions.any(
      (session) => session.status == CashSessionStatus.open,
    );
    if (alreadyOpen) {
      return const Err(ValidationFailure('A cash session is already open.'));
    }
    final session = CashSession(
      id: _ids.next(),
      openedAt: DateTime.now(),
      openedBy: staffId,
      openingFloat: openingFloat,
      status: CashSessionStatus.open,
    );
    _snapshot = _snapshot.copyWith(
      cashSessions: [session, ..._snapshot.cashSessions],
    );
    await persist();
    return Success(session);
  }

  @override
  Future<Result<CashSession>> closeCashSession({
    required String staffId,
    required double countedCash,
    String notes = '',
  }) async {
    final index = _snapshot.cashSessions.indexWhere(
      (session) => session.status == CashSessionStatus.open,
    );
    if (index < 0) {
      return const Err(ValidationFailure('No open cash session.'));
    }
    final closed = _snapshot.cashSessions[index].copyWith(
      status: CashSessionStatus.closed,
      closedAt: DateTime.now(),
      closedBy: staffId,
      countedCash: countedCash,
      notes: notes,
    );
    final sessions = [..._snapshot.cashSessions]..[index] = closed;
    _snapshot = _snapshot.copyWith(cashSessions: sessions);
    await persist();
    return Success(closed);
  }

  @override
  Future<Result<Expense>> addExpense(Expense expense) async {
    if (expense.amount <= 0) {
      return const Err(ValidationFailure('Expense amount must be positive.'));
    }
    _snapshot = _snapshot.copyWith(expenses: [expense, ..._snapshot.expenses]);
    await persist();
    return Success(expense);
  }

  @override
  Future<Result<HeldBill>> holdBill(HeldBill bill) async {
    if (bill.lines.isEmpty) {
      return const Err(ValidationFailure('Add items before holding a bill.'));
    }
    _snapshot = _snapshot.copyWith(heldBills: [bill, ..._snapshot.heldBills]);
    await persist();
    return Success(bill);
  }

  @override
  Future<Result<bool>> discardHeldBill(String id) async {
    _snapshot = _snapshot.copyWith(
      heldBills: _snapshot.heldBills.where((item) => item.id != id).toList(),
    );
    await persist();
    return const Success(true);
  }

  @override
  Future<Result<Offer>> saveOffer(Offer offer) async {
    if (offer.code.trim().isEmpty) {
      return const Err(ValidationFailure('Offer code is required.'));
    }
    _snapshot = _snapshot.copyWith(offers: _upsert(_snapshot.offers, offer, (item) => item.id));
    await persist();
    return Success(offer);
  }

  @override
  Future<Result<AdCampaign>> saveCampaign(AdCampaign campaign) async {
    if (campaign.name.trim().isEmpty) {
      return const Err(ValidationFailure('Campaign name is required.'));
    }
    _snapshot = _snapshot.copyWith(
      campaigns: _upsert(_snapshot.campaigns, campaign, (item) => item.id),
    );
    await persist();
    return Success(campaign);
  }

  @override
  Future<Result<AdLead>> saveLead(AdLead lead) async {
    if (lead.name.trim().isEmpty || lead.phone.trim().isEmpty) {
      return const Err(ValidationFailure('Lead name and phone are required.'));
    }
    _snapshot = _snapshot.copyWith(
      adLeads: _upsert(_snapshot.adLeads, lead, (item) => item.id),
    );
    await persist();
    return Success(lead);
  }

  @override
  Future<Result<ShopSnapshot>> restoreBackup(String rawJson) async {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map) {
        return const Err(ValidationFailure('Backup file is not a shop snapshot.'));
      }
      _snapshot = ShopSnapshot.fromJson(Map<String, dynamic>.from(decoded));
      await persist();
      return Success(_snapshot);
    } catch (_) {
      return const Err(ValidationFailure('Could not read that backup.'));
    }
  }

  SaleStatus _statusFor(Sale sale) {
    if (sale.paid <= 0) return SaleStatus.unpaid;
    if (sale.balance > 0.05) return SaleStatus.partial;
    return SaleStatus.completed;
  }

  List<T> _upsert<T>(List<T> items, T value, String Function(T) idOf) {
    final next = [...items];
    final index = next.indexWhere((item) => idOf(item) == idOf(value));
    if (index >= 0) {
      next[index] = value;
    } else {
      next.insert(0, value);
    }
    return next;
  }

  Future<void> _audit(String staffId, String action, String detail) async {
    _snapshot = _snapshot.copyWith(
      auditLog: [
        AuditEntry(
          id: _ids.next(),
          at: DateTime.now(),
          staffId: staffId,
          action: action,
          detail: detail,
        ),
        ..._snapshot.auditLog,
      ].take(200).toList(),
    );
  }
}

double expectedCash(ShopSnapshot snapshot) {
  final open = snapshot.cashSessions.cast<CashSession?>().firstWhere(
        (session) => session?.status == CashSessionStatus.open,
        orElse: () => null,
      );
  if (open == null) return 0;
  var cash = open.openingFloat;
  for (final sale in snapshot.sales) {
    if (sale.status == SaleStatus.refunded) continue;
    for (final payment in sale.payments) {
      if (payment.method == PaymentMethod.cash &&
          !payment.at.isBefore(open.openedAt)) {
        cash += payment.amount;
      }
    }
  }
  for (final expense in snapshot.expenses) {
    if (!expense.at.isBefore(open.openedAt)) {
      cash -= expense.amount;
    }
  }
  return Money.round(cash);
}
