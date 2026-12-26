import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/optical_math.dart';
import '../../../domain/entities/enums.dart';

import '../../../domain/entities/prescription.dart';
import '../../providers/app_providers.dart';
import '../../widgets/ui_kit.dart';

class CustomerDetailScreen extends ConsumerWidget {
  const CustomerDetailScreen({super.key, required this.customerId});

  final String customerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopProvider);
    final matches = shop.customers.where((item) => item.id == customerId);
    if (matches.isEmpty) {
      return const EmptyState(title: 'Customer missing', message: 'This record is no longer available.');
    }
    final customer = matches.first;
    final prescriptions = shop.prescriptions.where((item) => item.customerId == customerId).toList()
      ..sort((a, b) => b.examinedAt.compareTo(a.examinedAt));
    final orders = shop.orders.where((item) => item.customerId == customerId);
    final repairs = shop.repairs.where((item) => item.customerId == customerId);
    final sales = shop.sales.where((item) => item.customerId == customerId);

    return ListView(
      children: [
        PageHeader(
          title: customer.name,
          subtitle: '${customer.phone}${customer.email.isEmpty ? '' : ' · ${customer.email}'}',
          actions: [
            OutlinedButton.icon(
              onPressed: () => launchUrl(Uri.parse('tel:${customer.phone}')),
              icon: const Icon(Icons.call_outlined),
              label: const Text('Call'),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () => context.go('/face-size?customerId=${customer.id}'),
              icon: const Icon(Icons.face_retouching_natural),
              label: const Text('Face size'),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () => _addRx(context, ref),
              icon: const Icon(Icons.visibility_outlined),
              label: const Text('New Rx'),
            ),
          ],
        ),
        SectionCard(
          child: Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              Text(customer.address.isEmpty ? 'No address' : customer.address, style: AppTypography.instance.body),
              if (customer.age != null) Text('${customer.age} years', style: AppTypography.instance.body),
              if (customer.recallAt != null) Text('Recall ${Formatters.date(customer.recallAt!)}', style: AppTypography.instance.body),
              Text('${customer.loyaltyPoints} loyalty points', style: AppTypography.instance.bodyStrong),
              if (customer.hasFaceScan)
                Text(
                  '${customer.frameSize} · ${customer.faceWidthMm.toStringAsFixed(0)} mm · PD ${customer.scannedPd.toStringAsFixed(1)}',
                  style: AppTypography.instance.bodyStrong,
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const SectionTitle('Prescriptions'),
        const SizedBox(height: 8),
        if (prescriptions.isEmpty)
          SectionCard(child: Text('No prescriptions yet.', style: AppTypography.instance.bodyMuted)),
        for (final rx in prescriptions) _RxCard(prescription: rx),
        const SizedBox(height: 16),
        const SectionTitle('Ledger'),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Outstanding ${Money.format(sales.fold<double>(0, (sum, sale) => sum + sale.balance), currency: shop.settings.currency)}',
                style: AppTypography.instance.titleSm,
              ),
              const SizedBox(height: 8),
              for (final sale in sales)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(sale.number),
                  subtitle: Text(
                    'Billed ${Money.format(sale.total, currency: shop.settings.currency)} · Paid ${Money.format(sale.paid, currency: shop.settings.currency)}',
                  ),
                  trailing: Text(
                    sale.balance > 0 ? 'Due' : 'Clear',
                    style: AppTypography.instance.bodyStrong.copyWith(
                      color: sale.balance > 0 ? AppColors.warning : AppColors.success,
                    ),
                  ),
                  onTap: () => context.go('/billing/${sale.id}'),
                ),
              for (final entry in shop.loyaltyLog.where((item) => item.customerId == customerId).take(6))
                Text('${entry.points > 0 ? '+' : ''}${entry.points} · ${entry.reason}', style: AppTypography.instance.caption),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const SectionTitle('Orders & sales'),
        for (final order in orders)
          ListTile(
            title: Text(order.number),
            subtitle: Text(order.status.label),
            trailing: StatusChip(label: order.status.label),
          ),
        for (final sale in sales)
          ListTile(
            title: Text(sale.number),
            subtitle: Text(Formatters.dateTime(sale.createdAt)),
            trailing: Text(
              sale.balance > 0 ? 'Due' : sale.status.label,
              style: AppTypography.instance.bodyStrong,
            ),
            onTap: () => context.go('/billing/${sale.id}'),
          ),
        const SizedBox(height: 8),
        const SectionTitle('Repairs'),
        for (final repair in repairs)
          ListTile(
            title: Text(repair.number),
            subtitle: Text(repair.issue),
            trailing: StatusChip(label: repair.status.label),
          ),
      ],
    );
  }

  Future<void> _addRx(BuildContext context, WidgetRef ref) async {
    final staff = ref.read(sessionProvider);
    final rightSph = TextEditingController();
    final rightCyl = TextEditingController();
    final rightAxis = TextEditingController();
    final leftSph = TextEditingController();
    final leftCyl = TextEditingController();
    final leftAxis = TextEditingController();
    final add = TextEditingController();
    final pd = TextEditingController();
    final bc = TextEditingController();
    final dia = TextEditingController();
    var type = PrescriptionType.spectacle;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
        title: const Text('New prescription'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              children: [
                SegmentedButton<PrescriptionType>(
                  segments: const [
                    ButtonSegment(value: PrescriptionType.spectacle, label: Text('Spectacle')),
                    ButtonSegment(value: PrescriptionType.contactLens, label: Text('Contact lens')),
                  ],
                  selected: {type},
                  onSelectionChanged: (value) => setState(() => type = value.first),
                ),
                const SizedBox(height: 12),
                const Align(alignment: Alignment.centerLeft, child: Text('Right eye (OD)')),
                Row(children: [
                  Expanded(child: TextField(controller: rightSph, decoration: const InputDecoration(labelText: 'SPH'))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: rightCyl, decoration: const InputDecoration(labelText: 'CYL'))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: rightAxis, decoration: const InputDecoration(labelText: 'AXIS'))),
                ]),
                const SizedBox(height: 12),
                const Align(alignment: Alignment.centerLeft, child: Text('Left eye (OS)')),
                Row(children: [
                  Expanded(child: TextField(controller: leftSph, decoration: const InputDecoration(labelText: 'SPH'))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: leftCyl, decoration: const InputDecoration(labelText: 'CYL'))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: leftAxis, decoration: const InputDecoration(labelText: 'AXIS'))),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: TextField(controller: add, decoration: const InputDecoration(labelText: 'ADD'))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: pd, decoration: const InputDecoration(labelText: 'PD'))),
                ]),
                if (type == PrescriptionType.contactLens) ...[
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: TextField(controller: bc, decoration: const InputDecoration(labelText: 'BC'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: dia, decoration: const InputDecoration(labelText: 'DIA'))),
                  ]),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save Rx')),
        ],
      ),
      ),
    );
    if (saved != true) return;
    final addition = double.tryParse(add.text) ?? 0;
    final binocular = double.tryParse(pd.text) ?? 0;
    final result = await ref.read(shopRepositoryProvider).savePrescription(
          Prescription(
            id: IdGenerator().next(),
            customerId: customerId,
            type: type,
            examinedAt: DateTime.now(),
            doctorName: staff?.name ?? 'Optometrist',
            binocularPd: binocular,
            expiresAt: DateTime.now().add(const Duration(days: 365)),
            contactBrand: type == PrescriptionType.contactLens ? 'As fitted' : '',
            replacement: type == PrescriptionType.contactLens ? 'As advised' : '',
            right: EyeRx(
              sphere: double.tryParse(rightSph.text) ?? 0,
              cylinder: double.tryParse(rightCyl.text) ?? 0,
              axis: int.tryParse(rightAxis.text) ?? 0,
              add: addition,
              pd: binocular / 2,
              baseCurve: double.tryParse(bc.text) ?? 0,
              diameter: double.tryParse(dia.text) ?? 0,
            ),
            left: EyeRx(
              sphere: double.tryParse(leftSph.text) ?? 0,
              cylinder: double.tryParse(leftCyl.text) ?? 0,
              axis: int.tryParse(leftAxis.text) ?? 0,
              add: addition,
              pd: binocular / 2,
              baseCurve: double.tryParse(bc.text) ?? 0,
              diameter: double.tryParse(dia.text) ?? 0,
            ),
          ),
        );
    if (!context.mounted) return;
    await result.fold(
      (failure) => showFailure(context, failure.message),
      (_) async {
        await ref.read(shopProvider.notifier).refresh();
        showSuccess('The prescription is now on this customer record.', title: 'Rx saved');
      },
    );
  }
}

