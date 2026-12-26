import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/lookups.dart';
import '../../../core/utils/money.dart';
import '../../../domain/entities/commerce.dart';
import '../../../domain/entities/enums.dart';
import '../../providers/app_providers.dart';
import '../../widgets/ui_kit.dart';

class CollectionsScreen extends ConsumerWidget {
  const CollectionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopProvider);
    final openSales = shop.sales.where((sale) => sale.balance > 0 && sale.status != SaleStatus.refunded);
    final readyOrders = shop.orders.where((order) => order.status == LabStatus.ready);

    return ListView(
      children: [
        const PageHeader(
          title: 'Collections',
          subtitle: 'Take the balance, then hand over the finished job.',
        ),
        const SectionTitle('Ready for pickup'),
        const SizedBox(height: 8),
        if (readyOrders.isEmpty)
          const SectionCard(child: Text('Nothing is waiting on the collection shelf.', style: TextStyle(color: AppColors.muted))),
        for (final order in readyOrders)
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${order.number} · ${ShopLookups.customerName(shop.customers, order.customerId)}',
                    style: AppTypography.instance.titleSm,
                  ),
                  const SizedBox(height: 4),
                  Text(order.labName),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton(
                      onPressed: () => _collect(context, ref, order.id, order.saleId),
                      child: const Text('Collect'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 20),
        const SectionTitle('Outstanding balances'),
        const SizedBox(height: 8),
        for (final sale in openSales)
          Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => context.go('/billing/${sale.id}'),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${sale.number} · ${ShopLookups.customerName(shop.customers, sale.customerId)}',
                      style: AppTypography.instance.titleSm,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Paid ${Money.format(sale.paid, currency: shop.settings.currency)} of ${Money.format(sale.total, currency: shop.settings.currency)}',
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton(
                        onPressed: () => _pay(context, ref, sale),
                        child: Text('Take ${Money.format(sale.balance, currency: shop.settings.currency)}'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _pay(BuildContext context, WidgetRef ref, Sale sale) async {
    final staff = ref.read(sessionProvider);
    final result = await ref.read(shopRepositoryProvider).takePayment(
          saleId: sale.id,
          payment: Payment(
            id: IdGenerator().next(),
            amount: sale.balance,
            method: PaymentMethod.upi,
            at: DateTime.now(),
            staffId: staff?.id ?? 'system',
          ),
        );
    if (!context.mounted) return;
    await result.fold(
      (failure) => showFailure(context, failure.message),
      (_) async {
        await ref.read(shopProvider.notifier).refresh();
        showSuccess('Balance collected for ${sale.number}.', title: 'Payment received');
      },
    );
  }

  Future<void> _collect(
    BuildContext context,
    WidgetRef ref,
    String orderId,
    String saleId,
  ) async {
    final shop = ref.read(shopProvider);
    final sale = shop.sales.where((item) => item.id == saleId);
    if (sale.isNotEmpty && sale.first.balance > 0) {
      await _pay(context, ref, sale.first);
    }
    final staff = ref.read(sessionProvider);
    final result = await ref.read(shopRepositoryProvider).collectOrder(
          orderId: orderId,
          staffId: staff?.id ?? 'system',
        );
    if (!context.mounted) return;
    await result.fold(
      (failure) => showFailure(context, failure.message),
      (_) async {
        await ref.read(shopProvider.notifier).refresh();
        showSuccess('The order was handed over.', title: 'Collected');
      },
    );
  }
}
