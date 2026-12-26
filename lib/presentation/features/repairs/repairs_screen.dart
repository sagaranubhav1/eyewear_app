import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_typography.dart';

import '../../../core/utils/id_generator.dart';
import '../../../core/utils/money.dart';
import '../../../domain/entities/enums.dart';
import '../../../domain/entities/operations.dart';
import '../../providers/app_providers.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/ui_kit.dart';

class RepairsScreen extends ConsumerWidget {
  const RepairsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopProvider);
    return Column(
      children: [
        PageHeader(
          title: 'Repairs & warranty',
          subtitle: 'Tickets, quotes, workshop status and warranty decisions.',
          actions: [
            FilledButton.icon(
              onPressed: () => _create(context, ref),
              icon: const Icon(Icons.add),
              label: const Text('New repair'),
            ),
          ],
        ),
        Expanded(
          child: ListView(
            children: [
              for (final repair in shop.repairs)
                Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => _advance(context, ref, repair),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${repair.number} · ${_name(shop, repair.customerId)}',
                                  style: AppTypography.instance.titleSm,
                                ),
                              ),
                              Text(
                                Money.format(repair.quote, currency: shop.settings.currency),
                                style: AppTypography.instance.bodyStrong,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(repair.itemDescription, style: AppTypography.instance.body),
                          Text(repair.issue, style: AppTypography.instance.meta),
                          const SizedBox(height: 8),
                          StatusChip(label: repair.status.label),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              const SectionTitle('Warranty claims'),
              for (final claim in shop.warranties)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(claim.reason, style: AppTypography.instance.titleSm),
                        const SizedBox(height: 6),
                        if (claim.status == WarrantyStatus.pending)
                          Wrap(
                            spacing: 8,
                            children: [
                              TextButton(
                                onPressed: () => _decide(ref, claim, WarrantyStatus.approved),
                                child: const Text('Approve'),
                              ),
                              TextButton(
                                onPressed: () => _decide(ref, claim, WarrantyStatus.rejected),
                                child: const Text('Reject'),
                              ),
                            ],
                          )
                        else
                          StatusChip(label: claim.status.name),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  String _name(dynamic shop, String id) {
    for (final customer in shop.customers) {
      if (customer.id == id) return customer.name as String;
    }
    return 'Customer';
  }

  Future<void> _advance(BuildContext context, WidgetRef ref, RepairTicket repair) async {
    const flow = [
      RepairStatus.received,
      RepairStatus.diagnosing,
      RepairStatus.awaitingParts,
      RepairStatus.inRepair,
      RepairStatus.ready,
      RepairStatus.collected,
    ];
    final index = flow.indexOf(repair.status);
    if (index < 0 || index == flow.length - 1) return;
    final result = await ref.read(shopRepositoryProvider).saveRepair(
          repair.copyWith(
            status: flow[index + 1],
            collectedAt: flow[index + 1] == RepairStatus.collected ? DateTime.now() : null,
          ),
        );
    if (!context.mounted) return;
    await result.fold(
      (failure) => showFailure(context, failure.message),
      (_) => ref.read(shopProvider.notifier).refresh(),
    );
  }

  Future<void> _decide(WidgetRef ref, WarrantyClaim claim, WarrantyStatus status) async {
    final staff = ref.read(sessionProvider);
    await ref.read(shopRepositoryProvider).saveWarranty(
          claim.copyWith(status: status, decidedBy: staff?.id),
        );
    await ref.read(shopProvider.notifier).refresh();
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final shop = ref.read(shopProvider);
    String? customerId = shop.customers.isEmpty ? null : shop.customers.first.id;
    final item = TextEditingController();
    final issue = TextEditingController();
    final quote = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('New repair'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppPickerField<String>(
                label: 'Customer',
                value: customerId,
                searchHint: 'Search name or phone',
                options: [
                  for (final customer in shop.customers)
                    SheetOption(
                      value: customer.id,
                      label: customer.name,
                      subtitle: customer.phone,
                      icon: Icons.person_outline,
                      keywords: customer.phone,
                    ),
                ],
                onSelected: (value) => setState(() => customerId = value),
              ),
              const SizedBox(height: 8),
              TextField(controller: item, decoration: const InputDecoration(labelText: 'Item')),
              TextField(controller: issue, decoration: const InputDecoration(labelText: 'Issue')),
              TextField(controller: quote, decoration: const InputDecoration(labelText: 'Quote')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (saved != true || customerId == null) return;
    await ref.read(shopRepositoryProvider).saveRepair(
          RepairTicket(
            id: IdGenerator().next(),
            number: '',
            customerId: customerId!,
            itemDescription: item.text.trim(),
            issue: issue.text.trim(),
            status: RepairStatus.received,
            receivedAt: DateTime.now(),
            quote: double.tryParse(quote.text) ?? 0,
            promisedAt: DateTime.now().add(const Duration(days: 3)),
          ),
        );
    await ref.read(shopProvider.notifier).refresh();
  }
}
