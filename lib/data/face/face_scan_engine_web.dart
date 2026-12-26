import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import '../../core/fitting/face_landmarks.dart';
import 'face_scan_engine.dart';

@JS('LumenFaceLandmarker.detectDataUrl')
external JSPromise<JSString> _detectDataUrl(JSString dataUrl);

FaceScanEngine createEngine() => _WebFaceScanEngine();

class _WebFaceScanEngine implements FaceScanEngine {
  @override
  Future<FaceScanSample?> detect(Uint8List bytes, {String? path}) async {
    final dataUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}';
    final raw = (await _detectDataUrl(dataUrl.toJS).toDart).toDart;
    final json = jsonDecode(raw) as Map<String, dynamic>;
    if (json['ok'] != true) return null;
    final points = (json['points'] as List)
        .map((item) {
          final pair = item as List;
          return FaceLandmark(
            (pair[0] as num).toDouble(),
            (pair[1] as num).toDouble(),
          );
        })
        .toList();
    return FaceScanSample(
      imageWidth: (json['width'] as num).toDouble(),
      imageHeight: (json['height'] as num).toDouble(),
      points: points,
    );
  }

  @override
  Future<void> dispose() async {}
}
