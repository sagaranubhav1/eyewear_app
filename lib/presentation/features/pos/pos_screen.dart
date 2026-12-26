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
import '../../../domain/entities/shop_snapshot.dart';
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
  final _lab = TextEditingController(text: 'In-house lab');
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
  VoidCallback? _sheetTick;
  bool _ticketOpen = false;

  @override
  void dispose() {
    _search.dispose();
    _offer.dispose();
    _lab.dispose();
    super.dispose();
  }

  void _touch() {
    setState(() {});
    _sheetTick?.call();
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
    final totals = _totals(shop);
    final wide = MediaQuery.sizeOf(context).width >= 980;
    final catalog = _catalog(
      products: products,
      taxRate: taxRate,
      currency: shop.settings.currency,
      wide: wide,
    );

    if (!wide) {
      return SizedBox.expand(
        child: Column(
          children: [
            Expanded(child: ClipRect(child: catalog)),
            const SizedBox(height: 10),
            _CartBar(
              itemCount: _cart.fold<int>(0, (sum, line) => sum + line.quantity),
              total: Money.format(totals.total, currency: shop.settings.currency),
              customer: _customer?.name ?? 'Walk-in',
              mode: _mode == SaleType.prescriptionOrder ? 'Rx order' : 'Counter sale',
              onOpen: _openTicket,
            ),
          ],
        ),
      );
    }

    return SizedBox.expand(
      child: Row(
        children: [
          Expanded(flex: 3, child: catalog),
          const SizedBox(width: 16),
          SizedBox(width: 360, child: _ticketPanel(inSheet: false)),
        ],
      ),
    );
  }

  Widget _catalog({
    required List<Product> products,
    required double taxRate,
    required String currency,
    required bool wide,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: 'Point of sale',
          subtitle: wide
              ? 'Counter sales and prescription orders share one ticket.'
              : 'Add items, then open the ticket to checkout.',
        ),
        SegmentedButton<SaleType>(
          segments: const [
            ButtonSegment(value: SaleType.overTheCounter, label: Text('Counter sale')),
            ButtonSegment(value: SaleType.prescriptionOrder, label: Text('Rx order')),
          ],
          selected: {_mode},
          onSelectionChanged: (value) {
            _mode = value.first;
            _touch();
          },
        ),
        const SizedBox(height: 12),
        SearchField(
          hint: 'Scan barcode or search SKU, frame, lens',
          controller: _search,
          onChanged: (value) {
            _query = value;
            _touch();
          },
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              FilterChip(
                label: const Text('All'),
                selected: _category == null,
                onSelected: (_) {
                  _category = null;
                  _touch();
                },
              ),
              const SizedBox(width: 8),
              for (final category in ProductCategory.values) ...[
                FilterChip(
                  label: Text(category.label),
                  selected: _category == category,
                  onSelected: (_) {
                    _category = category;
                    _touch();
                  },
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: products.isEmpty
              ? const EmptyState(
                  title: 'No products',
                  message: 'Try another category or search.',
                  icon: Icons.search_off,
                )
              : wide
                  ? GridView.builder(
                      padding: const EdgeInsets.only(bottom: 12),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        childAspectRatio: 1.05,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                      itemCount: products.length,
                      itemBuilder: (context, index) {
                        final product = products[index];
                        return _ProductCard(
                          product: product,
                          currency: currency,
                          onTap: () => _add(product, taxRate),
                        );
                      },
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 8),
                      itemCount: products.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final product = products[index];
                        return _ProductTile(
                          product: product,
                          currency: currency,
                          onTap: () => _add(product, taxRate),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Widget _ticketPanel({required bool inSheet}) {
    final shop = ref.watch(shopProvider);
    final totals = _totals(shop);
    final body = ListView(
      padding: inSheet ? const EdgeInsets.fromLTRB(20, 8, 20, 28) : EdgeInsets.zero,
      children: [
        if (!inSheet) ...[
          const SectionTitle('Ticket'),
          const SizedBox(height: 8),
        ],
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
            _customer = id == null ? null : shop.customers.firstWhere((item) => item.id == id);
            _prescription = null;
            _touch();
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
          const SizedBox(height: 4),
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
              _prescription = shop.prescriptions.firstWhere((item) => item.id == id);
              _measurements = FittingMeasurements(
                distancePd: _prescription!.binocularPd,
                rightPd: _prescription!.right.pd,
                leftPd: _prescription!.left.pd,
                rightHeight: _prescription!.right.height,
                leftHeight: _prescription!.left.height,
              );
              _touch();
            },
          ),
          const SizedBox(height: 8),
          TextField(
            decoration: const InputDecoration(labelText: 'Lab'),
            controller: _lab,
            onChanged: (value) => _labName = value,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: _measurements.distancePd == 0 ? '' : '${_measurements.distancePd}',
                  decoration: const InputDecoration(labelText: 'PD'),
                  keyboardType: TextInputType.number,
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
                  keyboardType: TextInputType.number,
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
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('Tap a product to add it.', style: AppTypography.instance.bodyMuted),
          ),
        for (final line in _cart)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(line.name, style: AppTypography.instance.titleSm),
                      const SizedBox(height: 2),
                      Text(
                        Money.format(line.unitPrice, currency: shop.settings.currency),
                        style: AppTypography.instance.caption,
                      ),
                    ],
                  ),
                ),
                _QtyStepper(
                  quantity: line.quantity,
                  onChanged: (quantity) => _setQuantity(line, quantity),
                ),
              ],
            ),
          ),
        const Divider(),
        _totalRow('Subtotal', Money.format(totals.subtotal, currency: shop.settings.currency)),
        _totalRow('Tax', Money.format(totals.tax, currency: shop.settings.currency)),
        TextFormField(
          initialValue: _discount == 0 ? '' : '$_discount',
          decoration: const InputDecoration(labelText: 'Discount'),
          keyboardType: TextInputType.number,
          onChanged: (value) {
            _discount = double.tryParse(value) ?? 0;
            _touch();
          },
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _offer,
          decoration: const InputDecoration(labelText: 'Offer code', hintText: 'FIRSTPAIR'),
          onChanged: (value) {
            _offerCode = value;
            _touch();
          },
        ),
        if (totals.offerDiscount > 0)
          _totalRow('Offer', '- ${Money.format(totals.offerDiscount, currency: shop.settings.currency)}'),
        if (_customer != null) ...[
          const SizedBox(height: 8),
          TextFormField(
            decoration: InputDecoration(
              labelText: 'Redeem points',
              hintText: '${_customer!.loyaltyPoints} available',
            ),
            keyboardType: TextInputType.number,
            onChanged: (value) {
              _loyaltyRedeem = int.tryParse(value) ?? 0;
              _touch();
            },
          ),
        ],
        const SizedBox(height: 8),
        _totalRow('Total', Money.format(totals.total, currency: shop.settings.currency), bold: true),
        const SizedBox(height: 8),
        AppPickerField<PaymentMethod>(
          label: 'Payment method',
          value: _method,
          options: [
            for (final method in PaymentMethod.values)
              SheetOption(value: method, label: method.label, icon: Icons.payments_outlined),
          ],
          onSelected: (value) {
            _method = value;
            _touch();
          },
        ),
        const SizedBox(height: 8),
        TextFormField(
          decoration: InputDecoration(
            labelText: _mode == SaleType.prescriptionOrder ? 'Deposit / payment' : 'Amount paid',
            hintText: totals.total.toStringAsFixed(0),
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
          onSelected: (value) {
            _splitMethod = value;
            _touch();
          },
        ),
        const SizedBox(height: 8),
        TextFormField(
          decoration: const InputDecoration(labelText: 'Split amount', hintText: '0'),
          keyboardType: TextInputType.number,
          onChanged: (value) => _splitAmount = double.tryParse(value) ?? 0,
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () => _checkout(totals.total),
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
    );

    if (inSheet) return body;
    return SectionCard(child: body);
  }

  Future<void> _openTicket() async {
    _ticketOpen = true;
    await showAppSheet<void>(
      context: context,
      maxHeightFactor: 0.94,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            _sheetTick = () {
              if (context.mounted) setSheetState(() {});
            };
            return AppSheetScaffold(
              title: 'Ticket',
              subtitle: '${_customer?.name ?? 'Walk-in'} · ${_mode == SaleType.prescriptionOrder ? 'Rx order' : 'Counter sale'}',
              child: _ticketPanel(inSheet: true),
            );
          },
        );
      },
    );
    _ticketOpen = false;
    _sheetTick = null;
  }

  Future<void> _closeTicketIfOpen() async {
    if (!_ticketOpen || !mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    _ticketOpen = false;
    _sheetTick = null;
  }

  _TicketTotals _totals(ShopSnapshot shop) {
    final subtotal = _cart.fold<double>(0, (sum, line) => sum + line.lineNet);
    final tax = _cart.fold<double>(0, (sum, line) => sum + line.lineTax);
    final offer = shop.offers.where(
      (item) => item.active && item.code.toLowerCase() == _offerCode.trim().toLowerCase(),
    );
    final offerDiscount = offer.isEmpty ? 0.0 : offer.first.discountFor(subtotal);
    final loyaltyDiscount = _loyaltyRedeem.toDouble();
    final total = Money.round(subtotal + tax - _discount - offerDiscount - loyaltyDiscount);
    return _TicketTotals(
      subtotal: subtotal,
      tax: tax,
      offerDiscount: offerDiscount,
      total: total,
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
    _touch();
  }

  void _setQuantity(SaleLine line, int quantity) {
    final index = _cart.indexWhere((item) => item.productId == line.productId);
    if (index < 0) return;
    if (quantity <= 0) {
      _cart.removeAt(index);
    } else {
      _cart[index] = SaleLine(
        productId: line.productId,
        name: line.name,
        sku: line.sku,
        quantity: quantity,
        unitPrice: line.unitPrice,
        taxRate: line.taxRate,
      );
    }
    _touch();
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
        await _closeTicketIfOpen();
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
        await _closeTicketIfOpen();
        if (!mounted) return;
        setState(_cart.clear);
        showSuccess('Bill parked. Serve the next customer.');
      },
    );
  }

  Future<void> _resumeBill(HeldBill held) async {
    final shop = ref.read(shopProvider);
    _cart
      ..clear()
      ..addAll(held.lines);
    _discount = held.discount;
    _customer = ShopLookups.customer(shop.customers, held.customerId);
    _touch();
    await ref.read(shopRepositoryProvider).discardHeldBill(held.id);
    await ref.read(shopProvider.notifier).refresh();
  }
}

