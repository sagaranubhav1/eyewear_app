import '../../domain/entities/prescription.dart';

class OpticalMath {
  const OpticalMath._();

  static EyeRx transpose(EyeRx rx) {
    final newSphere = _roundQuarter(rx.sphere + rx.cylinder);
    final newCylinder = _roundQuarter(-rx.cylinder);
    final newAxis = rx.axis == 0
        ? 0
        : (rx.axis <= 90 ? rx.axis + 90 : rx.axis - 90);
    return rx.copyWith(
      sphere: newSphere,
      cylinder: newCylinder,
      axis: newAxis,
    );
  }

  static double sphericalEquivalent(EyeRx rx) =>
      _roundQuarter(rx.sphere + (rx.cylinder / 2));

  /// Compensates spectacle power for a change in vertex distance.
  /// [fromMm] is the refraction vertex, [toMm] is the as-worn vertex.
  static double vertexCorrect({
    required double power,
    required double fromMm,
    required double toMm,
  }) {
    final deltaMeters = (toMm - fromMm) / 1000;
    if (deltaMeters == 0) return power;
    return power / (1 - (deltaMeters * power));
  }

  static double prentice({
    required double decentrationMm,
    required double power,
  }) {
    return (decentrationMm * power) / 10;
  }

  static double minimumBlankSize({
    required double effectiveDiameter,
    required double decentrationMm,
  }) {
    return effectiveDiameter + decentrationMm + 2;
  }

  static bool needsVertexCorrection(EyeRx rx) =>
      rx.sphere.abs() >= 4 || (rx.sphere + rx.cylinder).abs() >= 4;

  static double _roundQuarter(double value) => (value * 4).round() / 4;
}
