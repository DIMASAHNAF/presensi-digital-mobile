import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/app_theme.dart';
import 'ios_primitives.dart';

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

/// Shared Beranda skeleton silhouette used by both instant launch and DashboardScreen.
class DashboardSkeletonView extends StatelessWidget {
  const DashboardSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SchoolBrandHeader(subtitle: 'Portal Siswa'),
        Expanded(
          child: SkeletonShimmer(
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      SkeletonBox(width: 46, height: 46, radius: 23),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SkeletonBox(width: 170, height: 15, radius: 7),
                            SizedBox(height: 6),
                            SkeletonBox(width: 120, height: 11, radius: 6),
                          ],
                        ),
                      ),
                      SkeletonBox(width: 40, height: 40, radius: 20),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: AppColors.cardDecoration(radius: 22),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            SkeletonBox(width: 130, height: 24, radius: 12),
                            SkeletonBox(width: 82, height: 16, radius: 6),
                          ],
                        ),
                        SizedBox(height: 10),
                        SkeletonBox(width: 116, height: 20, radius: 6),
                        SizedBox(height: 6),
                        SkeletonBox(width: 164, height: 12, radius: 6),
                        SizedBox(height: 14),
                        SkeletonBox(
                          width: double.infinity,
                          height: 196,
                          radius: 16,
                        ),
                        SizedBox(height: 14),
                        SkeletonBox(
                          width: double.infinity,
                          height: 50,
                          radius: 14,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 6,
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: AppColors.cardDecoration(radius: 18),
                            child: const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                SkeletonBox(width: 92, height: 10, radius: 5),
                                SizedBox(height: 10),
                                SkeletonBox(width: 68, height: 28, radius: 8),
                                SizedBox(height: 12),
                                SkeletonBox(
                                  width: double.infinity,
                                  height: 6,
                                  radius: 4,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 4,
                          child: Column(
                            children: [
                              Container(
                                height: 54,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                decoration:
                                    AppColors.cardDecoration(radius: 16),
                                child: const Row(
                                  children: [
                                    SkeletonBox(
                                      width: 28,
                                      height: 28,
                                      radius: 8,
                                    ),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: SkeletonBox(height: 12, radius: 6),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              Container(
                                height: 54,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                decoration:
                                    AppColors.cardDecoration(radius: 16),
                                child: const Row(
                                  children: [
                                    SkeletonBox(
                                      width: 28,
                                      height: 28,
                                      radius: 8,
                                    ),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: SkeletonBox(height: 12, radius: 6),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: AppColors.cardDecoration(radius: 18),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonBox(width: 145, height: 14, radius: 6),
                        SizedBox(height: 14),
                        SkeletonBox(
                          width: double.infinity,
                          height: 46,
                          radius: 10,
                        ),
                        SizedBox(height: 10),
                        SkeletonBox(
                          width: double.infinity,
                          height: 46,
                          radius: 10,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
