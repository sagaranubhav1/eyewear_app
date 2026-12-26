import '../../core/utils/json_converters.dart';
import 'catalog.dart';
import 'commerce.dart';
import 'growth.dart';
import 'marketing.dart';
import 'operations.dart';
import 'people.dart';
import 'prescription.dart';

class ShopSnapshot {
  const ShopSnapshot({
    required this.settings,
    required this.staff,
    required this.customers,
    required this.prescriptions,
    required this.products,
    required this.suppliers,
    required this.sales,
    required this.orders,
    required this.repairs,
    required this.warranties,
    required this.appointments,
    required this.purchaseOrders,
    required this.stockMovements,
    required this.expenses,
    required this.cashSessions,
    required this.auditLog,
    this.offers = const [],
    this.heldBills = const [],
    this.loyaltyLog = const [],
    this.campaigns = const [],
    this.adLeads = const [],
    this.saleSequence = 1000,
    this.orderSequence = 2000,
    this.repairSequence = 3000,
    this.purchaseSequence = 4000,
  });

  final ShopSettings settings;
  final List<StaffMember> staff;
  final List<Customer> customers;
  final List<Prescription> prescriptions;
  final List<Product> products;
  final List<Supplier> suppliers;
  final List<Sale> sales;
  final List<OpticalOrder> orders;
  final List<RepairTicket> repairs;
  final List<WarrantyClaim> warranties;
  final List<Appointment> appointments;
  final List<PurchaseOrder> purchaseOrders;
  final List<StockMovement> stockMovements;
  final List<Expense> expenses;
  final List<CashSession> cashSessions;
  final List<AuditEntry> auditLog;
  final List<Offer> offers;
  final List<HeldBill> heldBills;
  final List<LoyaltyEntry> loyaltyLog;
  final List<AdCampaign> campaigns;
  final List<AdLead> adLeads;
  final int saleSequence;
  final int orderSequence;
  final int repairSequence;
  final int purchaseSequence;

  ShopSnapshot copyWith({
    ShopSettings? settings,
    List<StaffMember>? staff,
    List<Customer>? customers,
    List<Prescription>? prescriptions,
    List<Product>? products,
    List<Supplier>? suppliers,
    List<Sale>? sales,
    List<OpticalOrder>? orders,
    List<RepairTicket>? repairs,
    List<WarrantyClaim>? warranties,
    List<Appointment>? appointments,
    List<PurchaseOrder>? purchaseOrders,
    List<StockMovement>? stockMovements,
    List<Expense>? expenses,
    List<CashSession>? cashSessions,
    List<AuditEntry>? auditLog,
    List<Offer>? offers,
    List<HeldBill>? heldBills,
    List<LoyaltyEntry>? loyaltyLog,
    List<AdCampaign>? campaigns,
    List<AdLead>? adLeads,
    int? saleSequence,
    int? orderSequence,
    int? repairSequence,
    int? purchaseSequence,
  }) {
    return ShopSnapshot(
      settings: settings ?? this.settings,
      staff: staff ?? this.staff,
      customers: customers ?? this.customers,
      prescriptions: prescriptions ?? this.prescriptions,
      products: products ?? this.products,
      suppliers: suppliers ?? this.suppliers,
      sales: sales ?? this.sales,
      orders: orders ?? this.orders,
      repairs: repairs ?? this.repairs,
      warranties: warranties ?? this.warranties,
      appointments: appointments ?? this.appointments,
      purchaseOrders: purchaseOrders ?? this.purchaseOrders,
      stockMovements: stockMovements ?? this.stockMovements,
      expenses: expenses ?? this.expenses,
      cashSessions: cashSessions ?? this.cashSessions,
      auditLog: auditLog ?? this.auditLog,
      offers: offers ?? this.offers,
      heldBills: heldBills ?? this.heldBills,
      loyaltyLog: loyaltyLog ?? this.loyaltyLog,
      campaigns: campaigns ?? this.campaigns,
      adLeads: adLeads ?? this.adLeads,
      saleSequence: saleSequence ?? this.saleSequence,
      orderSequence: orderSequence ?? this.orderSequence,
      repairSequence: repairSequence ?? this.repairSequence,
      purchaseSequence: purchaseSequence ?? this.purchaseSequence,
    );
  }

