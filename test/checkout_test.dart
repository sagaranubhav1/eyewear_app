import 'package:eyewear_app/data/local/shop_local_data_source.dart';
import 'package:eyewear_app/data/repositories/shop_repository_impl.dart';
import 'package:eyewear_app/domain/entities/commerce.dart';
import 'package:eyewear_app/domain/entities/enums.dart';
import 'package:eyewear_app/domain/entities/shop_snapshot.dart';
import 'package:eyewear_app/domain/repositories/shop_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryStore extends ShopLocalDataSource {
  @override
  Future<void> init() async {}

  @override
  ShopSnapshot? read() => null;

  @override
  Future<void> write(snapshot) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('checkout deducts stock and records a deposit balance', () async {
    final repo = ShopRepositoryImpl(local: _MemoryStore());
    await repo.resetDemoData();
    final frame = repo.snapshot.products.firstWhere((item) => item.id == 'pr-fr-01');

    final result = await repo.checkout(
      CheckoutRequest(
        staffId: 'st-disp',
        type: SaleType.overTheCounter,
        lines: [
          SaleLine(
            productId: frame.id,
            name: frame.name,
            sku: frame.sku,
            quantity: 1,
            unitPrice: frame.price,
            taxRate: 18,
          ),
        ],
        payments: [
          Payment(
            id: 'p1',
            amount: 1000,
            method: PaymentMethod.cash,
            at: DateTime.now(),
            staffId: 'st-disp',
          ),
        ],
      ),
    );

    expect(result.isSuccess, isTrue);
    final sale = result.requireValue;
    expect(sale.balance > 0, isTrue);
    final updated = repo.snapshot.products.firstWhere((item) => item.id == 'pr-fr-01');
    expect(updated.stock, frame.stock - 1);
  });

  test('checkout keeps sale lines after the caller clears its cart', () async {
    final repo = ShopRepositoryImpl(local: _MemoryStore());
    await repo.resetDemoData();
    final cloth = repo.snapshot.products.firstWhere((item) => item.sku == 'AC-CLTH-MF');
    final cart = [
      SaleLine(
        productId: cloth.id,
        name: cloth.name,
        sku: cloth.sku,
        quantity: 1,
        unitPrice: cloth.price,
        taxRate: 18,
      ),
    ];

    final result = await repo.checkout(
      CheckoutRequest(
        staffId: 'st-disp',
        type: SaleType.overTheCounter,
        lines: cart,
        offerCode: 'FIRSTPAIR',
        payments: [
          Payment(
            id: 'p2',
            amount: 200,
            method: PaymentMethod.upi,
            at: DateTime.now(),
            staffId: 'st-disp',
          ),
        ],
      ),
    );

    cart.clear();
    expect(result.isSuccess, isTrue);
    expect(result.requireValue.lines, isNotEmpty);
    expect(result.requireValue.total > 0, isTrue);
  });
}
