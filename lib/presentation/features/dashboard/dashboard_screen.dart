import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/lookups.dart';
import '../../../core/utils/money.dart';
import '../../../domain/entities/enums.dart';
import '../../providers/app_providers.dart';
import '../../widgets/motion_art.dart';
import '../../widgets/ui_kit.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopProvider);
    final staff = ref.watch(sessionProvider);
    final now = DateTime.now();
    final todaySales = shop.sales.where((sale) =>
        sale.createdAt.year == now.year &&
        sale.createdAt.month == now.month &&
        sale.createdAt.day == now.day &&
        sale.status != SaleStatus.refunded);
    final revenue = todaySales.fold<double>(0, (sum, sale) => sum + sale.paid);
    final pendingOrders = shop.orders
        .where((order) => order.status != LabStatus.collected)
        .length;
    final ready = shop.orders.where((order) => order.status == LabStatus.ready).length;
    final lowStock = shop.products.where((product) => product.isLowStock && product.tracksStock).length;
    final dueCollections = shop.sales.where((sale) => sale.balance > 0).length;
    final todaysAppointments = shop.appointments.where((item) =>
        item.startsAt.year == now.year &&
        item.startsAt.month == now.month &&
        item.startsAt.day == now.day);
    final recalls = shop.customers.where((customer) => customer.recallDue).toList();
    final currency = shop.settings.currency;

    return ListView(
      children: [
        SectionCard(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final stacked = constraints.maxWidth < 520;
              final copy = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Counter is live', style: AppTypography.instance.title),
                  Text(
                    '$ready jobs ready · $dueCollections balances due · ${recalls.length} recalls',
                    style: AppTypography.instance.bodyMuted,
                  ),
                ],
              );
              final action = FilledButton(
                onPressed: () => context.go('/follow-ups'),
                child: const Text('Follow-ups'),
              );
              if (stacked) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const MotionArt(asset: MotionArt.bag, size: 72),
                        const SizedBox(width: 12),
                        Expanded(child: copy),
                      ],
                    ),
                    const SizedBox(height: 12),
                    action,
                  ],
                );
              }
              return Row(
                children: [
                  const MotionArt(asset: MotionArt.bag, size: 72),
                  const SizedBox(width: 12),
                  Expanded(child: copy),
                  action,
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        PageHeader(
          title: 'Good ${_greeting()}, ${staff?.name.split(' ').first ?? 'there'}',
          subtitle: '${shop.settings.branchName} · ${Formatters.day(now)}',
          actions: [
            if (staff?.role.canSeeFinance ?? false)
              OutlinedButton(
                onPressed: () => context.go('/billing'),
                child: const Text('Sales ledger'),
              ),
            if ((staff?.role.canDispense ?? false) || (staff?.role.canExamine ?? false)) ...[
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () => context.go('/face-size'),
                child: const Text('Face size'),
              ),
            ],
            if (staff?.role.canDispense ?? false) ...[
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () => context.go('/pos'),
                icon: const Icon(Icons.add),
                label: const Text('New sale'),
              ),
            ],
          ],
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final cardWidth = width > 1100
                ? (width - 36) / 4
                : width > 700
                    ? (width - 12) / 2
                    : width;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                if (staff?.role.canSeeFinance ?? false)
                  SizedBox(
                    width: cardWidth,
                    child: StatCard(
                      label: 'Collected today',
                      value: Money.format(revenue, currency: currency),
                      hint: '${todaySales.length} tickets',
                      icon: Icons.payments_outlined,
                    ),
                  ),
                SizedBox(
                  width: cardWidth,
                  child: StatCard(
                    label: 'Open lab jobs',
                    value: '$pendingOrders',
                    hint: '$ready ready for collection',
                    icon: Icons.science_outlined,
                    tone: AppColors.info,
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: StatCard(
                    label: 'Balances due',
                    value: '$dueCollections',
                    hint: 'Deposits waiting on pickup',
                    icon: Icons.account_balance_wallet_outlined,
                    tone: AppColors.warning,
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: StatCard(
                    label: 'Low stock',
                    value: '$lowStock',
                    hint: 'At or below reorder point',
                    icon: Icons.warning_amber_outlined,
                    tone: AppColors.danger,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final stacked = constraints.maxWidth < 980;
            final left = SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionTitle('Today’s clinic'),
                  const SizedBox(height: 8),
                  if (todaysAppointments.isEmpty)
                    Text('No appointments booked today.', style: AppTypography.instance.bodyMuted),
                  for (final appointment in todaysAppointments)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(ShopLookups.customerName(shop.customers, appointment.customerId)),
                      subtitle: Text('${appointment.type.label} · ${Formatters.time(appointment.startsAt)}'),
                      trailing: StatusChip(label: appointment.status.name),
                    ),
                ],
              ),
            );
            final right = SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionTitle('Needs attention'),
                  const SizedBox(height: 8),
                  for (final order in shop.orders.where((item) => item.isOverdue || item.status == LabStatus.ready))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${order.number} · ${ShopLookups.customerName(shop.customers, order.customerId)}'),
                      subtitle: Text(order.status.label),
                      trailing: StatusChip(
                        label: order.isOverdue ? 'Overdue' : 'Ready',
                        tone: order.isOverdue ? AppColors.danger : AppColors.success,
                      ),
                      onTap: () => context.go('/lab'),
                    ),
                  for (final customer in recalls)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${customer.name} recall due'),
                      subtitle: Text(customer.phone),
                      trailing: const StatusChip(label: 'Recall', tone: AppColors.warning),
                      onTap: () => context.go('/customers/${customer.id}'),
                    ),
                ],
              ),
            );
            if (stacked) {
              return Column(children: [left, const SizedBox(height: 12), right]);
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: left),
                const SizedBox(width: 12),
                Expanded(child: right),
              ],
            );
          },
        ),
      ],
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'morning';
    if (hour < 17) return 'afternoon';
    return 'evening';
  }
}
