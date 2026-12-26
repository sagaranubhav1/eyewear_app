import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/lookups.dart';
import '../../../core/utils/money.dart';
import '../../../domain/entities/enums.dart';
import '../../providers/app_providers.dart';
import '../../widgets/ui_kit.dart';

class PurchasingScreen extends ConsumerWidget {
  const PurchasingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopProvider);
    return ListView(
      children: [
        const PageHeader(
          title: 'Purchasing',
          subtitle: 'Suppliers, purchase orders and goods receipt.',
        ),
        const SectionTitle('Suppliers'),
        const SizedBox(height: 8),
        for (final supplier in shop.suppliers)
          Card(
            child: ListTile(
              title: Text(supplier.name),
              subtitle: Text('${supplier.phone} · ${supplier.email}'),
            ),
          ),
        const SizedBox(height: 16),
        const SectionTitle('Purchase orders'),
        const SizedBox(height: 8),
        for (final order in shop.purchaseOrders)
          Card(
            child: ListTile(
              title: Text('${order.number} · ${ShopLookups.supplierName(shop.suppliers, order.supplierId)}'),
              subtitle: Text('${order.lines.length} lines · ${Money.format(order.total, currency: shop.settings.currency)}'),
              trailing: order.status == PurchaseStatus.received
                  ? const StatusChip(label: 'Received')
                  : FilledButton(
                      onPressed: () async {
                        final staff = ref.read(sessionProvider);
                        final result = await ref.read(shopRepositoryProvider).receivePurchaseOrder(
                              orderId: order.id,
                              staffId: staff?.id ?? 'system',
                            );
                        if (!context.mounted) return;
                        await result.fold(
                          (failure) => showFailure(context, failure.message),
                          (received) async {
                            await ref.read(shopProvider.notifier).refresh();
                            showSuccess('${received.number} was received into stock.', title: 'Goods received');
                          },
                        );
                      },
                      child: const Text('Receive'),
                    ),
            ),
          ),
      ],
    );
  }
}
