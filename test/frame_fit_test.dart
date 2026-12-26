import 'package:eyewear_app/core/fitting/face_landmarks.dart';
import 'package:eyewear_app/core/fitting/frame_fit.dart';
import 'package:eyewear_app/data/seed/seed_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps Lenskart face-width bands', () {
    expect(FrameFit.bandForWidth(128), FrameSizeBand.extraNarrow);
    expect(FrameFit.bandForWidth(132), FrameSizeBand.narrow);
    expect(FrameFit.bandForWidth(135), FrameSizeBand.medium);
    expect(FrameFit.bandForWidth(140), FrameSizeBand.wide);
    expect(FrameFit.bandForWidth(144), FrameSizeBand.extraWide);
  });

  test('parses frame size and recommends in-stock matches', () {
    final spec = FrameFit.parseSize('52-18-145');
    expect(spec, isNotNull);
    expect(spec!.framePd, 70);
    expect(spec.frontWidth, 132);

    const metrics = FaceMetrics(
      faceWidthMm: 135,
      pdMm: 63,
      faceShape: FaceShape.oval,
    );
    final matches = FrameFit.recommend(SeedData.build().products, metrics);
    expect(matches, isNotEmpty);
    expect(matches.first.size, isNotEmpty);
  });

  test('converts mesh landmarks to millimetres using iris scale', () {
    final points = List<FaceLandmark>.generate(478, (_) => const FaceLandmark(0.5, 0.5));
    points[468] = const FaceLandmark(0.42, 0.40);
    points[469] = const FaceLandmark(0.405, 0.40);
    points[470] = const FaceLandmark(0.42, 0.385);
    points[471] = const FaceLandmark(0.435, 0.40);
    points[472] = const FaceLandmark(0.42, 0.415);
    points[473] = const FaceLandmark(0.58, 0.40);
    points[474] = const FaceLandmark(0.565, 0.40);
    points[475] = const FaceLandmark(0.58, 0.385);
    points[476] = const FaceLandmark(0.595, 0.40);
    points[477] = const FaceLandmark(0.58, 0.415);
    points[234] = const FaceLandmark(0.28, 0.48);
    points[454] = const FaceLandmark(0.72, 0.48);
    points[10] = const FaceLandmark(0.50, 0.18);
    points[152] = const FaceLandmark(0.50, 0.82);

    final metrics = FaceLandmarkMath.metricsFromMesh(
      FaceScanSample(imageWidth: 1000, imageHeight: 1000, points: points),
    );
    expect(metrics, isNotNull);
    expect(metrics!.pdMm, greaterThan(50));
    expect(metrics.faceWidthMm, greaterThan(metrics.pdMm));
    expect(metrics.sizeLabel, isNotEmpty);
  });
}
