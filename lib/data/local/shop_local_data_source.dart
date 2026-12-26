import 'dart:convert';

import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../../domain/entities/shop_snapshot.dart';

class ShopLocalDataSource {
  ShopLocalDataSource();

  static const _boxName = 'lumen_optical';
  static const _snapshotKey = 'snapshot';

  Box<String>? _box;

  Future<void> init() async {
    try {
      await Hive.initFlutter();
      _box = await Hive.openBox<String>(_boxName);
    } catch (_) {
      _box = null;
    }
  }

  ShopSnapshot? read() {
    final raw = _box?.get(_snapshotKey);
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return null;
    return ShopSnapshot.fromJson(Map<String, dynamic>.from(decoded));
  }

  Future<void> write(ShopSnapshot snapshot) async {
    await _box?.put(_snapshotKey, jsonEncode(snapshot.toJson()));
  }

  Future<void> clear() async {
    await _box?.delete(_snapshotKey);
  }
}
