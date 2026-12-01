import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_version.dart';
import '../../../core/services/theme_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ios_primitives.dart';
import 'device_dialog.dart';

/// Figcraft 17A — Keamanan, Tampilan & Info Teknis Sheet.
class InfoTeknisDialog extends StatelessWidget {
  const InfoTeknisDialog({super.key});

  static Future<void> show(BuildContext context) {
    HapticFeedback.lightImpact();
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const InfoTeknisDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.86,
      ),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppColors.radiusSheet),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const IosSheetGrabber(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Keamanan & Info Teknis',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textMain,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                TactileScale(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.separator),
                    ),
                    child: Icon(
                      CupertinoIcons.xmark,
                      size: 14,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                18,
                0,
                18,
                MediaQuery.of(context).padding.bottom + 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sectionLabel('TAMPILAN APLIKASI'),
                  const SizedBox(height: 8),
                  ValueListenableBuilder<ThemeMode>(
                    valueListenable: ThemeService.mode,
                    builder: (context, mode, _) => Container(
                      decoration: AppColors.cardDecoration(radius: 16),
                      child: Column(
                        children: [
                          _themeRow(
                            context,
                            icon: CupertinoIcons.device_phone_portrait,
                            label: 'Ikuti Sistem',
                            selected: mode == ThemeMode.system,
                            onTap: () => ThemeService.set(ThemeMode.system),
                          ),
                          Divider(
                              height: 1,
                              indent: 52,
                              color: AppColors.separator),
                          _themeRow(
                            context,
                            icon: CupertinoIcons.sun_max_fill,
                            label: 'Mode Terang',
                            selected: mode == ThemeMode.light,
                            onTap: () => ThemeService.set(ThemeMode.light),
                          ),
                          Divider(
                              height: 1,
                              indent: 52,
                              color: AppColors.separator),
                          _themeRow(
                            context,
                            icon: CupertinoIcons.moon_stars_fill,
                            label: 'Mode Gelap (OLED)',
                            selected: mode == ThemeMode.dark,
                            onTap: () => ThemeService.set(ThemeMode.dark),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _sectionLabel('IKATAN PERANGKAT'),
                  const SizedBox(height: 8),
                  Container(
                    decoration: AppColors.cardDecoration(radius: 16),
                    child: TactileScale(
                      onTap: () {
                        Navigator.of(context).pop();
                        DeviceDialog.show(context);
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            IosIconSquircle(
                              icon: CupertinoIcons.device_phone_portrait,
                              color: AppColors.primaryIndigo,
                              backgroundColor: AppColors.indigoBg,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Kelola Ikatan Perangkat',
                                    style: GoogleFonts.inter(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textMain,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Cek status tautan perangkat resmi untuk presensi',
                                    style: GoogleFonts.inter(
                                      fontSize: 11.5,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              CupertinoIcons.chevron_right,
                              size: 14,
                              color: AppColors.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _sectionLabel('INFO TEKNIS'),
                  const SizedBox(height: 8),
                  Container(
                    decoration: AppColors.cardDecoration(radius: 16),
                    child: Column(
                      children: [
                        _infoRow(
                          icon: CupertinoIcons.info_circle_fill,
                          color: AppColors.brandTint,
                          bg: AppColors.infoBg,
                          title: 'Versi Aplikasi',
                          subtitle:
                              'v$kAppVersionName (Build $kAppBuild) • Rilis resmi sekolah',
                        ),
                        Divider(
                            height: 1, indent: 60, color: AppColors.separator),
                        _infoRow(
                          icon: CupertinoIcons.checkmark_shield_fill,
                          color: AppColors.success,
                          bg: AppColors.successBg,
                          title: 'Sistem Verifikasi',
                          subtitle:
                              'Biometrik wajah 512-D, geofencing kampus, dan WiFi resmi sekolah.',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Co-branding footer
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset(
                        'assets/images/logo.png',
                        height: 22,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                      Container(
                        width: 1,
                        height: 16,
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                        color: AppColors.separator,
                      ),
                      const KolaborasiSumutLogo(height: 20),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: AppColors.textMuted,
          letterSpacing: 0.7,
        ),
      ),
    );
  }

  Widget _themeRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return TactileScale(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? AppColors.brandTint : AppColors.textMuted,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppColors.brandTint : AppColors.textMain,
                ),
              ),
            ),
            if (selected)
              Icon(
                CupertinoIcons.checkmark_alt,
                size: 18,
                color: AppColors.brandTint,
              ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow({
    required IconData icon,
    required Color color,
    required Color bg,
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IosIconSquircle(icon: icon, color: color, backgroundColor: bg),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMain,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.textMuted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
