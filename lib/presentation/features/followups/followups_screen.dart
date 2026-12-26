import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/lookups.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/whatsapp.dart';
import '../../../domain/entities/enums.dart';
import '../../../domain/entities/growth.dart';
import '../../providers/app_providers.dart';
import '../../widgets/motion_art.dart';
import '../../widgets/ui_kit.dart';

class FollowUpsScreen extends ConsumerWidget {
  const FollowUpsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopProvider);
    final now = DateTime.now();
    final items = <FollowUpItem>[];

    for (final customer in shop.customers) {
      if (customer.recallDue) {
        items.add(FollowUpItem(
          id: 'recall-${customer.id}',
          customerId: customer.id,
          title: '${customer.name} · eye test recall',
          detail: customer.phone,
          kind: 'Recall',
          phone: customer.phone,
        ));
      }
      if (customer.dateOfBirth != null &&
          customer.dateOfBirth!.month == now.month &&
          customer.dateOfBirth!.day == now.day) {
        items.add(FollowUpItem(
          id: 'bday-${customer.id}',
          customerId: customer.id,
          title: '${customer.name} · birthday',
          detail: 'Send a festive greeting',
          kind: 'Birthday',
          phone: customer.phone,
        ));
      }
    }

    for (final order in shop.orders.where((item) => item.status == LabStatus.ready)) {
      final customer = ShopLookups.customer(shop.customers, order.customerId);
      items.add(FollowUpItem(
        id: 'ready-${order.id}',
        customerId: order.customerId,
        title: '${order.number} ready for pickup',
        detail: customer?.name ?? 'Customer',
        kind: 'Pickup',
        phone: customer?.phone ?? '',
      ));
    }

    for (final rx in shop.prescriptions.where((item) => item.type == PrescriptionType.contactLens)) {
      final customer = ShopLookups.customer(shop.customers, rx.customerId);
      final expiring = rx.expiresAt != null &&
          rx.expiresAt!.isBefore(now.add(const Duration(days: 30)));
      final refillDue = rx.examinedAt.isBefore(now.subtract(const Duration(days: 25)));
      if (customer != null && (expiring || refillDue || rx.isExpired)) {
        items.add(FollowUpItem(
          id: 'cl-${rx.id}',
          customerId: customer.id,
          title: '${customer.name} · contact lens refill',
          detail: rx.isExpired
              ? 'Rx expired'
              : expiring
                  ? 'Rx expires soon'
                  : 'Refill due after last fit',
          kind: 'CL refill',
          phone: customer.phone,
        ));
      }
    }

    for (final product in shop.products.where(
      (item) =>
          item.category == ProductCategory.contactLens &&
          item.expiryDate != null &&
          item.expiryDate!.isBefore(now.add(const Duration(days: 45))),
    )) {
      items.add(FollowUpItem(
        id: 'clexp-${product.id}',
        customerId: '',
        title: '${product.name} expires soon',
        detail: product.expiryDate!.toIso8601String().split('T').first,
        kind: 'CL expiry',
      ));
    }

    for (final sale in shop.sales.where((item) => item.balance > 0 && item.status != SaleStatus.refunded)) {
      final customer = ShopLookups.customer(shop.customers, sale.customerId);
      items.add(FollowUpItem(
        id: 'due-${sale.id}',
        customerId: sale.customerId ?? '',
        title: '${sale.number} payment due',
        detail: Money.format(sale.balance, currency: shop.settings.currency),
        kind: 'Payment',
        phone: customer?.phone ?? '',
        amount: sale.balance,
      ));
    }

    return ListView(
      children: [
        PageHeader(
          title: 'Follow-ups',
          subtitle: 'Recalls, contact lens refills, pickups and payment reminders in one call list.',
          actions: [
            const MotionArt(asset: MotionArt.lens, size: 56),
          ],
        ),
        if (items.isEmpty)
          const EmptyState(
            title: 'All caught up',
            message: 'No recalls, pickups or dues need a call today.',
          )
        else
          for (final item in items)
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                child: Row(
                  children: [
                    StatusChip(label: item.kind, tone: _tone(item.kind)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.title, style: AppTypography.instance.titleSm),
                          const SizedBox(height: 4),
                          Text(item.detail, style: AppTypography.instance.meta),
                        ],
                      ),
                    ),
                    if (item.phone.isNotEmpty)
                      IconButton(
                        tooltip: 'WhatsApp',
                        onPressed: () => WhatsApp.send(
                          phone: item.phone,
                          message: _message(shop.settings.name, item),
                        ),
                        icon: const Icon(Icons.chat_outlined),
                      ),
                    if (item.customerId.isNotEmpty)
                      IconButton(
                        tooltip: 'Open customer',
                        onPressed: () => context.go('/customers/${item.customerId}'),
                        icon: const Icon(Icons.person_outline),
                      ),
                  ],
                ),
              ),
            ),
        const SizedBox(height: 8),
        Text(
          '${items.length} follow-ups waiting',
          style: AppTypography.instance.caption,
        ),
      ],
    );
  }

  Color _tone(String kind) => switch (kind) {
        'Payment' => AppColors.warning,
        'Pickup' => AppColors.success,
        'Birthday' => AppColors.coral,
        'CL refill' || 'CL expiry' => AppColors.lilac,
        _ => AppColors.info,
      };

  String _message(String shopName, FollowUpItem item) {
    return switch (item.kind) {
      'Pickup' => WhatsApp.ready(shopName: shopName, job: item.title, balance: item.detail),
      'Payment' => WhatsApp.paymentDue(shopName: shopName, invoice: item.title, balance: item.detail),
      'Birthday' => 'Happy birthday from $shopName. Visit us for a complimentary frame clean.',
      'CL refill' => 'Hello from $shopName. Your contact lens refill is due. Reply to reserve your pack.',
      _ => WhatsApp.recall(shopName: shopName, name: item.title.split(' · ').first),
    };
  }
}