class _TicketTotals {
  const _TicketTotals({
    required this.subtotal,
    required this.tax,
    required this.offerDiscount,
    required this.total,
  });

  final double subtotal;
  final double tax;
  final double offerDiscount;
  final double total;
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.currency,
    required this.onTap,
  });

  final Product product;
  final String currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(product.category.label, style: AppTypography.instance.caption),
              const SizedBox(height: 4),
              Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.instance.titleSm,
              ),
              const Spacer(),
              Text(product.sku, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTypography.instance.caption),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      Money.format(product.price, currency: currency),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.instance.bodyStrong,
                    ),
                  ),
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
  }
}

class _ProductTile extends StatelessWidget {
  const _ProductTile({
    required this.product,
    required this.currency,
    required this.onTap,
  });

  final Product product;
  final String currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.category.label, style: AppTypography.instance.caption),
                    const SizedBox(height: 4),
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.instance.titleSm,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${product.sku} · ${product.tracksStock ? '${product.stock} left' : 'Service'}',
                      style: AppTypography.instance.caption.copyWith(
                        color: product.isLowStock ? AppColors.danger : AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                Money.format(product.price, currency: currency),
                style: AppTypography.instance.bodyStrong,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CartBar extends StatelessWidget {
  const _CartBar({
    required this.itemCount,
    required this.total,
    required this.customer,
    required this.mode,
    required this.onOpen,
  });

  final int itemCount;
  final String total;
  final String customer;
  final String mode;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.ink,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.shopping_bag_outlined, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      itemCount == 0 ? 'Open ticket' : '$itemCount item${itemCount == 1 ? '' : 's'}',
                      style: AppTypography.instance.titleSm.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$customer · $mode',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.instance.caption.copyWith(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(total, style: AppTypography.instance.title.copyWith(color: Colors.white)),
              const SizedBox(width: 8),
              const Icon(Icons.keyboard_arrow_up_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

class _QtyStepper extends StatelessWidget {
  const _QtyStepper({required this.quantity, required this.onChanged});

  final int quantity;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: () => onChanged(quantity - 1),
          icon: const Icon(Icons.remove_circle_outline),
        ),
        Text('$quantity', style: AppTypography.instance.bodyStrong),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: () => onChanged(quantity + 1),
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}
