import '../../domain/entities/catalog.dart';
import '../../domain/entities/enums.dart';

enum FrameSizeBand { extraNarrow, narrow, medium, wide, extraWide }

enum FaceShape { oval, round, square, heart, oblong }

class FaceMetrics {
  const FaceMetrics({
    required this.faceWidthMm,
    required this.pdMm,
    required this.faceShape,
    this.faceHeightMm = 0,
    this.source = 'scan',
  });

  final double faceWidthMm;
  final double pdMm;
  final FaceShape faceShape;
  final double faceHeightMm;
  final String source;

  FrameSizeBand get band => FrameFit.bandForWidth(faceWidthMm);

  String get sizeLabel => band.label;

  String get shapeLabel => faceShape.label;
}

class FrameSpec {
  const FrameSpec({
    required this.lensWidth,
    required this.bridge,
    required this.temple,
  });

  final double lensWidth;
  final double bridge;
  final double temple;

  double get framePd => lensWidth + bridge;

  /// Boxing size plus typical rim and endpiece allowance.
  double get frontWidth => (lensWidth * 2) + bridge + 10;
}

class FrameFit {
  const FrameFit._();

  static const irisMm = 11.7;

  static FrameSizeBand bandForWidth(double faceWidthMm) {
    if (faceWidthMm < 130) return FrameSizeBand.extraNarrow;
    if (faceWidthMm < 134) return FrameSizeBand.narrow;
    if (faceWidthMm < 138) return FrameSizeBand.medium;
    if (faceWidthMm < 142) return FrameSizeBand.wide;
    return FrameSizeBand.extraWide;
  }

  static FaceShape shapeFor({
    required double faceWidthMm,
    required double faceHeightMm,
    double jawWidthMm = 0,
    double foreheadWidthMm = 0,
  }) {
    if (faceWidthMm <= 0 || faceHeightMm <= 0) return FaceShape.oval;
    final ratio = faceHeightMm / faceWidthMm;
    if (ratio >= 1.45) return FaceShape.oblong;
    if (ratio <= 1.12) {
      return jawWidthMm > 0 && jawWidthMm >= faceWidthMm * 0.92
          ? FaceShape.square
          : FaceShape.round;
    }
    if (foreheadWidthMm > 0 &&
        jawWidthMm > 0 &&
        foreheadWidthMm > jawWidthMm * 1.08) {
      return FaceShape.heart;
    }
    return FaceShape.oval;
  }

  static FrameSpec? parseSize(String size) {
    final parts = size.replaceAll('□', '-').split(RegExp(r'[-/]'));
    if (parts.length < 2) return null;
    final lens = double.tryParse(parts[0].trim());
    final bridge = double.tryParse(parts[1].trim());
    final temple = parts.length > 2 ? double.tryParse(parts[2].trim()) ?? 0 : 0;
    if (lens == null || bridge == null) return null;
    return FrameSpec(lensWidth: lens, bridge: bridge, temple: temple.toDouble());
  }

  static double recommendedLensWidth(FaceMetrics metrics) {
    final bridge = metrics.pdMm >= 66 ? 16.0 : 18.0;
    return ((metrics.faceWidthMm - bridge - 10) / 2).clamp(44, 60);
  }

  static List<String> suggestedShapes(FaceShape shape) => switch (shape) {
        FaceShape.round => const ['Rectangle', 'Wayfarer', 'Aviator'],
        FaceShape.square => const ['Round', 'Oval', 'Rimless'],
        FaceShape.heart => const ['Aviator', 'Light rim', 'Oval'],
        FaceShape.oblong => const ['Deep rectangle', 'Oversized', 'Wayfarer'],
        FaceShape.oval => const ['Most shapes', 'Wayfarer', 'Round'],
      };

  static double matchScore(Product product, FaceMetrics metrics) {
    if (product.category != ProductCategory.frame &&
        product.category != ProductCategory.sunglasses) {
      return 0;
    }
    final spec = parseSize(product.size);
    if (spec == null) return 0;
    final widthDelta = (spec.frontWidth - metrics.faceWidthMm).abs();
    final pdDelta = (spec.framePd - metrics.pdMm).abs();
    final widthScore = (1 - (widthDelta / 12)).clamp(0, 1);
    final pdScore = (1 - (pdDelta / 10)).clamp(0, 1);
    final stockScore = product.stock > 0 ? 1.0 : 0.35;
    return (widthScore * 0.55) + (pdScore * 0.3) + (stockScore * 0.15);
  }

  static List<Product> recommend(List<Product> products, FaceMetrics metrics) {
    final ranked = products
        .where((item) => item.active && matchScore(item, metrics) >= 0.45)
        .toList()
      ..sort((a, b) => matchScore(b, metrics).compareTo(matchScore(a, metrics)));
    return ranked;
  }
}

extension FrameSizeBandX on FrameSizeBand {
  String get label => switch (this) {
        FrameSizeBand.extraNarrow => 'Extra Narrow',
        FrameSizeBand.narrow => 'Narrow',
        FrameSizeBand.medium => 'Medium',
        FrameSizeBand.wide => 'Wide',
        FrameSizeBand.extraWide => 'Extra Wide',
      };

  String get rangeLabel => switch (this) {
        FrameSizeBand.extraNarrow => '126–129 mm',
        FrameSizeBand.narrow => '130–133 mm',
        FrameSizeBand.medium => '134–137 mm',
        FrameSizeBand.wide => '138–141 mm',
        FrameSizeBand.extraWide => '142 mm+',
      };
}

extension FaceShapeX on FaceShape {
  String get label => switch (this) {
        FaceShape.oval => 'Oval',
        FaceShape.round => 'Round',
        FaceShape.square => 'Square',
        FaceShape.heart => 'Heart',
        FaceShape.oblong => 'Oblong',
      };
}
