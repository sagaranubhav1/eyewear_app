import 'dart:typed_data';

import 'face_scan_engine_stub.dart'
    if (dart.library.io) 'face_scan_engine_io.dart'
    if (dart.library.html) 'face_scan_engine_web.dart';
import '../../core/fitting/face_landmarks.dart';

abstract class FaceScanEngine {
  Future<FaceScanSample?> detect(Uint8List bytes, {String? path});
  Future<void> dispose();
}

FaceScanEngine createFaceScanEngine() => createEngine();
