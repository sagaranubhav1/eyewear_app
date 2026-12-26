import 'dart:typed_data';

import '../../core/fitting/face_landmarks.dart';
import 'face_scan_engine.dart';

FaceScanEngine createEngine() => _UnsupportedFaceScanEngine();

class _UnsupportedFaceScanEngine implements FaceScanEngine {
  @override
  Future<FaceScanSample?> detect(Uint8List bytes, {String? path}) async => null;

  @override
  Future<void> dispose() async {}
}
