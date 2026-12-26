import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/money.dart';
import '../../../data/repositories/shop_repository_impl.dart';
import '../../../domain/entities/enums.dart';
import '../../../domain/entities/operations.dart';
import '../../providers/app_providers.dart';
import '../../widgets/ui_kit.dart';

class CashScreen extends ConsumerWidget {
  const CashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopProvider);
    final open = shop.cashSessions.where((session) => session.status == CashSessionStatus.open);
    final session = open.isEmpty ? null : open.first;
    final expected = expectedCash(shop);
    final cashSales = shop.sales
        .expand((sale) => sale.payments)
        .where((payment) => payment.method == PaymentMethod.cash)
        .fold<double>(0, (sum, payment) => sum + payment.amount);

    return ListView(
      children: [
        PageHeader(
          title: 'Cash & expenses',
          subtitle: 'Open the drawer, record spend, close with a counted total.',
          actions: [
            if (session == null)
              FilledButton(
                onPressed: () => _open(context, ref),
                child: const Text('Open drawer'),
              )
            else
              FilledButton(
                onPressed: () => _close(context, ref),
                child: const Text('Close drawer'),
              ),
          ],
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: constraints.maxWidth > 700 ? 240 : constraints.maxWidth,
                  child: StatCard(
                    label: 'Drawer',
                    value: session == null ? 'Closed' : 'Open',
                    hint: session == null ? 'Start the day' : 'Opened ${Formatters.time(session.openedAt)}',
                  ),
                ),
                SizedBox(
                  width: constraints.maxWidth > 700 ? 240 : constraints.maxWidth,
                  child: StatCard(
                    label: 'Expected cash',
                    value: Money.format(expected, currency: shop.settings.currency),
                    hint: 'Float + cash sales − expenses',
                  ),
                ),
                SizedBox(
                  width: constraints.maxWidth > 700 ? 240 : constraints.maxWidth,
                  child: StatCard(
                    label: 'Cash taken',
                    value: Money.format(cashSales, currency: shop.settings.currency),
                    hint: 'All recorded cash payments',
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const SectionTitle('Expenses'),
            const Spacer(),
            TextButton(onPressed: () => _expense(context, ref), child: const Text('Add expense')),
          ],
        ),
        for (final expense in shop.expenses)
          Card(
            child: ListTile(
              title: Text(expense.category),
              subtitle: Text('${expense.note} · ${Formatters.date(expense.at)}'),
              trailing: Text(Money.format(expense.amount, currency: shop.settings.currency)),
            ),
          ),
      ],
    );
  }

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final staff = ref.read(sessionProvider);
    final result = await ref.read(shopRepositoryProvider).openCashSession(
          staffId: staff?.id ?? 'system',
          openingFloat: 5000,
        );
    if (!context.mounted) return;
    await result.fold(
      (failure) => showFailure(context, failure.message),
      (_) => ref.read(shopProvider.notifier).refresh(),
    );
  }

  Future<void> _close(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final counted = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Count the drawer'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Counted cash'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, double.tryParse(controller.text) ?? 0),
            child: const Text('Close'),
          ),
        ],
      ),
    );
    if (counted == null) return;
    final staff = ref.read(sessionProvider);
    final result = await ref.read(shopRepositoryProvider).closeCashSession(
          staffId: staff?.id ?? 'system',
          countedCash: counted,
        );
    if (!context.mounted) return;
    await result.fold(
      (failure) => showFailure(context, failure.message),
      (_) => ref.read(shopProvider.notifier).refresh(),
    );
  }

  Future<void> _expense(BuildContext context, WidgetRef ref) async {
    final category = TextEditingController(text: 'Utilities');
    final amount = TextEditingController();
    final note = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add expense'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: category, decoration: const InputDecoration(labelText: 'Category')),
            TextField(controller: amount, decoration: const InputDecoration(labelText: 'Amount')),
            TextField(controller: note, decoration: const InputDecoration(labelText: 'Note')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (saved != true) return;
    final staff = ref.read(sessionProvider);
    await ref.read(shopRepositoryProvider).addExpense(
          Expense(
            id: IdGenerator().next(),
            category: category.text.trim(),
            amount: double.tryParse(amount.text) ?? 0,
            at: DateTime.now(),
            staffId: staff?.id ?? 'system',
            note: note.text.trim(),
          ),
        );
    await ref.read(shopProvider.notifier).refresh();
  }
}
