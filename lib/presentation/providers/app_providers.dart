import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/shop_local_data_source.dart';
import '../../data/repositories/shop_repository_impl.dart';
import '../../domain/entities/people.dart';
import '../../domain/entities/shop_snapshot.dart';
import '../../domain/repositories/shop_repository.dart';

final localDataSourceProvider = Provider<ShopLocalDataSource>((ref) {
  return ShopLocalDataSource();
});

final shopRepositoryProvider = Provider<ShopRepository>((ref) {
  return ShopRepositoryImpl(local: ref.watch(localDataSourceProvider));
});

class ShopBusyController extends Notifier<bool> {
  @override
  bool build() => false;

  void setBusy(bool busy) => state = busy;
}

final shopBusyProvider = NotifierProvider<ShopBusyController, bool>(
  ShopBusyController.new,
);

class ShopController extends Notifier<ShopSnapshot> {
  @override
  ShopSnapshot build() => ref.read(shopRepositoryProvider).snapshot;

  ShopRepository get _repo => ref.read(shopRepositoryProvider);

  Future<void> hydrate() async {
    await _repo.load();
    state = _repo.snapshot;
  }

  Future<void> refresh() async {
    state = _repo.snapshot;
  }

  Future<void> resetDemo() async {
    ref.read(shopBusyProvider.notifier).setBusy(true);
    await _repo.resetDemoData();
    state = _repo.snapshot;
    ref.read(shopBusyProvider.notifier).setBusy(false);
  }
}

final shopProvider = NotifierProvider<ShopController, ShopSnapshot>(
  ShopController.new,
);

class SessionController extends Notifier<StaffMember?> {
  @override
  StaffMember? build() => null;

  void signIn(StaffMember staff) => state = staff;
  void signOut() => state = null;
}

final sessionProvider = NotifierProvider<SessionController, StaffMember?>(
  SessionController.new,
);

final bootstrapProvider = FutureProvider<void>((ref) async {
  await ref.read(shopProvider.notifier).hydrate();
});

final shopReadyProvider = Provider<bool>((ref) {
  return ref.watch(bootstrapProvider).hasValue;
});
