import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/entities/catalog.dart';
import '../../../domain/entities/enums.dart';
import '../../providers/app_providers.dart';
import '../../widgets/ui_kit.dart';

class LensGridScreen extends ConsumerWidget {
  const LensGridScreen({super.key});

  static const spheres = [-3.0, -2.5, -2.0, -1.5, -1.0, -0.5, 0.0, 0.5, 1.0];
  static const cylinders = [0.0, -0.5, -1.0, -1.5, -2.0];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopProvider);
    final blanks = shop.products.where((item) => item.isPowerBlank).toList();
    final rangeLenses = shop.products
        .where((item) => item.category == ProductCategory.lens && !item.isPowerBlank)
        .toList();

    return ListView(
      children: [
        const PageHeader(
          title: 'Lens power grid',
          subtitle: 'Stock blanks by sphere and cylinder, plus surfacing lenses by power range.',
        ),
        SectionCard(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 40,
              dataRowMinHeight: 44,
              columns: [
                const DataColumn(label: Text('SPH \\ CYL')),
                for (final cyl in cylinders) DataColumn(label: Text(cyl.toStringAsFixed(2))),
              ],
              rows: [
                for (final sph in spheres)
                  DataRow(
                    cells: [
                      DataCell(Text(sph.toStringAsFixed(2), style: AppTypography.instance.titleSm)),
                      for (final cyl in cylinders)
                        DataCell(_cell(blanks, sph, cyl)),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const SectionTitle('Surfacing lenses'),
        const SizedBox(height: 8),
        for (final lens in rangeLenses)
          Card(
            child: ListTile(
              title: Text(lens.name),
              subtitle: Text(
                '${lens.sku} · SPH ${lens.powerMin.toStringAsFixed(2)} to ${lens.powerMax.toStringAsFixed(2)}',
              ),
              trailing: Text('${lens.stock} in stock'),
            ),
          ),
      ],
    );
  }

  Widget _cell(List<Product> blanks, double sphere, double cylinder) {
    final matches = blanks.where(
      (item) => (item.sphere - sphere).abs() < 0.01 && (item.cylinder - cylinder).abs() < 0.01,
    );
    final stock = matches.fold<int>(0, (sum, item) => sum + item.stock);
    if (stock == 0) {
      return Text('—', style: AppTypography.instance.caption);
    }
    return Text(
      '$stock',
      style: AppTypography.instance.titleSm.copyWith(
        color: stock <= 2 ? AppColors.warning : AppColors.teal,
      ),
    );
  }
}
