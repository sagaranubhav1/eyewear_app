import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_typography.dart';
import '../../../core/utils/id_generator.dart';
import '../../../domain/entities/growth.dart';
import '../../providers/app_providers.dart';
import '../../widgets/ui_kit.dart';

class OffersScreen extends ConsumerWidget {
  const OffersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopProvider);
    return ListView(
      children: [
        PageHeader(
          title: 'Offers & loyalty',
          subtitle: 'Coupon codes for the counter, plus the points customers already hold.',
          actions: [
            FilledButton.icon(
              onPressed: () => _add(context, ref),
              icon: const Icon(Icons.add),
              label: const Text('New offer'),
            ),
          ],
        ),
        const SectionTitle('Live offers'),
        const SizedBox(height: 8),
        if (shop.offers.isEmpty)
          const EmptyState(title: 'No offers yet', message: 'Create a coupon staff can apply at checkout.'),
        for (final offer in shop.offers)
          Card(
            child: ListTile(
              title: Text('${offer.code} · ${offer.title}'),
              subtitle: Text('${offer.percentOff.toStringAsFixed(0)}% off'),
              trailing: StatusChip(label: offer.active ? 'Active' : 'Paused'),
            ),
          ),
        const SizedBox(height: 16),
        const SectionTitle('Loyalty balances'),
        const SizedBox(height: 8),
        for (final customer in shop.customers.where((item) => item.loyaltyPoints > 0))
          ListTile(
            title: Text(customer.name),
            subtitle: Text(customer.phone),
            trailing: Text('${customer.loyaltyPoints} pts', style: AppTypography.instance.titleSm),
          ),
      ],
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final code = TextEditingController();
    final title = TextEditingController();
    final percent = TextEditingController(text: '10');
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New offer'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: code, decoration: const InputDecoration(labelText: 'Code')),
            const SizedBox(height: 8),
            TextField(controller: title, decoration: const InputDecoration(labelText: 'Title')),
            const SizedBox(height: 8),
            TextField(
              controller: percent,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Percent off'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (saved != true) return;
    final result = await ref.read(shopRepositoryProvider).saveOffer(
          Offer(
            id: IdGenerator().next(),
            code: code.text.trim().toUpperCase(),
            title: title.text.trim(),
            percentOff: double.tryParse(percent.text) ?? 0,
          ),
        );
    await result.fold(
      (failure) async => showFailure(context, failure.message),
      (_) async {
        await ref.read(shopProvider.notifier).refresh();
        showSuccess('Offer saved');
      },
    );
  }
}
