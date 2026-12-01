import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/models/dashboard_full_model.dart';
import '../../../core/services/location_service.dart';
import '../../../core/services/theme_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ios_primitives.dart';

/// iOS 18 Minimalist Panduan & Tampilan Sheet:
/// 1) Live iOS Theme / Appearance Switcher (Sistem / Terang / Gelap OLED)
/// 2) Live Check-In Readiness Diagnostics (Biometrik, GPS/WiFi, Sesi Hari Ini)
/// 3) Clean Inset-Grouped Official Rules of SMK Negeri 1 Beringin
class PanduanSheet extends StatelessWidget {
  final DashboardFullModel? data;
  final GeofenceResult? geofenceResult;
  final VoidCallback? onOpenEnrollment;
  final VoidCallback? onRefreshLocation;

  const PanduanSheet({
    super.key,
    this.data,
    this.geofenceResult,
    this.onOpenEnrollment,
    this.onRefreshLocation,
  });

  static Future<void> show(
    BuildContext context, {
    DashboardFullModel? data,
    GeofenceResult? geofenceResult,
    VoidCallback? onOpenEnrollment,
    VoidCallback? onRefreshLocation,
  }) {
    HapticFeedback.lightImpact();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PanduanSheet(
        data: data,
        geofenceResult: geofenceResult,
        onOpenEnrollment: onOpenEnrollment,
        onRefreshLocation: onRefreshLocation,
      ),
    );
  }

  String _themeDescription(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'iOS Terang';
      case ThemeMode.dark:
        return 'iOS Gelap OLED';
      case ThemeMode.system:
        return 'Ikuti Sistem';
    }
  }

  IconData _themeIcon(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return LucideIcons.sun;
      case ThemeMode.dark:
        return LucideIcons.moonStar;
      case ThemeMode.system:
        return LucideIcons.smartphone;
    }
  }

  @override
  Widget build(BuildContext context) {
    final radiusM = data?.geofencing?.radiusMeters.toInt() ?? 120;
    final user = data?.user;
    final enrolled = user?.isFaceEnrolled ?? false;
    final geo = geofenceResult;

    // Derive readiness status strings & semantic tones
    final bool gpsOk = geo != null &&
        !geo.isMocked &&
        (geo.geofencingDisabled || geo.verifiedByWifi || geo.isInside);
    final String gpsValue;
    final Color gpsColor;
    if (geo == null) {
      gpsValue = 'Mengunci GPS';
      gpsColor = AppColors.brandTint;
    } else if (geo.isMocked) {
      gpsValue = 'Fake GPS';
      gpsColor = AppColors.danger;
    } else if (geo.geofencingDisabled) {
      gpsValue = 'Area Bebas';
      gpsColor = AppColors.success;
    } else if (geo.verifiedByWifi) {
      gpsValue = 'WiFi Sekolah';
      gpsColor = AppColors.success;
    } else if (geo.isInside) {
      gpsValue = 'Area Valid • ${geo.distanceMeters.toStringAsFixed(0)}m';
      gpsColor = AppColors.success;
    } else if (geo.issue == LocationIssue.outsideArea) {
      gpsValue = 'Di Luar Area';
      gpsColor = AppColors.warningText;
    } else {
      gpsValue = 'Perlu Cek GPS';
      gpsColor = AppColors.warningText;
    }

    final bool hasSesi = data?.hasSesi ?? false;
    final bool sudahHadir = data?.sudahHadir ?? false;
    final String sesiValue = data == null
        ? 'Memuat...'
        : (sudahHadir
            ? 'Sudah Tercatat'
            : (hasSesi ? 'Sesi Aktif • 06:30–07:30' : 'Di Luar Jam Presensi'));
    final Color sesiColor = sudahHadir
        ? AppColors.success
        : (hasSesi ? AppColors.brandTint : AppColors.textMuted);

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeService.mode,
      builder: (context, mode, _) {
        final activeBrightness = Theme.of(context).brightness;
        return IosSheetContainer(
          title: 'Panduan & Tampilan',
          subtitle: 'SMK Negeri 1 Beringin • iOS Minimalis',
          bodyPadding: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            MediaQuery.of(context).padding.bottom + 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Live iOS Theme Selector inside Panduan
              const IosSectionHeader(title: 'TAMPILAN & TEMA iOS'),
              const SizedBox(height: 8),
              IosInsetGroupedList(
                dividerIndent: 16,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                    child: Row(
                      children: [
                        Icon(
                          _themeIcon(mode),
                          size: 17,
                          color: AppColors.brandTint,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Mode Tampilan Aktif',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMain,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 3.5),
                          decoration: BoxDecoration(
                            color: AppColors.infoBg,
                            borderRadius:
                                BorderRadius.circular(AppColors.radiusPill),
                          ),
                          child: Text(
                            '${_themeDescription(mode)}${mode == ThemeMode.system ? (activeBrightness == Brightness.dark ? ' (Gelap)' : ' (Terang)') : ''}',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.brandTint,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                    child: IosSegmentedControl<ThemeMode>(
                      segments: const {
                        ThemeMode.system: 'Sistem',
                        ThemeMode.light: 'Terang',
                        ThemeMode.dark: 'Gelap OLED',
                      },
                      selected: mode,
                      onChanged: (next) => ThemeService.set(next),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // 2. Live Interactive Readiness Diagnostics
              const IosSectionHeader(title: 'KESIAPAN PRESENSI SAAT INI'),
              const SizedBox(height: 8),
              IosInsetGroupedList(
                dividerIndent: 44,
                children: [
                  _buildStatusRow(
                    icon: enrolled
                        ? LucideIcons.checkCircle2
                        : LucideIcons.scanFace,
                    iconColor:
                        enrolled ? AppColors.success : AppColors.warning,
                    label: 'Biometrik Wajah',
                    value: enrolled ? 'Terdaftar' : 'Belum Rekam',
                    valueColor:
                        enrolled ? AppColors.success : AppColors.warningText,
                    actionHint: !enrolled && onOpenEnrollment != null
                        ? 'Rekam'
                        : null,
                    onTap: !enrolled && onOpenEnrollment != null
                        ? () {
                            Navigator.of(context).pop();
                            onOpenEnrollment!();
                          }
                        : null,
                  ),
                  _buildStatusRow(
                    icon: gpsOk ? LucideIcons.mapPin : LucideIcons.compass,
                    iconColor: gpsColor,
                    label: 'Lokasi & Zona Sekolah',
                    value: gpsValue,
                    valueColor: gpsColor,
                    actionHint:
                        !gpsOk && onRefreshLocation != null ? 'Perbarui' : null,
                    onTap: onRefreshLocation != null
                        ? () {
                            HapticFeedback.selectionClick();
                            onRefreshLocation!();
                          }
                        : null,
                  ),
                  _buildStatusRow(
                    icon: LucideIcons.clock,
                    iconColor: sesiColor,
                    label: 'Sesi Presensi Hari Ini',
                    value: sesiValue,
                    valueColor: sesiColor,
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // 3. Official SMKN 1 Beringin Attendance Rules (Single Flat Grouped List)
              const IosSectionHeader(title: 'ATURAN RESMI PRESENSI'),
              const SizedBox(height: 8),
              IosInsetGroupedList(
                dividerIndent: 44,
                children: [
                  _buildRuleRow(
                    icon: LucideIcons.clock,
                    title: 'Jam Tepat Waktu',
                    detail: 'Presensi pagi dibuka pukul 06:30 – 07:30 WIB.',
                  ),
                  _buildRuleRow(
                    icon: LucideIcons.mapPin,
                    title: 'Zona Sekolah',
                    detail:
                        'Pastikan berada di area sekolah (radius ${radiusM}m) atau WiFi resmi sekolah.',
                  ),
                  _buildRuleRow(
                    icon: LucideIcons.shieldCheck,
                    title: 'Anti-Fake GPS',
                    detail:
                        'Matikan aplikasi lokasi palsu (Mock Location) sebelum memindai.',
                  ),
                  _buildRuleRow(
                    icon: LucideIcons.scanFace,
                    title: 'Verifikasi Wajah 512-D',
                    detail:
                        'Hadapkan wajah lurus ke kamera dengan pencahayaan cukup.',
                  ),
                  _buildRuleRow(
                    icon: LucideIcons.users,
                    title: 'Pengajuan Izin & Sakit',
                    detail:
                        'Disampaikan langsung oleh Orang Tua kepada Wali Kelas.',
                  ),
                ],
              ),

              const SizedBox(height: 18),

              IosPrimaryButton(
                label: 'Mengerti',
                height: 48,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusRow({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    required Color valueColor,
    String? actionHint,
    VoidCallback? onTap,
  }) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11.5),
      child: Row(
        children: [
          Icon(icon, size: 17, color: iconColor),
          const SizedBox(width: 13),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textMain,
              ),
            ),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 175),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    actionHint != null ? actionHint : value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: actionHint != null
                          ? AppColors.brandTint
                          : valueColor,
                    ),
                  ),
                ),
                if (onTap != null) ...[
                  const SizedBox(width: 4),
                  Icon(
                    LucideIcons.chevronRight,
                    size: 14,
                    color: AppColors.textMuted,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return row;
    return TactileScale(pressedScale: 0.985, onTap: onTap, child: row);
  }

  Widget _buildRuleRow({
    required IconData icon,
    required String title,
    required String detail,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1.5),
            child: Icon(icon, size: 16.5, color: AppColors.brandTint),
          ),
          const SizedBox(width: 13.5),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMain,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    height: 1.38,
                    color: AppColors.textSecondary,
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
