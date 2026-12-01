import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_version.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ios_primitives.dart';

/// Figcraft 02 — Layar wajib update ketika build aplikasi < min_build dari server.
class ForceUpdateScreen extends StatelessWidget {
  final bool blocking;
  final String? storeUrl;
  const ForceUpdateScreen({super.key, this.blocking = true, this.storeUrl});

  static const String defaultAndroidStoreUrl =
      'https://play.google.com/store/apps/details?id=id.sch.smknegeri1beringin.presensi';
  static const String defaultIosDownloadUrl =
      'https://presensi.smknegeri1beringin.sch.id';

  static String resolveUpdateUrl({
    String? storeUrl,
    required TargetPlatform platform,
    required bool isWeb,
  }) {
    if (storeUrl != null && storeUrl.trim().isNotEmpty) {
      return storeUrl.trim();
    }
    if (!isWeb && platform == TargetPlatform.iOS) {
      return defaultIosDownloadUrl;
    }
    return defaultAndroidStoreUrl;
  }

  static String resolveButtonLabel({
    required TargetPlatform platform,
    required bool isWeb,
  }) {
    if (!isWeb && platform == TargetPlatform.iOS) {
      return 'Unduh Versi Terbaru';
    }
    return 'Buka Play Store';
  }

  @override
  Widget build(BuildContext context) {
    final updateUrl = resolveUpdateUrl(
      storeUrl: storeUrl,
      platform: defaultTargetPlatform,
      isWeb: kIsWeb,
    );
    final buttonLabel = resolveButtonLabel(
      platform: defaultTargetPlatform,
      isWeb: kIsWeb,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: AppColors.cardDecoration(
                      radius: 22,
                      elevated: true,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IosIconSquircle(
                          icon: CupertinoIcons.arrow_down_circle_fill,
                          color: AppColors.brandTint,
                          backgroundColor: AppColors.infoBg,
                          size: 64,
                          iconSize: 32,
                          radius: 18,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Perbarui Aplikasi',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textMain,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          blocking
                              ? 'Versi aplikasi Anda sudah tidak didukung. Perbarui untuk melanjutkan presensi.'
                              : 'Versi baru tersedia dengan peningkatan keamanan dan performa.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            height: 1.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 24),
                        IosPrimaryButton(
                          label: buttonLabel,
                          icon: CupertinoIcons.cloud_download_fill,
                          onPressed: () async {
                            final uri = Uri.tryParse(updateUrl);
                            if (uri != null) {
                              await launchUrl(
                                uri,
                                mode: LaunchMode.externalApplication,
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  )
                      .animate()
                      .fadeIn(duration: 360.ms, curve: Curves.easeOutCubic)
                      .slideY(begin: 0.04, end: 0, curve: Curves.easeOutCubic),
                  const Spacer(),
                  Text(
                    'Versi terpasang $kAppVersionName',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const KolaborasiSumutLogo(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
