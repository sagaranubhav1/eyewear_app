import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/print/shop_pdf.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/money.dart';
import '../../providers/app_providers.dart';
import '../../widgets/ui_kit.dart';

class LabelsScreen extends ConsumerWidget {
  const LabelsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopProvider);
    final products = shop.products.where((item) => item.active).toList();

    return ListView(
      children: [
        PageHeader(
          title: 'Barcode labels',
          subtitle: 'Print frame, lens and accessory tags for the showcase and the till.',
          actions: [
            FilledButton(
              onPressed: () => ShopPdf.printLabels(
                settings: shop.settings,
                products: products,
              ),
              child: const Text('Print labels'),
            ),
          ],
        ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final product in products)
              SizedBox(
                width: 220,
                child: SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(shop.settings.name, style: AppTypography.instance.caption),
                      const SizedBox(height: 4),
                      Text(product.name, style: AppTypography.instance.titleSm),
                      Text(product.sku, style: AppTypography.instance.caption),
                      const SizedBox(height: 8),
                      Container(
                        height: 36,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.sand,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          product.barcode.isEmpty ? product.sku : product.barcode,
                          style: AppTypography.instance.label.copyWith(letterSpacing: 1.4),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        Money.format(product.price, currency: shop.settings.currency),
                        style: AppTypography.instance.title,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
