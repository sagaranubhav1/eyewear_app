import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/gst.dart';
import '../../../core/utils/lookups.dart';
import '../../../core/utils/money.dart';
import '../../../domain/entities/commerce.dart';
import '../../../domain/entities/enums.dart';
import '../../providers/app_providers.dart';
import '../../widgets/ui_kit.dart';

enum BillingTab { invoices, sales, outstanding, refunds }

class BillingScreen extends ConsumerStatefulWidget {
  const BillingScreen({super.key});

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  BillingTab _tab = BillingTab.invoices;
  SalesPeriod _period = SalesPeriod.month;
  SaleType? _type;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final shop = ref.watch(shopProvider);
    final now = DateTime.now();
    final currency = shop.settings.currency;
    final periodSales = shop.sales.where((sale) => _period.contains(sale.createdAt, now)).toList();
    final live = periodSales.where((sale) => sale.status != SaleStatus.refunded);
    final billed = live.fold<double>(0, (sum, sale) => sum + sale.total);
    final collected = live.fold<double>(0, (sum, sale) => sum + sale.paid);
    final outstanding = live.fold<double>(0, (sum, sale) => sum + sale.balance);
    final refunded = periodSales
        .where((sale) => sale.status == SaleStatus.refunded)
        .fold<double>(0, (sum, sale) => sum + sale.total);

    final visible = periodSales.where((sale) {
      if (_type != null && sale.type != _type) return false;
      if (_tab == BillingTab.outstanding && (sale.balance <= 0 || sale.status == SaleStatus.refunded)) {
        return false;
      }
      if (_tab == BillingTab.refunds && sale.status != SaleStatus.refunded) return false;
      final q = _query.toLowerCase();
      if (q.isEmpty) return true;
      final customer = ShopLookups.customerName(shop.customers, sale.customerId).toLowerCase();
      return sale.number.toLowerCase().contains(q) || customer.contains(q);
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return ListView(
      children: [
        PageHeader(
          title: 'Billing & sales',
          subtitle: 'Invoices, deposits, balances and the sales register in one ledger.',
          actions: [
            FilledButton.icon(
              onPressed: () => context.go('/pos'),
              icon: const Icon(Icons.add),
              label: const Text('New bill'),
            ),
          ],
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final cardWidth = width > 1100
                ? (width - 36) / 4
                : (width - 12) / 2;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: cardWidth,
                  child: StatCard(
                    label: 'Billed',
                    value: Money.format(billed, currency: currency),
                    hint: '${live.length} invoices · ${_period.label}',
                    icon: Icons.receipt_long_outlined,
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: StatCard(
                    label: 'Collected',
                    value: Money.format(collected, currency: currency),
                    hint: 'Cash, UPI, card and other receipts',
                    icon: Icons.payments_outlined,
                    tone: AppColors.success,
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: StatCard(
                    label: 'Outstanding',
                    value: Money.format(outstanding, currency: currency),
                    hint: 'Deposits still due on invoices',
                    icon: Icons.account_balance_wallet_outlined,
                    tone: AppColors.warning,
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: StatCard(
                    label: 'Refunds',
                    value: Money.format(refunded, currency: currency),
                    hint: 'Voided bills returned to stock',
                    icon: Icons.undo_outlined,
                    tone: AppColors.danger,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        SearchField(
          hint: 'Search invoice number or customer',
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final tab in BillingTab.values) ...[
                FilterChip(
                  label: Text(switch (tab) {
                    BillingTab.invoices => 'Invoices',
                    BillingTab.sales => 'Sales register',
                    BillingTab.outstanding => 'Outstanding',
                    BillingTab.refunds => 'Refunds',
                  }),
                  selected: _tab == tab,
                  onSelected: (_) => setState(() => _tab = tab),
                ),
                const SizedBox(width: 8),
              ],
              for (final period in SalesPeriod.values) ...[
                FilterChip(
                  label: Text(period.label),
                  selected: _period == period,
                  onSelected: (_) => setState(() => _period = period),
                ),
                const SizedBox(width: 8),
              ],
              FilterChip(
                label: const Text('Counter'),
                selected: _type == SaleType.overTheCounter,
                onSelected: (_) => setState(() {
                  _type = _type == SaleType.overTheCounter ? null : SaleType.overTheCounter;
                }),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Rx orders'),
                selected: _type == SaleType.prescriptionOrder,
                onSelected: (_) => setState(() {
                  _type = _type == SaleType.prescriptionOrder ? null : SaleType.prescriptionOrder;
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_tab == BillingTab.sales) _PaymentMix(sales: live.toList(), currency: currency),
        if (_tab == BillingTab.sales) const SizedBox(height: 12),
        if (visible.isEmpty)
          const EmptyState(
            title: 'No invoices in this view',
            message: 'Create a bill from POS, or widen the date and status filters.',
            icon: Icons.receipt_long_outlined,
          )
        else
          for (final sale in visible) ...[
            _InvoiceTile(sale: sale, currency: currency),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}

class _InvoiceTile extends ConsumerWidget {
  const _InvoiceTile({required this.sale, required this.currency});

  final Sale sale;
  final String currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopProvider);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.go('/billing/${sale.id}'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      '${sale.number} · ${ShopLookups.customerName(shop.customers, sale.customerId)}',
                      style: AppTypography.instance.titleSm,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(Money.format(sale.total, currency: currency), style: AppTypography.instance.bodyStrong),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${sale.type.label} · ${Formatters.dateTime(sale.createdAt)} · ${ShopLookups.staffName(shop.staff, sale.staffId)}',
                style: AppTypography.instance.meta,
              ),
              const SizedBox(height: 8),
              StatusChip(
                label: sale.balance > 0 && sale.status != SaleStatus.refunded
                    ? 'Due ${Money.format(sale.balance, currency: currency)}'
                    : sale.status.label,
                tone: _tone(sale),
              ),
            ],
          ),
        ),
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
}

class _PaymentMix extends StatelessWidget {
  const _PaymentMix({required this.sales, required this.currency});

  final List<Sale> sales;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final totals = <PaymentMethod, double>{};
    for (final sale in sales) {
      for (final payment in sale.payments) {
        totals[payment.method] = (totals[payment.method] ?? 0) + payment.amount;
      }
    }
    if (totals.isEmpty) {
      return const SizedBox.shrink();
    }
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('Payment mix'),
          const SizedBox(height: 8),
          for (final entry in totals.entries)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(entry.key.label),
              trailing: Text(Money.format(entry.value, currency: currency)),
            ),
        ],
      ),
    );
  }
}
