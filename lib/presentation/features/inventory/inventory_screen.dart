import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/money.dart';
import '../../../domain/entities/catalog.dart';
import '../../../domain/entities/enums.dart';
import '../../providers/app_providers.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/ui_kit.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  String _query = '';
  ProductCategory? _category;
  bool _lowOnly = false;

  @override
  Widget build(BuildContext context) {
    final shop = ref.watch(shopProvider);
    final products = shop.products.where((product) {
      if (_category != null && product.category != _category) return false;
      if (_lowOnly && !product.isLowStock) return false;
      final q = _query.toLowerCase();
      return product.name.toLowerCase().contains(q) ||
          product.sku.toLowerCase().contains(q) ||
          product.barcode.contains(q) ||
          product.brand.toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        PageHeader(
          title: 'Inventory',
          subtitle: 'Frames, lenses, contacts and accessories at variant level.',
          actions: [
            OutlinedButton(
              onPressed: () => context.go('/labels'),
              child: const Text('Print labels'),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () => context.go('/lens-grid'),
              child: const Text('Power grid'),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () => context.go('/face-size'),
              child: const Text('Face size'),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () => _addProduct(context),
              icon: const Icon(Icons.add),
              label: const Text('Add product'),
            ),
          ],
        ),
        SearchField(hint: 'Search SKU, barcode, brand', onChanged: (value) => setState(() => _query = value)),
        const SizedBox(height: 8),
        Row(
          children: [
            FilterChip(
              label: const Text('Low stock'),
              selected: _lowOnly,
              onSelected: (value) => setState(() => _lowOnly = value),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final category in ProductCategory.values) ...[
                      FilterChip(
                        label: Text(category.label),
                        selected: _category == category,
                        onSelected: (_) => setState(() {
                          _category = _category == category ? null : category;
                        }),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ListView.separated(
            itemCount: products.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final product = products[index];
              return Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _adjust(context, product),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(product.name, style: AppTypography.instance.titleSm),
                              const SizedBox(height: 4),
                              Text(
                                '${product.sku} · ${product.brand} · ${product.location}'
                                '${product.size.isEmpty ? '' : ' · ${product.size}'}'
                                '${product.index == 0 ? '' : ' · ${product.index}'}',
                                style: AppTypography.instance.meta,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              Money.format(product.price, currency: shop.settings.currency),
                              style: AppTypography.instance.bodyStrong,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              product.tracksStock ? '${product.stock} in stock' : 'Service',
                              style: AppTypography.instance.caption.copyWith(
                                color: product.isLowStock ? AppColors.danger : AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _adjust(BuildContext context, Product product) async {
    if (!product.tracksStock) return;
    final controller = TextEditingController();
    final delta = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Adjust ${product.name}'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Quantity change, e.g. -1 or 5'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, int.tryParse(controller.text) ?? 0),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    if (delta == null || delta == 0) return;
    final staff = ref.read(sessionProvider);
    final result = await ref.read(shopRepositoryProvider).adjustStock(
          productId: product.id,
          delta: delta,
          staffId: staff?.id ?? 'system',
          reason: StockReason.adjustment,
        );
    if (!mounted) return;
    await result.fold(
      (failure) => showFailure(context, failure.message),
      (updated) async {
        await ref.read(shopProvider.notifier).refresh();
        showSuccess('${updated.name} now has ${updated.stock} in stock.', title: 'Stock updated');
      },
    );
  }

  Future<void> _addProduct(BuildContext context) async {
    final name = TextEditingController();
    final sku = TextEditingController();
    final price = TextEditingController();
    final stock = TextEditingController(text: '1');
    var category = ProductCategory.frame;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('New product'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
              const SizedBox(height: 8),
              TextField(controller: sku, decoration: const InputDecoration(labelText: 'SKU')),
              const SizedBox(height: 8),
              TextField(controller: price, decoration: const InputDecoration(labelText: 'Price')),
              const SizedBox(height: 8),
              TextField(controller: stock, decoration: const InputDecoration(labelText: 'Stock')),
              const SizedBox(height: 8),
              AppPickerField<ProductCategory>(
                label: 'Category',
                value: category,
                options: [
                  for (final item in ProductCategory.values)
                    SheetOption(value: item, label: item.label, icon: Icons.category_outlined),
                ],
                onSelected: (value) => setState(() => category = value),
              ),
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
    final result = await ref.read(shopRepositoryProvider).saveProduct(
          Product(
            id: IdGenerator().next(),
            sku: sku.text.trim(),
            barcode: sku.text.trim(),
            name: name.text.trim(),
            brand: 'Lumen',
            category: category,
            cost: 0,
            price: double.tryParse(price.text) ?? 0,
            stock: int.tryParse(stock.text) ?? 0,
            reorderPoint: 2,
          ),
        );
    if (!mounted) return;
    await result.fold(
      (failure) => showFailure(context, failure.message),
      (product) async {
        await ref.read(shopProvider.notifier).refresh();
        showSuccess('${product.name} was added to inventory.', title: 'Product saved');
      },
    );
  }
}
