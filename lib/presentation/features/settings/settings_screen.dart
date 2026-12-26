import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/file_export.dart';
import '../../../core/utils/gst.dart';
import '../../../core/utils/lookups.dart';
import '../../../domain/entities/enums.dart';
import '../../../domain/entities/operations.dart';
import '../../providers/app_providers.dart';
import '../../widgets/ui_kit.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final TextEditingController name;
  late final TextEditingController phone;
  late final TextEditingController address;
  late final TextEditingController gstin;
  late final TextEditingController tax;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(shopProvider).settings;
    name = TextEditingController(text: settings.name);
    phone = TextEditingController(text: settings.phone);
    address = TextEditingController(text: settings.address);
    gstin = TextEditingController(text: settings.gstin);
    tax = TextEditingController(text: settings.taxRate.toString());
  }

  @override
  Widget build(BuildContext context) {
    final shop = ref.watch(shopProvider);
    final staff = ref.watch(sessionProvider);
    return ListView(
      children: [
        const PageHeader(
          title: 'Settings',
          subtitle: 'Shop identity, tax, staff access, backup and export.',
        ),
        SectionCard(
          child: Column(
            children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Shop name')),
              const SizedBox(height: 8),
              TextField(controller: phone, decoration: const InputDecoration(labelText: 'Phone')),
              const SizedBox(height: 8),
              TextField(controller: address, decoration: const InputDecoration(labelText: 'Address')),
              const SizedBox(height: 8),
              TextField(controller: gstin, decoration: const InputDecoration(labelText: 'GSTIN')),
              const SizedBox(height: 8),
              TextField(controller: tax, decoration: const InputDecoration(labelText: 'Tax rate %')),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: () async {
                    final current = shop.settings;
                    await ref.read(shopRepositoryProvider).saveSettings(
                          ShopSettings(
                            name: name.text.trim(),
                            tagline: current.tagline,
                            phone: phone.text.trim(),
                            email: current.email,
                            address: address.text.trim(),
                            gstin: gstin.text.trim(),
                            currency: current.currency,
                            taxRate: double.tryParse(tax.text) ?? current.taxRate,
                            branchName: current.branchName,
                            receiptFooter: current.receiptFooter,
                          ),
                        );
                    await ref.read(shopProvider.notifier).refresh();
                    if (context.mounted) {
                      showSuccess('Shop settings were updated.', title: 'Settings saved');
                    }
                  },
                  child: const Text('Save settings'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const SectionTitle('Backup & export'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton(
              onPressed: () => FileExport.shareText(
                filename: 'lumen-backup.json',
                content: const JsonEncoder.withIndent('  ').convert(shop.toJson()),
              ),
              child: const Text('Download backup'),
            ),
            OutlinedButton(
              onPressed: () => FileExport.shareText(
                filename: 'lumen-sales.csv',
                content: _salesCsv(),
              ),
              child: const Text('Export sales CSV'),
            ),
            OutlinedButton(
              onPressed: () => FileExport.shareText(
                filename: 'lumen-gst.csv',
                content: _gstCsv(),
              ),
              child: const Text('Export GST CSV'),
            ),
            OutlinedButton(
              onPressed: _restore,
              child: const Text('Restore backup'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const SectionTitle('Staff'),
        for (final member in shop.staff)
          Card(
            child: ListTile(
              title: Text(member.name),
              subtitle: Text('${member.role.label} · PIN hidden'),
            ),
          ),
        if (staff?.role.canManageStaff ?? false) ...[
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () async {
              await ref.read(shopProvider.notifier).resetDemo();
              if (context.mounted) {
                showSuccess('The sample shop was restored.', title: 'Demo data restored');
              }
            },
            child: const Text('Restore demo data'),
          ),
        ],
      ],
    );
  }

  String _salesCsv() {
    final shop = ref.read(shopProvider);
    final rows = [
      'Invoice,Date,Customer,Status,Total,Paid,Balance',
      for (final sale in shop.sales)
        [
          sale.number,
          sale.createdAt.toIso8601String(),
          ShopLookups.customerName(shop.customers, sale.customerId),
          sale.status.label,
          sale.total,
          sale.paid,
          sale.balance,
        ].join(','),
    ];
    return rows.join('\n');
  }

  String _gstCsv() {
    final shop = ref.read(shopProvider);
    final rows = [
      'Invoice,Taxable,CGST,SGST,Total',
      for (final sale in shop.sales.where((item) => item.status != SaleStatus.refunded))
        () {
          final gst = GstMath.forSale(sale);
          return [sale.number, gst.taxable, gst.cgst, gst.sgst, sale.total].join(',');
        }(),
    ];
    return rows.join('\n');
  }

  Future<void> _restore() async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore backup'),
        content: TextField(
          controller: controller,
          maxLines: 8,
          decoration: const InputDecoration(
            hintText: 'Paste the backup JSON here',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Restore')),
        ],
      ),
    );
    if (confirmed != true) return;
    final result = await ref.read(shopRepositoryProvider).restoreBackup(controller.text);
    await result.fold(
      (failure) async => showFailure(context, failure.message),
      (_) async {
        await ref.read(shopProvider.notifier).refresh();
        showSuccess('Shop backup restored.', title: 'Backup restored');
      },
    );
  }
}