  Map<String, dynamic> toJson() => {
        'settings': settings.toJson(),
        'staff': staff.map((e) => e.toJson()).toList(),
        'customers': customers.map((e) => e.toJson()).toList(),
        'prescriptions': prescriptions.map((e) => e.toJson()).toList(),
        'products': products.map((e) => e.toJson()).toList(),
        'suppliers': suppliers.map((e) => e.toJson()).toList(),
        'sales': sales.map((e) => e.toJson()).toList(),
        'orders': orders.map((e) => e.toJson()).toList(),
        'repairs': repairs.map((e) => e.toJson()).toList(),
        'warranties': warranties.map((e) => e.toJson()).toList(),
        'appointments': appointments.map((e) => e.toJson()).toList(),
        'purchaseOrders': purchaseOrders.map((e) => e.toJson()).toList(),
        'stockMovements': stockMovements.map((e) => e.toJson()).toList(),
        'expenses': expenses.map((e) => e.toJson()).toList(),
        'cashSessions': cashSessions.map((e) => e.toJson()).toList(),
        'auditLog': auditLog.map((e) => e.toJson()).toList(),
        'offers': offers.map((e) => e.toJson()).toList(),
        'heldBills': heldBills.map((e) => e.toJson()).toList(),
        'loyaltyLog': loyaltyLog.map((e) => e.toJson()).toList(),
        'campaigns': campaigns.map((e) => e.toJson()).toList(),
        'adLeads': adLeads.map((e) => e.toJson()).toList(),
        'saleSequence': saleSequence,
        'orderSequence': orderSequence,
        'repairSequence': repairSequence,
        'purchaseSequence': purchaseSequence,
      };

  factory ShopSnapshot.fromJson(Map<String, dynamic> json) => ShopSnapshot(
        settings: ShopSettings.fromJson(
          Map<String, dynamic>.from(json['settings'] as Map? ?? {}),
        ),
        staff: asMapList(json['staff']).map(StaffMember.fromJson).toList(),
        customers: asMapList(json['customers']).map(Customer.fromJson).toList(),
        prescriptions:
            asMapList(json['prescriptions']).map(Prescription.fromJson).toList(),
        products: asMapList(json['products']).map(Product.fromJson).toList(),
        suppliers: asMapList(json['suppliers']).map(Supplier.fromJson).toList(),
        sales: asMapList(json['sales']).map(Sale.fromJson).toList(),
        orders: asMapList(json['orders']).map(OpticalOrder.fromJson).toList(),
        repairs: asMapList(json['repairs']).map(RepairTicket.fromJson).toList(),
        warranties:
            asMapList(json['warranties']).map(WarrantyClaim.fromJson).toList(),
        appointments:
            asMapList(json['appointments']).map(Appointment.fromJson).toList(),
        purchaseOrders: asMapList(json['purchaseOrders'])
            .map(PurchaseOrder.fromJson)
            .toList(),
        stockMovements: asMapList(json['stockMovements'])
            .map(StockMovement.fromJson)
            .toList(),
        expenses: asMapList(json['expenses']).map(Expense.fromJson).toList(),
        cashSessions:
            asMapList(json['cashSessions']).map(CashSession.fromJson).toList(),
        auditLog: asMapList(json['auditLog']).map(AuditEntry.fromJson).toList(),
        offers: asMapList(json['offers']).map(Offer.fromJson).toList(),
        heldBills: asMapList(json['heldBills']).map(HeldBill.fromJson).toList(),
        loyaltyLog: asMapList(json['loyaltyLog']).map(LoyaltyEntry.fromJson).toList(),
        campaigns: asMapList(json['campaigns']).map(AdCampaign.fromJson).toList(),
        adLeads: asMapList(json['adLeads']).map(AdLead.fromJson).toList(),
        saleSequence: asInt(json['saleSequence'], 1000),
        orderSequence: asInt(json['orderSequence'], 2000),
        repairSequence: asInt(json['repairSequence'], 3000),
        purchaseSequence: asInt(json['purchaseSequence'], 4000),
      );
}
