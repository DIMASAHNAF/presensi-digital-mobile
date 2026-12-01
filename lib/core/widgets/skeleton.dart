import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/app_theme.dart';

/// C13. Placeholder skeleton: kotak semantik + shimmer GPU-isolated (60 FPS).
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;

  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = 8,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// C13. Membungkus pohon skeleton dalam RepaintBoundary agar shimmer tetap 60 FPS.
class SkeletonShimmer extends StatelessWidget {
  final Widget child;

  const SkeletonShimmer({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: child
          .animate(onPlay: (c) => c.repeat())
          .shimmer(
            duration: 1250.ms,
            color: AppColors.isDark
                ? Colors.white.withOpacity(0.10)
                : Colors.white.withOpacity(0.65),
          ),
    );
  }
}
