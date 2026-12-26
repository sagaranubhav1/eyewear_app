import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/lookups.dart';
import '../../../core/utils/money.dart';
import '../../../domain/entities/catalog.dart';
import '../../../domain/entities/commerce.dart';
import '../../../domain/entities/enums.dart';
import '../../../domain/entities/growth.dart';
import '../../../domain/entities/people.dart';
import '../../../domain/entities/prescription.dart';
import '../../../domain/repositories/shop_repository.dart';
import '../../providers/app_providers.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/ui_kit.dart';

class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key});

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  final _search = TextEditingController();
  final _offer = TextEditingController();
  final _ids = IdGenerator();
  SaleType _mode = SaleType.overTheCounter;
  String _query = '';
  ProductCategory? _category;
  Customer? _customer;
  Prescription? _prescription;
  final List<SaleLine> _cart = [];
  Product? _frame;
  Product? _lens;
  final Set<String> _coatings = {};
  double _discount = 0;
  PaymentMethod _method = PaymentMethod.upi;
  PaymentMethod _splitMethod = PaymentMethod.cash;
  double _payAmount = 0;
  double _splitAmount = 0;
  String _offerCode = '';
  int _loyaltyRedeem = 0;
  String _labName = 'In-house lab';
  FittingMeasurements _measurements = const FittingMeasurements();

  @override
  void dispose() {
    _search.dispose();
    _offer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shop = ref.watch(shopProvider);
    final products = shop.products.where((product) {
      if (!product.active) return false;
      if (_category != null && product.category != _category) return false;
      if (_prescription != null &&
          (product.category == ProductCategory.lens ||
              product.category == ProductCategory.contactLens)) {
        final rightOk = product.matchesPower(_prescription!.right.sphere);
        final leftOk = product.matchesPower(_prescription!.left.sphere);
        if (!rightOk && !leftOk) return false;
      }
      final q = _query.toLowerCase();
      if (q.isEmpty) return true;
      return product.name.toLowerCase().contains(q) ||
          product.sku.toLowerCase().contains(q) ||
          product.barcode.contains(q);
    }).toList();

    final taxRate = shop.settings.taxRate;
    final subtotal = _cart.fold<double>(0, (sum, line) => sum + line.lineNet);
    final tax = _cart.fold<double>(0, (sum, line) => sum + line.lineTax);
    final offer = shop.offers.where(
      (item) => item.active && item.code.toLowerCase() == _offerCode.trim().toLowerCase(),
    );
    final offerDiscount = offer.isEmpty ? 0.0 : offer.first.discountFor(subtotal);
    final loyaltyDiscount = _loyaltyRedeem.toDouble();
    final total = Money.round(subtotal + tax - _discount - offerDiscount - loyaltyDiscount);
    final wide = MediaQuery.sizeOf(context).width >= 980;

    final catalog = Column(
      children: [
        PageHeader(
          title: 'Point of sale',
          subtitle: 'Counter sales and prescription orders share one ticket.',
        ),
        SegmentedButton<SaleType>(
          segments: const [
            ButtonSegment(value: SaleType.overTheCounter, label: Text('Counter sale')),
            ButtonSegment(value: SaleType.prescriptionOrder, label: Text('Rx order')),
          ],
          selected: {_mode},
          onSelectionChanged: (value) => setState(() => _mode = value.first),
        ),
        const SizedBox(height: 12),
        SearchField(
          hint: 'Scan barcode or search SKU, frame, lens',
          controller: _search,
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilterChip(
                label: const Text('All'),
                selected: _category == null,
                onSelected: (_) => setState(() => _category = null),
              ),
              const SizedBox(width: 8),
              for (final category in ProductCategory.values) ...[
                FilterChip(
                  label: Text(category.label),
                  selected: _category == category,
                  onSelected: (_) => setState(() => _category = category),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: GridView.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: wide ? 3 : 2,
              childAspectRatio: 1.35,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final product = products[index];
              return Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _add(product, taxRate),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(product.category.label, style: AppTypography.instance.caption),
                        const SizedBox(height: 6),
                        Text(product.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTypography.instance.titleSm),
                        const Spacer(),
                        Text(product.sku, style: AppTypography.instance.caption),
                        Row(
                          children: [
                            Text(Money.format(product.price, currency: shop.settings.currency), style: AppTypography.instance.bodyStrong),
                            const Spacer(),
                            Text(
                              product.tracksStock ? '${product.stock} left' : 'Service',
                              style: AppTypography.instance.caption.copyWith(
                                color: product.isLowStock ? AppColors.danger : AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );

    final ticket = SectionCard(
      child: ListView(
        children: [
          const SectionTitle('Ticket'),
          const SizedBox(height: 8),
          AppPickerField<String?>(
            label: 'Customer',
            value: _customer?.id,
            hint: 'Walk-in',
            searchHint: 'Search name or phone',
            options: [
              const SheetOption<String?>(value: null, label: 'Walk-in', icon: Icons.person_outline),
              for (final customer in shop.customers)
                SheetOption<String?>(
                  value: customer.id,
                  label: customer.name,
                  subtitle: customer.phone,
                  icon: Icons.person_outline,
                  keywords: customer.phone,
                ),
            ],
            onSelected: (id) {
              setState(() {
                _customer = id == null
                    ? null
                    : shop.customers.firstWhere((item) => item.id == id);
                _prescription = null;
              });
            },
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => context.go(
                _customer == null ? '/face-size' : '/face-size?customerId=${_customer!.id}',
              ),
              icon: const Icon(Icons.face_retouching_natural),
              label: Text(
                _customer?.hasFaceScan == true
                    ? 'Face size · ${_customer!.frameSize}'
                    : 'Scan face size',
              ),
            ),
          ),
          if (_mode == SaleType.prescriptionOrder) ...[
            const SizedBox(height: 8),
            AppPickerField<String>(
              label: 'Prescription',
              value: _prescription?.id,
              hint: 'Select prescription',
              options: [
                for (final rx in shop.prescriptions.where((item) => item.customerId == _customer?.id))
                  SheetOption<String>(
                    value: rx.id,
                    label: '${rx.type.name} · ${rx.right.compact}',
                    icon: Icons.visibility_outlined,
                  ),
              ],
              onSelected: (id) {
                setState(() {
                  _prescription = shop.prescriptions.firstWhere((item) => item.id == id);
                  _measurements = FittingMeasurements(
                    distancePd: _prescription!.binocularPd,
                    rightPd: _prescription!.right.pd,
                    leftPd: _prescription!.left.pd,
                    rightHeight: _prescription!.right.height,
                    leftHeight: _prescription!.left.height,
                  );
                });
              },
            ),
            const SizedBox(height: 8),
            TextField(
              decoration: const InputDecoration(labelText: 'Lab'),
              controller: TextEditingController(text: _labName),
              onChanged: (value) => _labName = value,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    initialValue: _measurements.distancePd == 0 ? '' : '${_measurements.distancePd}',
                    decoration: const InputDecoration(labelText: 'PD'),
                    onChanged: (value) => _measurements = FittingMeasurements(
                      distancePd: double.tryParse(value) ?? 0,
                      rightPd: _measurements.rightPd,
                      leftPd: _measurements.leftPd,
                      rightHeight: _measurements.rightHeight,
                      leftHeight: _measurements.leftHeight,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    initialValue: _measurements.rightHeight == 0 ? '' : '${_measurements.rightHeight}',
                    decoration: const InputDecoration(labelText: 'Height'),
                    onChanged: (value) => _measurements = FittingMeasurements(
                      distancePd: _measurements.distancePd,
                      rightPd: _measurements.rightPd,
                      leftPd: _measurements.leftPd,
                      rightHeight: double.tryParse(value) ?? 0,
                      leftHeight: double.tryParse(value) ?? 0,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const Divider(height: 24),
          if (_cart.isEmpty)
            Text('Tap a product to add it.', style: AppTypography.instance.bodyMuted),
          for (final line in _cart)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(line.name),
              subtitle: Text('${line.quantity} × ${Money.format(line.unitPrice, currency: shop.settings.currency)}'),
              trailing: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => setState(() => _cart.remove(line)),
              ),
            ),
          const Divider(),
          _totalRow('Subtotal', Money.format(subtotal, currency: shop.settings.currency)),
          _totalRow('Tax', Money.format(tax, currency: shop.settings.currency)),
          TextFormField(
            initialValue: _discount == 0 ? '' : '$_discount',
            decoration: const InputDecoration(labelText: 'Discount'),
            keyboardType: TextInputType.number,
            onChanged: (value) => setState(() => _discount = double.tryParse(value) ?? 0),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _offer,
            decoration: const InputDecoration(labelText: 'Offer code', hintText: 'FIRSTPAIR'),
            onChanged: (value) => setState(() => _offerCode = value),
          ),
          if (offerDiscount > 0)
            _totalRow('Offer', '- ${Money.format(offerDiscount, currency: shop.settings.currency)}'),
          if (_customer != null) ...[
            const SizedBox(height: 8),
            TextFormField(
              decoration: InputDecoration(
                labelText: 'Redeem points',
                hintText: '${_customer!.loyaltyPoints} available',
              ),
              keyboardType: TextInputType.number,
              onChanged: (value) => setState(() => _loyaltyRedeem = int.tryParse(value) ?? 0),
            ),
          ],
          const SizedBox(height: 8),
          _totalRow('Total', Money.format(total, currency: shop.settings.currency), bold: true),
          const SizedBox(height: 8),
          AppPickerField<PaymentMethod>(
            label: 'Payment method',
            value: _method,
            options: [
              for (final method in PaymentMethod.values)
                SheetOption(value: method, label: method.label, icon: Icons.payments_outlined),
            ],
            onSelected: (value) => setState(() => _method = value),
          ),
          const SizedBox(height: 8),
          TextFormField(
            decoration: InputDecoration(
              labelText: _mode == SaleType.prescriptionOrder ? 'Deposit / payment' : 'Amount paid',
              hintText: total.toStringAsFixed(0),
            ),
            keyboardType: TextInputType.number,
            onChanged: (value) => _payAmount = double.tryParse(value) ?? 0,
          ),
          const SizedBox(height: 8),
          AppPickerField<PaymentMethod>(
            label: 'Split method',
            value: _splitMethod,
            options: [
              for (final method in PaymentMethod.values)
                SheetOption(value: method, label: method.label, icon: Icons.payments_outlined),
            ],
            onSelected: (value) => setState(() => _splitMethod = value),
          ),
          const SizedBox(height: 8),
          TextFormField(
            decoration: const InputDecoration(labelText: 'Split amount', hintText: '0'),
            keyboardType: TextInputType.number,
            onChanged: (value) => _splitAmount = double.tryParse(value) ?? 0,
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => _checkout(total),
            child: const Text('Complete ticket'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _holdBill,
            child: const Text('Hold bill'),
          ),
          if (shop.heldBills.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final held in shop.heldBills.take(3))
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Held ${held.lines.length} items'),
                trailing: TextButton(
                  onPressed: () => _resumeBill(held),
                  child: const Text('Resume'),
                ),
              ),
          ],
        ],
      ),
    );

    if (!wide) {
      return Column(
        children: [
          Expanded(child: catalog),
          const SizedBox(height: 8),
          SizedBox(height: 280, child: ticket),
        ],
      );
    }

    return Row(
      children: [
        Expanded(flex: 3, child: catalog),
        const SizedBox(width: 16),
        SizedBox(width: 360, child: ticket),
      ],
    );
  }

  Widget _totalRow(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(label, style: bold ? AppTypography.instance.title : AppTypography.instance.body),
          const Spacer(),
          Text(value, style: bold ? AppTypography.instance.title : AppTypography.instance.bodyStrong),
        ],
      ),
    );
  }

  void _add(Product product, double taxRate) {
    setState(() {
      if (product.category == ProductCategory.frame ||
          product.category == ProductCategory.sunglasses) {
        _frame = product;
      }
      if (product.category == ProductCategory.lens) {
        _lens = product;
      }
      if (product.category == ProductCategory.coating) {
        _coatings.add(product.id);
      }
      final existing = _cart.indexWhere((line) => line.productId == product.id);
      if (existing >= 0) {
        final line = _cart[existing];
        _cart[existing] = SaleLine(
          productId: line.productId,
          name: line.name,
          sku: line.sku,
          quantity: line.quantity + 1,
          unitPrice: line.unitPrice,
          taxRate: line.taxRate,
        );
      } else {
        _cart.add(
          SaleLine(
            productId: product.id,
            name: product.name,
            sku: product.sku,
            quantity: 1,
            unitPrice: product.price,
            taxRate: taxRate,
          ),
        );
      }
    });
  }

  Future<void> _showReceipt(Sale sale) async {
    final shop = ref.read(shopProvider);
    final customer = shop.customers.where((item) => item.id == sale.customerId);
    final phone = customer.isEmpty ? '' : customer.first.phone;
    final message =
        'Hello, thank you for visiting ${shop.settings.name}. ${sale.number}: total ${Money.format(sale.total, currency: shop.settings.currency)}, paid ${Money.format(sale.paid, currency: shop.settings.currency)}, balance ${Money.format(sale.balance, currency: shop.settings.currency)}.';
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Receipt ${sale.number}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final line in sale.lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('${line.quantity} × ${line.name}', style: AppTypography.instance.body),
              ),
            const SizedBox(height: 8),
            Text('Total ${Money.format(sale.total, currency: shop.settings.currency)}', style: AppTypography.instance.bodyStrong),
            const SizedBox(height: 4),
            Text('Paid ${Money.format(sale.paid, currency: shop.settings.currency)}', style: AppTypography.instance.body),
            const SizedBox(height: 4),
            Text('Balance ${Money.format(sale.balance, currency: shop.settings.currency)}', style: AppTypography.instance.bodyStrong),
            const SizedBox(height: 8),
            Text(shop.settings.receiptFooter, style: AppTypography.instance.caption),
          ],
        ),
        actions: [
          if (phone.isNotEmpty)
            TextButton(
              onPressed: () {
                launchUrl(Uri.parse(
                  'https://wa.me/91$phone?text=${Uri.encodeComponent(message)}',
                ));
              },
              child: const Text('WhatsApp'),
            ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.go('/billing/${sale.id}');
            },
            child: const Text('Open invoice'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Future<void> _checkout(double total) async {
    final staff = ref.read(sessionProvider);
    if (staff == null) return;
    if (_cart.isEmpty) {
      await showFailure(context, 'Add at least one item.');
      return;
    }
    final amount = _payAmount == 0 && _mode == SaleType.overTheCounter
        ? Money.round(total - _splitAmount)
        : _payAmount;
    final payments = <Payment>[
      if (amount > 0)
        Payment(
          id: _ids.next(),
          amount: amount,
          method: _method,
          at: DateTime.now(),
          staffId: staff.id,
        ),
      if (_splitAmount > 0)
        Payment(
          id: _ids.next(),
          amount: _splitAmount,
          method: _splitMethod,
          at: DateTime.now(),
          staffId: staff.id,
        ),
    ];
    final result = await ref.read(shopRepositoryProvider).checkout(
          CheckoutRequest(
            staffId: staff.id,
            type: _mode,
            lines: [..._cart],
            customerId: _customer?.id,
            discount: _discount,
            prescriptionId: _prescription?.id,
            frameProductId: _frame?.id,
            lensProductId: _lens?.id,
            coatingProductIds: _coatings.toList(),
            labName: _labName,
            measurements: _measurements,
            promisedAt: DateTime.now().add(const Duration(days: 5)),
            createLabJob: _mode == SaleType.prescriptionOrder,
            loyaltyRedeem: _loyaltyRedeem,
            offerCode: _offerCode,
            payments: payments,
          ),
        );
    if (!mounted) return;
    await result.fold(
      (failure) => showFailure(context, failure.message),
      (sale) async {
        await ref.read(shopProvider.notifier).refresh();
        if (!mounted) return;
        setState(() {
          _cart.clear();
          _coatings.clear();
          _frame = null;
          _lens = null;
          _discount = 0;
          _payAmount = 0;
          _splitAmount = 0;
          _offerCode = '';
          _offer.clear();
          _loyaltyRedeem = 0;
        });
        showSuccess('${sale.number} saved. Balance ${Money.format(sale.balance)}.', title: 'Ticket completed');
        await _showReceipt(sale);
      },
    );
  }

  Future<void> _holdBill() async {
    final staff = ref.read(sessionProvider);
    if (staff == null) return;
    final result = await ref.read(shopRepositoryProvider).holdBill(
          HeldBill(
            id: _ids.next(),
            createdAt: DateTime.now(),
            staffId: staff.id,
            lines: [..._cart],
            customerId: _customer?.id,
            discount: _discount,
          ),
        );
    await result.fold(
      (failure) async => showFailure(context, failure.message),
      (_) async {
        await ref.read(shopProvider.notifier).refresh();
        if (!mounted) return;
        setState(_cart.clear);
        showSuccess('Bill parked. Serve the next customer.');
      },
    );
  }

  Future<void> _resumeBill(HeldBill held) async {
    final shop = ref.read(shopProvider);
    setState(() {
      _cart
        ..clear()
        ..addAll(held.lines);
      _discount = held.discount;
      _customer = ShopLookups.customer(shop.customers, held.customerId);
    });
    await ref.read(shopRepositoryProvider).discardHeldBill(held.id);
    await ref.read(shopProvider.notifier).refresh();
  }
}
