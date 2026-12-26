import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/lookups.dart';
import '../../../domain/entities/enums.dart';
import '../../providers/app_providers.dart';
import '../../widgets/ui_kit.dart';

class LabScreen extends ConsumerWidget {
  const LabScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopProvider);
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    final columns = LabStatus.values.where((status) => status != LabStatus.collected);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeader(
          title: 'Lab board',
          subtitle: 'Every prescription order moves from draft to collection.',
        ),
        Expanded(
          child: wide
              ? ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final status in columns)
                      SizedBox(
                        width: 260,
                        child: _Column(status: status),
                      ),
                  ],
                )
              : ListView(
                  children: [
                    for (final order in shop.orders.where((item) => item.status != LabStatus.collected))
                      _JobCard(orderId: order.id),
                  ],
                ),
        ),
      ],
    );
  }
}

class _Column extends ConsumerWidget {
  const _Column({required this.status});
  final LabStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopProvider);
    final jobs = shop.orders.where((order) => order.status == status).toList();
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('${status.label} · ${jobs.length}', style: AppTypography.instance.title),
          ),
          Expanded(
            child: ListView(
              children: [
                for (final job in jobs) _JobCard(orderId: job.id),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _JobCard extends ConsumerWidget {
  const _JobCard({required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopProvider);
    final order = shop.orders.firstWhere((item) => item.id == orderId);
    final name = ShopLookups.customerName(shop.customers, order.customerId, fallback: 'Customer');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(order.number, style: AppTypography.instance.title),
                const Spacer(),
                if (order.isOverdue) const StatusChip(label: 'Overdue', tone: AppColors.danger),
              ],
            ),
            const SizedBox(height: 8),
            Text(name, style: AppTypography.instance.titleSm),
            const SizedBox(height: 4),
            Text(order.labName, style: AppTypography.instance.meta),
            if (order.promisedAt != null) ...[
              const SizedBox(height: 2),
              Text('Due ${Formatters.date(order.promisedAt!)}', style: AppTypography.instance.meta),
            ],
            const SizedBox(height: 8),
            Text(
              'PD ${order.measurements.distancePd} · Ht ${order.measurements.rightHeight}',
              style: AppTypography.instance.body,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                if (order.status.next != null)
                  FilledButton(
                    onPressed: () => _advance(context, ref, order.id, order.status.next),
                    child: Text(order.status == LabStatus.qualityCheck ? 'Pass QC' : 'Advance'),
                  ),
                if (order.status == LabStatus.qualityCheck)
                  OutlinedButton(
                    onPressed: () => _advance(context, ref, order.id, LabStatus.remake),
                    child: const Text('Remake'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _advance(
    BuildContext context,
    WidgetRef ref,
    String orderId,
    LabStatus? to,
  ) async {
    final staff = ref.read(sessionProvider);
    final result = await ref.read(shopRepositoryProvider).advanceLabJob(
          orderId: orderId,
          staffId: staff?.id ?? 'system',
          to: to,
        );
    if (!context.mounted) return;
    await result.fold(
      (failure) => showFailure(context, failure.message),
      (order) async {
        await ref.read(shopProvider.notifier).refresh();
        showSuccess('${order.number} is now ${order.status.label}.', title: 'Lab job updated');
      },
    );
  }
}
