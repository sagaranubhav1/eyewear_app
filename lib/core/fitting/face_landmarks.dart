import 'dart:math' as math;
import 'dart:ui';

import 'frame_fit.dart';

class FaceLandmark {
  const FaceLandmark(this.x, this.y);
  final double x;
  final double y;

  Offset get offset => Offset(x, y);
}

class FaceScanSample {
  const FaceScanSample({
    required this.imageWidth,
    required this.imageHeight,
    required this.points,
  });

  final double imageWidth;
  final double imageHeight;
  final List<FaceLandmark> points;

  bool get hasMesh => points.length >= 468;
}

class FaceLandmarkMath {
  const FaceLandmarkMath._();

  static FaceMetrics? metricsFromMesh(
    FaceScanSample sample, {
    double? knownPdMm,
  }) {
    if (!sample.hasMesh) return null;
    final leftIris = _avg(sample, const [468, 469, 470, 471, 472]);
    final rightIris = _avg(sample, const [473, 474, 475, 476, 477]);
    final leftCheek = _point(sample, 234);
    final rightCheek = _point(sample, 454);
    final forehead = _point(sample, 10);
    final chin = _point(sample, 152);
    final leftJaw = _point(sample, 172);
    final rightJaw = _point(sample, 397);
    final leftForehead = _point(sample, 54);
    final rightForehead = _point(sample, 284);
    if (leftIris == null ||
        rightIris == null ||
        leftCheek == null ||
        rightCheek == null) {
      return null;
    }

    final pdPx = _distance(leftIris, rightIris);
    final faceWidthPx = _distance(leftCheek, rightCheek);
    final faceHeightPx = forehead != null && chin != null
        ? _distance(forehead, chin)
        : faceWidthPx * 1.3;
    if (pdPx < 8 || faceWidthPx < 12) return null;

    final irisPx = _irisWidth(sample);
    final scale = _scale(
      pdPx: pdPx,
      irisPx: irisPx,
      knownPdMm: knownPdMm,
    );
    if (scale == null) return null;

    final faceWidthMm = faceWidthPx * scale;
    final pdMm = knownPdMm ?? (pdPx * scale);
    final faceHeightMm = faceHeightPx * scale;
    return FaceMetrics(
      faceWidthMm: _round1(faceWidthMm),
      pdMm: _round1(pdMm),
      faceHeightMm: _round1(faceHeightMm),
      faceShape: FrameFit.shapeFor(
        faceWidthMm: faceWidthMm,
        faceHeightMm: faceHeightMm,
        jawWidthMm: leftJaw != null && rightJaw != null
            ? _distance(leftJaw, rightJaw) * scale
            : 0,
        foreheadWidthMm: leftForehead != null && rightForehead != null
            ? _distance(leftForehead, rightForehead) * scale
            : 0,
      ),
    );
  }

  static FaceMetrics? metricsFromEyes({
    required Offset leftEye,
    required Offset rightEye,
    required Offset? leftCheek,
    required Offset? rightCheek,
    required Rect bounds,
    double? knownPdMm,
  }) {
    final pdPx = (leftEye - rightEye).distance;
    final faceWidthPx = leftCheek != null && rightCheek != null
        ? (leftCheek - rightCheek).distance
        : bounds.width * 0.92;
    if (pdPx < 8 || faceWidthPx < 12) return null;
    final scale = knownPdMm != null && knownPdMm > 0
        ? knownPdMm / pdPx
        : FrameFit.irisMm / (pdPx * 0.185);
    final faceWidthMm = faceWidthPx * scale;
    final pdMm = knownPdMm ?? (pdPx * scale);
    final faceHeightMm = bounds.height * scale;
    return FaceMetrics(
      faceWidthMm: _round1(faceWidthMm),
      pdMm: _round1(pdMm),
      faceHeightMm: _round1(faceHeightMm),
      faceShape: FrameFit.shapeFor(
        faceWidthMm: faceWidthMm,
        faceHeightMm: faceHeightMm,
      ),
      source: knownPdMm == null ? 'scan' : 'scan+pd',
    );
  }

  static double? _scale({
    required double pdPx,
    required double? irisPx,
    required double? knownPdMm,
  }) {
    if (knownPdMm != null && knownPdMm > 40) return knownPdMm / pdPx;
    if (irisPx != null && irisPx > 2) return FrameFit.irisMm / irisPx;
    return null;
  }

  static double? _irisWidth(FaceScanSample sample) {
    final left = _span(sample, 469, 471);
    final right = _span(sample, 474, 476);
    if (left == null && right == null) return null;
    if (left == null) return right;
    if (right == null) return left;
    return (left + right) / 2;
  }

  static FaceLandmark? _avg(FaceScanSample sample, List<int> indexes) {
    var x = 0.0;
    var y = 0.0;
    var count = 0;
    for (final index in indexes) {
      final point = _point(sample, index);
      if (point == null) continue;
      x += point.x;
      y += point.y;
      count++;
    }
    if (count == 0) return null;
    return FaceLandmark(x / count, y / count);
  }

  static FaceLandmark? _point(FaceScanSample sample, int index) {
    if (index < 0 || index >= sample.points.length) return null;
    final point = sample.points[index];
    final x = point.x <= 1.5 ? point.x * sample.imageWidth : point.x;
    final y = point.y <= 1.5 ? point.y * sample.imageHeight : point.y;
    return FaceLandmark(x, y);
  }

  static double? _span(FaceScanSample sample, int a, int b) {
    final left = _point(sample, a);
    final right = _point(sample, b);
    if (left == null || right == null) return null;
    return _distance(left, right);
  }

  static double _distance(FaceLandmark a, FaceLandmark b) {
    return math.sqrt(math.pow(a.x - b.x, 2) + math.pow(a.y - b.y, 2));
  }

  static double _round1(double value) => (value * 10).round() / 10;
}
