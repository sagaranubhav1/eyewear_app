import 'package:flutter/material.dart';

class MotionArt extends StatelessWidget {
  const MotionArt({
    super.key,
    required this.asset,
    this.size = 88,
  });

  final String asset;
  final double size;

  static const glasses = 'assets/gifs/glasses.gif';
  static const lens = 'assets/gifs/lens_pulse.gif';
  static const bag = 'assets/gifs/shop_bag.gif';

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
    );
  }
}
