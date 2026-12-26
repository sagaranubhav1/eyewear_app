import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/id_generator.dart';
import '../../../domain/entities/people.dart';
import '../../providers/app_providers.dart';
import '../../widgets/ui_kit.dart';

class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final shop = ref.watch(shopProvider);
    final customers = shop.customers.where((customer) {
      final q = _query.toLowerCase();
      return customer.name.toLowerCase().contains(q) || customer.phone.contains(q);
    }).toList();

    return Column(
      children: [
        PageHeader(
          title: 'Customers',
          subtitle: 'One record for prescriptions, orders, repairs and recalls.',
          actions: [
            FilledButton.icon(
              onPressed: () => _edit(context),
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Add customer'),
            ),
          ],
        ),
        SearchField(hint: 'Search name or phone', onChanged: (value) => setState(() => _query = value)),
        const SizedBox(height: 12),
        Expanded(
          child: customers.isEmpty
              ? const EmptyState(title: 'No customers', message: 'Add a customer to start a record.')
              : ListView.separated(
                  itemCount: customers.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final customer = customers[index];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.sand,
                          child: Text(customer.name.characters.first),
                        ),
                        title: Text(customer.name),
                        subtitle: Text('${customer.phone}${customer.age != null ? ' · ${customer.age} yrs' : ''}'),
                        trailing: customer.recallDue
                            ? const StatusChip(label: 'Recall due', tone: AppColors.warning)
                            : const Icon(Icons.chevron_right),
                        onTap: () => context.go('/customers/${customer.id}'),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _edit(BuildContext context) async {
    final name = TextEditingController();
    final phone = TextEditingController();
    final email = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New customer'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Full name')),
            const SizedBox(height: 8),
            TextField(controller: phone, decoration: const InputDecoration(labelText: 'Phone')),
            const SizedBox(height: 8),
            TextField(controller: email, decoration: const InputDecoration(labelText: 'Email')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (saved != true) return;
    final result = await ref.read(shopRepositoryProvider).saveCustomer(
          Customer(
            id: IdGenerator().next(),
            name: name.text.trim(),
            phone: phone.text.trim(),
            email: email.text.trim(),
            createdAt: DateTime.now(),
          ),
        );
    if (!mounted) return;
    await result.fold(
      (failure) => showFailure(context, failure.message),
      (customer) async {
        await ref.read(shopProvider.notifier).refresh();
        showSuccess('${customer.name} is ready for dispensing.', title: 'Customer saved');
      },
    );
  }
}
