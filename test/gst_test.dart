import 'package:eyewear_app/core/utils/gst.dart';
import 'package:eyewear_app/domain/entities/commerce.dart';
import 'package:eyewear_app/domain/entities/enums.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('splits stored GST into CGST and SGST', () {
    final sale = Sale(
      id: 's1',
      number: 'SO-1',
      type: SaleType.overTheCounter,
      lines: const [
        SaleLine(
          productId: 'p1',
          name: 'Frame',
          sku: 'FR-1',
          quantity: 1,
          unitPrice: 1000,
          taxRate: 18,
        ),
      ],
      payments: const [],
      createdAt: DateTime(2026, 12, 26),
      staffId: 'st',
    );

    final gst = GstMath.forSale(sale);
    expect(gst.taxable, 1000);
    expect(gst.tax, 180);
    expect(gst.cgst + gst.sgst, 180);
  });

  test('maps optical categories to HSN codes', () {
    expect(GstMath.hsnFor(ProductCategory.frame), '9003');
    expect(GstMath.hsnFor(ProductCategory.lens), '9001');
    expect(GstMath.hsnFor(ProductCategory.sunglasses), '9004');
  });
}
