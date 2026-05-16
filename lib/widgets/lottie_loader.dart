import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:lottie/lottie.dart';
import 'package:dotlottie_loader/dotlottie_loader.dart';

/// A beautiful, lightweight Lottie loading animation widget.
/// Uses the dotLottie format for maximum compression and performance.
/// On web / low-end devices, shows an instant CSS-style fallback spinner
/// while the Lottie animation downloads from the network.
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final spinnerColor = isDark ? Colors.white : Theme.of(context).primaryColor;

    // On web, use a lightweight Material spinner instead of downloading
    // a Lottie from the network (saves bandwidth + instant display)
    if (kIsWeb) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(
          child: SizedBox(
            width: size * 0.4,
            height: size * 0.4,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(spinnerColor),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: DotLottieLoader.fromNetwork(
        _animationUrl,
        errorBuilder: (ctx, error, stackTrace) {
          // If offline or network fails, fallback to standard spinner
          return Center(
            child: SizedBox(
              width: size * 0.4,
              height: size * 0.4,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation<Color>(spinnerColor),
              ),
            ),
          );
        },
        frameBuilder: (ctx, dotlottie) {
          if (dotlottie != null) {
            return ColorFiltered(
              colorFilter: ColorFilter.mode(
                spinnerColor,
                BlendMode.srcATop,
              ),
              child: Lottie.memory(
                dotlottie.animations.values.single,
                fit: BoxFit.contain,
                repeat: true,
                animate: true,
              ),
            );
          }
          // Fallback while Lottie is loading from network
          return Center(
            child: SizedBox(
              width: size * 0.4,
              height: size * 0.4,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation<Color>(spinnerColor),
              ),
            ),
          );
        },
      ),
    );
  }
}
