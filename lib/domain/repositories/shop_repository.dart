import '../../core/error/result.dart';
import '../entities/catalog.dart';
import '../entities/commerce.dart';
import '../entities/enums.dart';
import '../entities/growth.dart';
import '../entities/marketing.dart';
import '../entities/operations.dart';
import '../entities/people.dart';
import '../entities/prescription.dart';
import '../entities/shop_snapshot.dart';

class CheckoutRequest {
  const CheckoutRequest({
    required this.staffId,
    required this.type,
    required this.lines,
    required this.payments,
    this.customerId,
    this.discount = 0,
    this.notes = '',
    this.prescriptionId,
    this.frameProductId,
    this.lensProductId,
    this.coatingProductIds = const [],
    this.labName = 'In-house lab',
    this.measurements = const FittingMeasurements(),
    this.promisedAt,
    this.createLabJob = false,
    this.loyaltyRedeem = 0,
    this.offerCode = '',
  });

  final String staffId;
  final SaleType type;
  final List<SaleLine> lines;
  final List<Payment> payments;
  final String? customerId;
  final double discount;
  final String notes;
  final String? prescriptionId;
  final String? frameProductId;
  final String? lensProductId;
  final List<String> coatingProductIds;
  final String labName;
  final FittingMeasurements measurements;
  final DateTime? promisedAt;
  final bool createLabJob;
  final int loyaltyRedeem;
  final String offerCode;
}

abstract class ShopRepository {
  ShopSnapshot get snapshot;

  Future<void> load();
  Future<void> persist();
  Future<void> resetDemoData();

  Result<StaffMember> authenticate(String staffId, String pin);

  Future<Result<Customer>> saveCustomer(Customer customer);
  Future<Result<Prescription>> savePrescription(Prescription prescription);
  Future<Result<Product>> saveProduct(Product product);
  Future<Result<Supplier>> saveSupplier(Supplier supplier);
  Future<Result<StaffMember>> saveStaff(StaffMember staff);
  Future<Result<ShopSettings>> saveSettings(ShopSettings settings);

  Future<Result<Sale>> checkout(CheckoutRequest request);
  Future<Result<Sale>> takePayment({
    required String saleId,
    required Payment payment,
  });
  Future<Result<Sale>> refundSale({
    required String saleId,
    required String staffId,
  });

  Future<Result<OpticalOrder>> advanceLabJob({
    required String orderId,
    required String staffId,
    LabStatus? to,
    String qcNotes = '',
  });
  Future<Result<OpticalOrder>> collectOrder({
    required String orderId,
    required String staffId,
  });

  Future<Result<RepairTicket>> saveRepair(RepairTicket ticket);
  Future<Result<WarrantyClaim>> saveWarranty(WarrantyClaim claim);
  Future<Result<Appointment>> saveAppointment(Appointment appointment);

  Future<Result<PurchaseOrder>> savePurchaseOrder(PurchaseOrder order);
  Future<Result<PurchaseOrder>> receivePurchaseOrder({
    required String orderId,
    required String staffId,
  });

  Future<Result<Product>> adjustStock({
    required String productId,
    required int delta,
    required String staffId,
    required StockReason reason,
    String note = '',
  });

  Future<Result<CashSession>> openCashSession({
    required String staffId,
    required double openingFloat,
  });
  Future<Result<CashSession>> closeCashSession({
    required String staffId,
    required double countedCash,
    String notes = '',
  });
  Future<Result<Expense>> addExpense(Expense expense);
  Future<Result<HeldBill>> holdBill(HeldBill bill);
  Future<Result<bool>> discardHeldBill(String id);
  Future<Result<Offer>> saveOffer(Offer offer);
  Future<Result<AdCampaign>> saveCampaign(AdCampaign campaign);
  Future<Result<AdLead>> saveLead(AdLead lead);
  Future<Result<ShopSnapshot>> restoreBackup(String rawJson);
}
