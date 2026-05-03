import 'package:flutter/material.dart';

class AppLogo extends StatelessWidget {
  final double size;

  const AppLogo({super.key, this.size = 100});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.3),
      child: SizedBox(
        width: size,
        height: size,
        child: Image.asset(
          'assets/icon/icon.png',
          fit: BoxFit.contain,
          // Decode at display size to avoid loading the full 7.6 MB bitmap
          cacheWidth: (size * 2).toInt(), // 2x for retina
          cacheHeight: (size * 2).toInt(),
        ),
      ),
    );
  }
}