class _RxCard extends StatelessWidget {
  const _RxCard({required this.prescription});

  final Prescription prescription;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '${prescription.type.name} · ${Formatters.date(prescription.examinedAt)}',
                  style: AppTypography.instance.titleSm,
                ),
                const Spacer(),
                if (prescription.isExpired)
                  const StatusChip(label: 'Expired', tone: AppColors.danger)
                else
                  StatusChip(label: prescription.doctorName),
              ],
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: 420,
                child: Table(
                  children: [
                    TableRow(children: [
                      Text('Eye', style: AppTypography.instance.label),
                      Text('SPH', style: AppTypography.instance.label),
                      Text('CYL', style: AppTypography.instance.label),
                      Text('AXIS', style: AppTypography.instance.label),
                      Text('ADD', style: AppTypography.instance.label),
                      Text('PD', style: AppTypography.instance.label),
                    ]),
                    _row('OD', prescription.right),
                    _row('OS', prescription.left),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'SE OD ${OpticalMath.sphericalEquivalent(prescription.right).toStringAsFixed(2)} · OS ${OpticalMath.sphericalEquivalent(prescription.left).toStringAsFixed(2)}',
              style: AppTypography.instance.caption,
            ),
          ],
        ),
      ),
    );
  }

  TableRow _row(String eye, EyeRx rx) {
    return TableRow(children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(eye, style: AppTypography.instance.titleSm),
      ),
      Text(rx.sphere.toStringAsFixed(2), style: AppTypography.instance.bodyStrong),
      Text(rx.cylinder.toStringAsFixed(2), style: AppTypography.instance.bodyStrong),
      Text('${rx.axis}', style: AppTypography.instance.bodyStrong),
      Text(rx.add == 0 ? '—' : rx.add.toStringAsFixed(2), style: AppTypography.instance.bodyStrong),
      Text(rx.pd == 0 ? '—' : rx.pd.toStringAsFixed(1), style: AppTypography.instance.bodyStrong),
    ]);
  }
}
