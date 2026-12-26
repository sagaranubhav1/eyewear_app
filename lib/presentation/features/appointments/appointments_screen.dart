import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/utils/id_generator.dart';
import '../../../domain/entities/enums.dart';
import '../../../domain/entities/operations.dart';
import '../../providers/app_providers.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/ui_kit.dart';

class AppointmentsScreen extends ConsumerWidget {
  const AppointmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopProvider);
    final items = [...shop.appointments]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    final now = DateTime.now();
    final walkIns = items.where((item) =>
        item.type == AppointmentType.walkIn &&
        item.startsAt.year == now.year &&
        item.startsAt.month == now.month &&
        item.startsAt.day == now.day &&
        item.status != AppointmentStatus.completed &&
        item.status != AppointmentStatus.cancelled);
    return Column(
      children: [
        PageHeader(
          title: 'Appointments',
          subtitle: 'Exams, fittings, collections and walk-ins on one diary.',
          actions: [
            FilledButton.icon(
              onPressed: () => _book(context, ref),
              icon: const Icon(Icons.add),
              label: const Text('Book'),
            ),
          ],
        ),
        if (walkIns.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionTitle('Walk-in queue'),
                  for (final item in walkIns)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(_customer(shop, item.customerId)),
                      subtitle: Text(item.status.name),
                      trailing: StatusChip(label: 'Walk-in'),
                    ),
                ],
              ),
            ),
          ),
        Expanded(
          child: ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final appointment = items[index];
              return Card(
                child: ListTile(
                  title: Text(_customer(shop, appointment.customerId)),
                  subtitle: Text(
                    '${appointment.type.label} · ${Formatters.dateTime(appointment.startsAt)} · ${appointment.durationMinutes} min',
                  ),
                  trailing: StatusChip(label: appointment.status.name),
                  onTap: () => _advance(ref, appointment),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  String _customer(dynamic shop, String id) {
    for (final customer in shop.customers) {
      if (customer.id == id) return customer.name as String;
    }
    return 'Walk-in';
  }

  Future<void> _advance(WidgetRef ref, Appointment appointment) async {
    const flow = [
      AppointmentStatus.scheduled,
      AppointmentStatus.confirmed,
      AppointmentStatus.checkedIn,
      AppointmentStatus.inProgress,
      AppointmentStatus.completed,
    ];
    final index = flow.indexOf(appointment.status);
    if (index < 0 || index == flow.length - 1) return;
    await ref.read(shopRepositoryProvider).saveAppointment(
          appointment.copyWith(status: flow[index + 1]),
        );
    await ref.read(shopProvider.notifier).refresh();
  }

  Future<void> _book(BuildContext context, WidgetRef ref) async {
    final shop = ref.read(shopProvider);
    if (shop.customers.isEmpty) return;
    String customerId = shop.customers.first.id;
    var type = AppointmentType.eyeExam;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Book appointment'),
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
              AppPickerField<AppointmentType>(
                label: 'Visit type',
                value: type,
                options: [
                  for (final item in AppointmentType.values)
                    SheetOption(value: item, label: item.label, icon: Icons.event_outlined),
                ],
                onSelected: (value) => setState(() => type = value),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Book')),
          ],
        ),
      ),
    );
    if (saved != true) return;
    await ref.read(shopRepositoryProvider).saveAppointment(
          Appointment(
            id: IdGenerator().next(),
            customerId: customerId,
            staffId: ref.read(sessionProvider)?.id,
            type: type,
            startsAt: DateTime.now().add(const Duration(hours: 2)),
            status: AppointmentStatus.scheduled,
          ),
        );
    await ref.read(shopProvider.notifier).refresh();
  }
}
