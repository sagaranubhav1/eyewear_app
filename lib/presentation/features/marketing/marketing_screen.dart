import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_typography.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/money.dart';
import '../../../domain/entities/marketing.dart';
import '../../providers/app_providers.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/ui_kit.dart';

class MarketingScreen extends ConsumerWidget {
  const MarketingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopProvider);
    final spend = shop.campaigns.fold<double>(0, (sum, item) => sum + item.spend);
    final leads = shop.adLeads.length;
    final converted = shop.adLeads.where((item) => item.converted).length;

    return ListView(
      children: [
        PageHeader(
          title: 'Google Ads',
          subtitle: 'Track campaign spend and leads. Ads stay outside the staff counter.',
          actions: [
            OutlinedButton(
              onPressed: () => _addLead(context, ref),
              child: const Text('Add lead'),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: () => _addCampaign(context, ref),
              child: const Text('New campaign'),
            ),
          ],
        ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: 220,
              child: StatCard(
                label: 'Spend',
                value: Money.format(spend, currency: shop.settings.currency),
                hint: '${shop.campaigns.length} campaigns',
              ),
            ),
            SizedBox(
              width: 220,
              child: StatCard(
                label: 'Leads',
                value: '$leads',
                hint: '$converted converted',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const SectionTitle('Campaigns'),
        const SizedBox(height: 8),
        if (shop.campaigns.isEmpty)
          const EmptyState(
            title: 'No campaigns yet',
            message: 'Add a Google Ads campaign to track spend against shop leads.',
          ),
        for (final campaign in shop.campaigns)
          Card(
            child: ListTile(
              title: Text(campaign.name),
              subtitle: Text(
                '${Money.format(campaign.spend, currency: shop.settings.currency)} · ${campaign.clicks} clicks',
              ),
              trailing: StatusChip(label: campaign.active ? 'Live' : 'Paused'),
            ),
          ),
        const SizedBox(height: 16),
        const SectionTitle('Leads'),
        const SizedBox(height: 8),
        for (final lead in shop.adLeads)
          Card(
            child: ListTile(
              title: Text(lead.name),
              subtitle: Text(lead.phone),
              trailing: lead.converted
                  ? const StatusChip(label: 'Converted')
                  : TextButton(
                      onPressed: () async {
                        await ref.read(shopRepositoryProvider).saveLead(lead.copyWith(converted: true));
                        await ref.read(shopProvider.notifier).refresh();
                      },
                      child: const Text('Mark converted'),
                    ),
            ),
          ),
        const SizedBox(height: 8),
        Text(
          'Use this board to see whether Google Ads enquiries become appointments or sales.',
          style: AppTypography.instance.caption,
        ),
      ],
    );
  }

  Future<void> _addCampaign(BuildContext context, WidgetRef ref) async {
    final name = TextEditingController(text: 'Google Ads · ');
    final spend = TextEditingController();
    final clicks = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New campaign'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
            const SizedBox(height: 8),
            TextField(controller: spend, decoration: const InputDecoration(labelText: 'Spend'), keyboardType: TextInputType.number),
            const SizedBox(height: 8),
            TextField(controller: clicks, decoration: const InputDecoration(labelText: 'Clicks'), keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (saved != true) return;
    final result = await ref.read(shopRepositoryProvider).saveCampaign(
          AdCampaign(
            id: IdGenerator().next(),
            name: name.text.trim(),
            startedAt: DateTime.now(),
            spend: double.tryParse(spend.text) ?? 0,
            clicks: int.tryParse(clicks.text) ?? 0,
          ),
        );
    await result.fold(
      (failure) async => showFailure(context, failure.message),
      (_) async {
        await ref.read(shopProvider.notifier).refresh();
        showSuccess('Campaign saved');
      },
    );
  }

  Future<void> _addLead(BuildContext context, WidgetRef ref) async {
    final shop = ref.read(shopProvider);
    if (shop.campaigns.isEmpty) {
      await showFailure(context, 'Add a campaign first.');
      return;
    }
    final name = TextEditingController();
    final phone = TextEditingController();
    var campaignId = shop.campaigns.first.id;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('New lead'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppPickerField<String>(
                label: 'Campaign',
                value: campaignId,
                options: [
                  for (final campaign in shop.campaigns)
                    SheetOption(value: campaign.id, label: campaign.name),
                ],
                onSelected: (value) => setState(() => campaignId = value),
              ),
              const SizedBox(height: 8),
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
              const SizedBox(height: 8),
              TextField(controller: phone, decoration: const InputDecoration(labelText: 'Phone')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (saved != true) return;
    final result = await ref.read(shopRepositoryProvider).saveLead(
          AdLead(
            id: IdGenerator().next(),
            campaignId: campaignId,
            name: name.text.trim(),
            phone: phone.text.trim(),
            createdAt: DateTime.now(),
          ),
        );
    await result.fold(
      (failure) async => showFailure(context, failure.message),
      (_) async {
        await ref.read(shopProvider.notifier).refresh();
        showSuccess('Lead saved');
      },
    );
  }
}
