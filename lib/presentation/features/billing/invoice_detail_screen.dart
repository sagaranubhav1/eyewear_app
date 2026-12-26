import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/print/shop_pdf.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/gst.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/lookups.dart';
import '../../../core/utils/money.dart';
import '../../../domain/entities/commerce.dart';
import '../../../domain/entities/enums.dart';
import '../../providers/app_providers.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/ui_kit.dart';

class InvoiceDetailScreen extends ConsumerWidget {
  const InvoiceDetailScreen({super.key, required this.saleId});

  final String saleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopProvider);
    final matches = shop.sales.where((sale) => sale.id == saleId);
    if (matches.isEmpty) {
      return const EmptyState(
        title: 'Invoice missing',
        message: 'This bill is no longer on the sales register.',
        icon: Icons.receipt_long_outlined,
      );
    }
    final sale = matches.first;
    final customer = ShopLookups.customer(shop.customers, sale.customerId);
    final gst = GstMath.forSale(sale);
    final currency = shop.settings.currency;
    final order = shop.orders.where((item) => item.id == sale.orderId || item.saleId == sale.id);

    return ListView(
      children: [
        PageHeader(
          title: sale.number,
          subtitle: '${sale.type.label} · ${Formatters.dateTime(sale.createdAt)}',
          actions: [
            OutlinedButton(
              onPressed: () => context.go('/billing'),
              child: const Text('Back to billing'),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () => ShopPdf.printInvoice(
                settings: shop.settings,
                sale: sale,
                products: shop.products,
                customer: customer,
                staffName: ShopLookups.staffName(shop.staff, sale.staffId),
              ),
              child: const Text('Print'),
            ),
            const SizedBox(width: 8),
            if (sale.balance > 0 && sale.status != SaleStatus.refunded)
              FilledButton(
                onPressed: () => _takePayment(context, ref, sale),
                child: Text('Take ${Money.format(sale.balance, currency: currency)}'),
              ),
          ],
        ),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tax invoice', style: AppTypography.instance.title),
              const SizedBox(height: 8),
              Text(shop.settings.name, style: AppTypography.instance.titleSm),
              const SizedBox(height: 4),
              Text(shop.settings.address, style: AppTypography.instance.meta),
              if (shop.settings.gstin.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text('GSTIN ${shop.settings.gstin}', style: AppTypography.instance.meta),
              ],
              const Divider(height: 24),
              Text(
                customer == null ? 'Walk-in customer' : customer.name,
                style: AppTypography.instance.titleSm,
              ),
              if (customer != null) ...[
                const SizedBox(height: 4),
                Text(customer.phone, style: AppTypography.instance.meta),
              ],
              const SizedBox(height: 8),
              Text(
                'Billed by ${ShopLookups.staffName(shop.staff, sale.staffId)}',
                style: AppTypography.instance.meta,
              ),
              if (order.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text('Lab job ${order.first.number} · ${order.first.status.label}', style: AppTypography.instance.meta),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          child: Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: 560,
                  child: Column(
                    children: [
                      const Row(
                        children: [
                          Expanded(flex: 4, child: Text('Item')),
                          Expanded(child: Text('HSN')),
                          Expanded(child: Text('Qty')),
                          Expanded(child: Text('Amount', textAlign: TextAlign.right)),
                        ],
                      ),
                      const Divider(),
                      for (final line in sale.lines)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 4,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(line.name, style: AppTypography.instance.titleSm),
                                    Text(line.sku, style: AppTypography.instance.caption),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  GstMath.hsnFor(GstMath.categoryFor(shop.products, line.productId)),
                                  style: AppTypography.instance.caption,
                                ),
                              ),
                              Expanded(child: Text('${line.quantity}')),
                              Expanded(
                                child: Text(
                                  Money.format(line.lineTotal, currency: currency),
                                  textAlign: TextAlign.right,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const Divider(),
              _amountRow('Taxable value', gst.taxable, currency),
              _amountRow('CGST', gst.cgst, currency),
              _amountRow('SGST', gst.sgst, currency),
              if (sale.discount > 0) _amountRow('Discount', -sale.discount, currency),
              _amountRow('Invoice total', sale.total, currency, bold: true),
              _amountRow('Paid', sale.paid, currency),
              _amountRow('Balance due', sale.balance, currency, bold: true),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const SectionTitle('Payment history'),
        const SizedBox(height: 8),
        if (sale.payments.isEmpty)
          const SectionCard(child: Text('No payment recorded yet.')),
        for (final payment in sale.payments)
          Card(
            child: ListTile(
              title: Text(payment.method.label),
              subtitle: Text(
                '${Formatters.dateTime(payment.at)} · ${ShopLookups.staffName(shop.staff, payment.staffId)}',
              ),
              trailing: Text(Money.format(payment.amount, currency: currency)),
            ),
          ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            StatusChip(label: sale.status.label, tone: _tone(sale)),
            if (customer != null)
              OutlinedButton(
                onPressed: () => context.go('/customers/${customer.id}'),
                child: const Text('Customer record'),
              ),
            if (customer != null)
              OutlinedButton(
                onPressed: () {
                  final message =
                      'Hello ${customer.name}, invoice ${sale.number} from ${shop.settings.name}: total ${Money.format(sale.total, currency: currency)}, paid ${Money.format(sale.paid, currency: currency)}, balance ${Money.format(sale.balance, currency: currency)}.';
                  launchUrl(Uri.parse('https://wa.me/91${customer.phone}?text=${Uri.encodeComponent(message)}'));
                },
                child: const Text('WhatsApp invoice'),
              ),
            OutlinedButton(
              onPressed: () => ShopPdf.shareInvoice(
                settings: shop.settings,
                sale: sale,
                products: shop.products,
                customer: customer,
                staffName: ShopLookups.staffName(shop.staff, sale.staffId),
              ),
              child: const Text('Share PDF'),
            ),
            if (sale.status != SaleStatus.refunded)
              OutlinedButton(
                onPressed: () => _refund(context, ref, sale),
                child: const Text('Refund invoice'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(shop.settings.receiptFooter, style: AppTypography.instance.caption),
      ],
    );
  }

  Widget _amountRow(String label, double value, String currency, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(label, style: bold ? AppTypography.instance.titleSm : AppTypography.instance.body),
          const Spacer(),
          Text(
            Money.format(value, currency: currency),
            style: bold ? AppTypography.instance.titleSm : AppTypography.instance.bodyStrong,
          ),
        ],
      ),
    );
  }

  Color _tone(Sale sale) {
    return switch (sale.status) {
      SaleStatus.refunded || SaleStatus.cancelled => AppColors.danger,
      SaleStatus.unpaid || SaleStatus.partial => AppColors.warning,
      SaleStatus.completed => AppColors.success,
    };
  }

  Future<void> _takePayment(BuildContext context, WidgetRef ref, Sale sale) async {
    final amount = TextEditingController(text: sale.balance.toStringAsFixed(2));
    var method = PaymentMethod.upi;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('Payment for ${sale.number}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amount,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount'),
              ),
              const SizedBox(height: 8),
              AppPickerField<PaymentMethod>(
                label: 'Payment method',
                value: method,
                options: [
                  for (final item in PaymentMethod.values)
                    SheetOption(value: item, label: item.label, icon: Icons.payments_outlined),
                ],
                onSelected: (value) => setState(() => method = value),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Record payment')),
          ],
        ),
      ),
    );
    if (confirmed != true) return;
    final staff = ref.read(sessionProvider);
    final result = await ref.read(shopRepositoryProvider).takePayment(
          saleId: sale.id,
          payment: Payment(
            id: IdGenerator().next(),
            amount: double.tryParse(amount.text) ?? 0,
            method: method,
            at: DateTime.now(),
            staffId: staff?.id ?? 'system',
          ),
        );
    if (!context.mounted) return;
    await result.fold(
      (failure) => showFailure(context, failure.message),
      (updated) async {
        await ref.read(shopProvider.notifier).refresh();
        showSuccess(
          '${updated.number} now has ${Money.format(updated.balance)} due.',
          title: 'Payment recorded',
        );
      },
    );
  }

  Future<void> _refund(BuildContext context, WidgetRef ref, Sale sale) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Refund ${sale.number}?'),
        content: const Text('The invoice stays on the register as refunded, and tracked items return to stock.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep invoice')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Refund')),
        ],
      ),
    );
    if (confirmed != true) return;
    final staff = ref.read(sessionProvider);
    final result = await ref.read(shopRepositoryProvider).refundSale(
          saleId: sale.id,
          staffId: staff?.id ?? 'system',
        );
    if (!context.mounted) return;
    await result.fold(
      (failure) => showFailure(context, failure.message),
      (_) async {
        await ref.read(shopProvider.notifier).refresh();
        showSuccess('${sale.number} was refunded and stock was restored.', title: 'Invoice refunded');
      },
    );
  }

}
