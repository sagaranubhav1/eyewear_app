import '../../core/utils/money.dart';
import '../../domain/entities/catalog.dart';
import '../../domain/entities/commerce.dart';
import '../../domain/entities/enums.dart';

class GstBreakdown {
  const GstBreakdown({
    required this.taxable,
    required this.tax,
    required this.cgst,
    required this.sgst,
  });

  final double taxable;
  final double tax;
  final double cgst;
  final double sgst;
}

class GstMath {
  const GstMath._();

  static GstBreakdown forSale(Sale sale) {
    final tax = sale.tax;
    final half = Money.round(tax / 2);
    return GstBreakdown(
      taxable: sale.subtotal,
      tax: tax,
      cgst: half,
      sgst: Money.round(tax - half),
    );
  }

  static String hsnFor(ProductCategory? category) {
    return switch (category) {
      ProductCategory.frame => '9003',
      ProductCategory.lens || ProductCategory.contactLens => '9001',
      ProductCategory.sunglasses => '9004',
      ProductCategory.accessory => '4202',
      ProductCategory.coating => '9001',
      ProductCategory.service => '9987',
      null => '9004',
    };
  }

  static ProductCategory? categoryFor(List<Product> products, String productId) {
    for (final product in products) {
      if (product.id == productId) return product.category;
    }
    return null;
  }
}

enum SalesPeriod { today, week, month, all }

extension SalesPeriodX on SalesPeriod {
  String get label => switch (this) {
        SalesPeriod.today => 'Today',
        SalesPeriod.week => 'This week',
        SalesPeriod.month => 'This month',
        SalesPeriod.all => 'All time',
      };

  bool contains(DateTime value, DateTime now) {
    final startOfToday = DateTime(now.year, now.month, now.day);
    return switch (this) {
      SalesPeriod.today =>
        value.year == now.year && value.month == now.month && value.day == now.day,
      SalesPeriod.week => !value.isBefore(startOfToday.subtract(Duration(days: now.weekday - 1))),
      SalesPeriod.month => value.year == now.year && value.month == now.month,
      SalesPeriod.all => true,
    };
  }
}
