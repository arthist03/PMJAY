import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:dotlottie_loader/dotlottie_loader.dart';

/// A beautiful, lightweight Lottie loading animation widget.
/// Uses the dotLottie format for maximum compression and performance.
class LottieLoader extends StatelessWidget {
  final double size;
  final Color? backgroundColor;

  const LottieLoader({
    super.key,
    this.size = 120,
    this.backgroundColor,
  });

  static const String _animationUrl =
      'https://lottie.host/3d2ea1f7-cd54-4e3c-971f-a3f25627ddfc/21cCHspxFa.lottie';

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: DotLottieLoader.fromNetwork(
        _animationUrl,
        frameBuilder: (ctx, dotlottie) {
          if (dotlottie != null) {
            return Lottie.memory(
              dotlottie.animations.values.single,
              fit: BoxFit.contain,
              repeat: true,
              animate: true,
            );
          }
          // Fallback while Lottie is loading from network
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
