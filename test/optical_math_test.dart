import 'package:eyewear_app/core/utils/optical_math.dart';
import 'package:eyewear_app/domain/entities/prescription.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('transposes plus and minus cylinder prescriptions', () {
    const rx = EyeRx(sphere: 4, cylinder: -1.5, axis: 120);
    final transposed = OpticalMath.transpose(rx);
    expect(transposed.sphere, 2.5);
    expect(transposed.cylinder, 1.5);
    expect(transposed.axis, 30);
  });

  test('calculates spherical equivalent', () {
    const rx = EyeRx(sphere: -2, cylinder: -1, axis: 90);
    expect(OpticalMath.sphericalEquivalent(rx), -2.5);
  });

  test('applies Prentice rule', () {
    expect(OpticalMath.prentice(decentrationMm: 2, power: -5), -1);
  });
}
