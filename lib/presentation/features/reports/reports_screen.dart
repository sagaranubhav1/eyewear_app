import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/money.dart';
import '../../../domain/entities/enums.dart';
import '../../providers/app_providers.dart';
import '../../widgets/ui_kit.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopProvider);
    final liveSales = shop.sales.where((sale) => sale.status != SaleStatus.refunded);
    final revenue = liveSales.fold<double>(0, (sum, sale) => sum + sale.paid);
    final outstanding = liveSales.fold<double>(0, (sum, sale) => sum + sale.balance);
    final stockValue = shop.products.fold<double>(
      0,
      (sum, product) => sum + (product.cost * product.stock),
    );
    final byCategory = <ProductCategory, double>{};
    for (final sale in liveSales) {
      for (final line in sale.lines) {
        final product = shop.products.where((item) => item.id == line.productId);
        final category = product.isEmpty ? ProductCategory.accessory : product.first.category;
        byCategory[category] = (byCategory[category] ?? 0) + line.lineTotal;
      }
    }
    final maxCategory = byCategory.values.fold<double>(1, (max, value) => value > max ? value : max);
    final expenses = shop.expenses.fold<double>(0, (sum, item) => sum + item.amount);
    final cogs = liveSales.fold<double>(0, (sum, sale) {
      return sum +
          sale.lines.fold<double>(0, (lineSum, line) {
            final product = shop.products.where((item) => item.id == line.productId);
            final cost = product.isEmpty ? 0.0 : product.first.cost * line.quantity;
            return lineSum + cost;
          });
    });
    final profit = revenue - cogs - expenses;

    return ListView(
      children: [
        const PageHeader(
          title: 'Reports',
          subtitle: 'Sales, balances, stock value and mix — without a separate spreadsheet.',
        ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: 240,
              child: StatCard(
                label: 'Collected',
                value: Money.format(revenue, currency: shop.settings.currency),
                hint: '${liveSales.length} live tickets',
              ),
            ),
            SizedBox(
              width: 240,
              child: StatCard(
                label: 'Outstanding',
                value: Money.format(outstanding, currency: shop.settings.currency),
                hint: 'Still due on collection',
                tone: AppColors.warning,
              ),
            ),
            SizedBox(
              width: 240,
              child: StatCard(
                label: 'Gross profit',
                value: Money.format(profit, currency: shop.settings.currency),
                hint: 'Collected − cost − expenses',
                tone: AppColors.success,
              ),
            ),
            SizedBox(
              width: 240,
              child: StatCard(
                label: 'Stock at cost',
                value: Money.format(stockValue, currency: shop.settings.currency),
                hint: '${shop.products.where((p) => p.isLowStock).length} low SKUs',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Sales mix'),
              const SizedBox(height: 12),
              for (final entry in byCategory.entries) ...[
                Text(entry.key.label, style: AppTypography.instance.titleSm),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: entry.value / maxCategory,
                  minHeight: 10,
                  borderRadius: BorderRadius.circular(99),
                  color: AppColors.teal,
                  backgroundColor: AppColors.line,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    Money.format(entry.value, currency: shop.settings.currency),
                    style: AppTypography.instance.bodyStrong,
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Recent audit'),
              for (final entry in shop.auditLog.take(12))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(entry.action),
                  subtitle: Text(entry.detail),
                ),
              if (shop.auditLog.isEmpty)
                Text('Actions will appear here as staff work.', style: AppTypography.instance.bodyMuted),
            ],
          ),
        ),
      ],
    );
  }
}
