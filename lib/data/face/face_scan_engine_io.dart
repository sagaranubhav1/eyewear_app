import 'dart:io';
import 'dart:typed_data';

import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart'
    hide FaceLandmark;

import '../../core/fitting/face_landmarks.dart';
import 'face_scan_engine.dart';

FaceScanEngine createEngine() => _IoFaceScanEngine();

class _IoFaceScanEngine implements FaceScanEngine {
  FaceDetector? _detector;

  @override
  Future<FaceScanSample?> detect(Uint8List bytes, {String? path}) async {
    if (!(Platform.isAndroid || Platform.isIOS) || path == null) {
      return null;
    }
    _detector ??= FaceDetector(
      options: FaceDetectorOptions(
        enableLandmarks: true,
        enableContours: true,
        performanceMode: FaceDetectorMode.accurate,
      ),
    );
    final faces = await _detector!.processImage(InputImage.fromFilePath(path));
    if (faces.isEmpty) return null;
    final face = faces.first;
    final leftEye = face.landmarks[FaceLandmarkType.leftEye]?.position;
    final rightEye = face.landmarks[FaceLandmarkType.rightEye]?.position;
    final leftCheek = face.landmarks[FaceLandmarkType.leftCheek]?.position;
    final rightCheek = face.landmarks[FaceLandmarkType.rightCheek]?.position;
    if (leftEye == null || rightEye == null) return null;

    final points = <FaceLandmark>[
      FaceLandmark(leftEye.x.toDouble(), leftEye.y.toDouble()),
      FaceLandmark(rightEye.x.toDouble(), rightEye.y.toDouble()),
      FaceLandmark(
        (leftCheek?.x ?? 0).toDouble(),
        (leftCheek?.y ?? 0).toDouble(),
      ),
      FaceLandmark(
        (rightCheek?.x ?? 0).toDouble(),
        (rightCheek?.y ?? 0).toDouble(),
      ),
      FaceLandmark(face.boundingBox.left, face.boundingBox.top),
      FaceLandmark(face.boundingBox.right, face.boundingBox.bottom),
    ];

    return FaceScanSample(
      imageWidth: face.boundingBox.width,
      imageHeight: face.boundingBox.height,
      points: points,
    );
  }

  @override
  Future<void> dispose() async {
    await _detector?.close();
  }
}
