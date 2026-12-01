import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/models/dashboard_full_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ios_primitives.dart';
import '../tabs/profil_tab.dart';

//  REKAP KEHADIRAN DIALOG — Minimalist iOS 18 Sheet

class RekapKehadiranDialog extends StatelessWidget {
  final DashboardFullModel data;

  const RekapKehadiranDialog({super.key, required this.data});

  static void show(BuildContext context, {required DashboardFullModel data}) {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RekapKehadiranDialog(data: data),
    );
  }

  static String _toTitleCase(String text) {
    if (text.isEmpty) return text;
    return text.trim().split(RegExp(r'\s+')).map((word) {
      if (word.isEmpty) return '';
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final stats = data.stats;
    final user = data.user;
    final radiusM = data.geofencing?.radiusMeters.toInt() ?? 120;

    final pctColor = AppColors.attendanceStatusColor(stats.persentase);
    final pctBg = AppColors.attendanceStatusBg(stats.persentase);
    final hasPhone = user.noHpOrtu != null && user.noHpOrtu!.isNotEmpty;

    return IosSheetContainer(
      title: 'Rekap Presensi',
      subtitle: 'Ringkasan semester • ${user.kelas}',
      maxHeightFactor: 0.84,
      bodyPadding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        MediaQuery.of(context).padding.bottom + 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Clean Summary Card with Hairline 4-Column Metric Bar
          Container(
            padding: const EdgeInsets.all(18),
            decoration: AppColors.cardDecoration(radius: 20, elevated: true),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _toTitleCase(user.nama),
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textMain,
                              letterSpacing: -0.25,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'NISN ${user.nisn} • ${user.kelas}',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 6),
                      decoration: BoxDecoration(
                        color: pctBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${stats.persentase}%',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: pctColor,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),
                Divider(height: 0.8, thickness: 0.6, color: AppColors.separator),
                const SizedBox(height: 14),

                // Hairline-divided 4-column metric bar (no 2x2 boxed sub-tiles)
                IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildMetricCell(
                          'Hadir',
                          '${stats.hadir}',
                          AppColors.success,
                        ),
                      ),
                      VerticalDivider(
                          width: 1, thickness: 0.6, color: AppColors.separator),
                      Expanded(
                        child: _buildMetricCell(
                          'Izin',
                          '${stats.izin}',
                          AppColors.warningText,
                        ),
                      ),
                      VerticalDivider(
                          width: 1, thickness: 0.6, color: AppColors.separator),
                      Expanded(
                        child: _buildMetricCell(
                          'Sakit',
                          '${stats.sakit}',
                          AppColors.brandTint,
                        ),
                      ),
                      VerticalDivider(
                          width: 1, thickness: 0.6, color: AppColors.separator),
                      Expanded(
                        child: _buildMetricCell(
                          'Alpa',
                          '${stats.alpa}',
                          AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // 2. Notifikasi WhatsApp Orang Tua (Clean Inset Row)
          const IosSectionHeader(title: 'NOTIFIKASI ORANG TUA'),
          const SizedBox(height: 8),
          IosInsetGroupedList(
            radius: 16,
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                child: Row(
                  children: [
                    const WhatsAppBrandIcon(size: 34),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Notifikasi WhatsApp Orang Tua',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textMain,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            hasPhone
                                ? 'Terkirim otomatis ke ${user.noHpOrtu}'
                                : 'Belum diatur. Lengkapi di menu Profil.',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (hasPhone) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.successBg,
                          borderRadius:
                              BorderRadius.circular(AppColors.radiusPill),
                        ),
                        child: Text(
                          'Aktif',
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.success,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // 3. Ketentuan Presensi (Clean Apple Inset-Grouped Rows, 07.30 WIB policy preserved)
          const IosSectionHeader(title: 'KETENTUAN PRESENSI'),
          const SizedBox(height: 8),
          IosInsetGroupedList(
            radius: 16,
            dividerIndent: 44,
            children: [
              _buildRuleRow(
                icon: LucideIcons.clock,
                title: 'Presensi Pagi',
                desc: 'Tepat waktu pukul 06.30 - 07.30 WIB',
              ),
              _buildRuleRow(
                icon: LucideIcons.mapPin,
                title: 'Area Sekolah',
                desc: 'Radius ${radiusM}m atau jaringan WiFi resmi sekolah',
              ),
              _buildRuleRow(
                icon: LucideIcons.users,
                title: 'Izin & Sakit',
                desc: 'Diajukan oleh Orang Tua kepada Wali Kelas',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCell(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Column(
        children: [
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRuleRow({
    required IconData icon,
    required String title,
    required String desc,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1.5),
            child: Icon(icon, size: 16, color: AppColors.brandTint),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: RichText(
              text: TextSpan(
                text: '$title: ',
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMain,
                  height: 1.4,
                ),
                children: [
                  TextSpan(
                    text: desc,
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
