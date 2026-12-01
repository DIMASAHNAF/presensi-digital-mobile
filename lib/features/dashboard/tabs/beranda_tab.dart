import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/models/dashboard_full_model.dart';
import '../../../../core/models/session_model.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/services/location_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ios_primitives.dart';
import '../dialogs/classmate_detail_dialog.dart';
import '../dialogs/edit_profile_dialog.dart';
import '../dialogs/notification_sheet.dart';
import '../widgets/campus_map_widget.dart';
import '../widgets/jadwal_pelajaran_widget.dart';

//  BERANDA TAB — Enterprise iOS 18 High-Craft Layout
//  • Compact Greeting Bar (StudentAvatar + Pulsing Status + Lucide Bell)
//  • Hero Presensi Hari Ini Card + Real Google Maps + Bouncing GPS Pin + 60fps Clock
//  • Asymmetric High-Signal Bento Row (Semester Attendance % + Rekap & Panduan)
//  • Teman Sekelas Story Strip + Left-Rail Timeline Jadwal Pelajaran

class BerandaTab extends StatefulWidget {
  final DashboardFullModel data;
  final GeofenceResult? geofenceResult;
  final ValueListenable<GeofenceResult?>? geofenceListenable;
  final ValueListenable<String>? clockListenable;
  final bool isRefreshingLocation;
  final String currentTimeWIB;
  final VoidCallback onOpenScanner;
  final VoidCallback? onOpenEnrollment;
  final VoidCallback onOpenRekap;
  final VoidCallback onOpenKehadiran;
  final VoidCallback onOpenTeman;
  final VoidCallback? onOpenPanduan;
  final VoidCallback? onRefreshLocation;
  final ValueChanged<UserModel> onProfileUpdated;

  const BerandaTab({
    super.key,
    required this.data,
    required this.geofenceResult,
    this.geofenceListenable,
    this.clockListenable,
    this.isRefreshingLocation = false,
    required this.currentTimeWIB,
    required this.onOpenScanner,
    this.onOpenEnrollment,
    required this.onOpenRekap,
    required this.onOpenKehadiran,
    required this.onOpenTeman,
    this.onOpenPanduan,
    this.onRefreshLocation,
    required this.onProfileUpdated,
  });

  @override
  State<BerandaTab> createState() => _BerandaTabState();
}

class _BerandaTabState extends State<BerandaTab> {
  void _openEditProfile() {
    HapticFeedback.lightImpact();
    EditProfileDialog.show(
      context,
      user: widget.data.user,
      onProfileUpdated: widget.onProfileUpdated,
    );
  }

  String _formatAvatarUrl(String? path) => ApiConstants.resolveStorageUrl(path);

  static String _toTitleCase(String text) {
    if (text.isEmpty) return text;
    return text.split(' ').map((word) {
      if (word.isEmpty) return '';
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.data.user;
    final hasSesi = widget.data.hasSesi;
    final sudahHadir = widget.data.sudahHadir;
    final sesi = widget.data.sesi;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 118),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Greeting Bar
          _buildCompactGreetingHeader(user)
              .animate()
              .fadeIn(duration: 260.ms, curve: Curves.easeOutCubic),

          const SizedBox(height: 14),

          // 2. Hero Card — Presensi Hari Ini & Live Campus Map
          _buildPresensiCard(user, sesi, hasSesi, sudahHadir)
              .animate()
              .fadeIn(duration: 300.ms, delay: 40.ms, curve: Curves.easeOutCubic)
              .slideY(
                begin: 0.025,
                end: 0,
                duration: 300.ms,
                delay: 40.ms,
                curve: Curves.easeOutCubic,
              ),

          const SizedBox(height: 14),

          // 3. Asymmetric High-Signal Bento Row (Kehadiran % + Rekap & Panduan)
          _buildAsymmetricBento()
              .animate()
              .fadeIn(duration: 300.ms, delay: 80.ms, curve: Curves.easeOutCubic),

          // 4. Teman Sekelas Hari Ini (Horizontal Story Strip)
          if (widget.data.temanSekelas.isNotEmpty) ...[
            const SizedBox(height: 14),
            _buildTemanSekelasStoryRow(user)
                .animate()
                .fadeIn(
                    duration: 300.ms, delay: 110.ms, curve: Curves.easeOutCubic),
          ],

          const SizedBox(height: 14),

          // 5. Jadwal Pelajaran Mingguan
          JadwalPelajaranWidget(
            activeSession: sesi,
            namaKelas: user.kelas,
            sudahHadir: sudahHadir,
            jadwal: widget.data.jadwal,
          )
              .animate()
              .fadeIn(
                  duration: 300.ms, delay: 140.ms, curve: Curves.easeOutCubic),
        ],
      ),
    );
  }

  Widget _buildCompactGreetingHeader(UserModel user) {
    final avatarUrl = _formatAvatarUrl(user.avatar);
    final namaClean = _toTitleCase(user.nama);

    return Row(
      children: [
        TactileScale(
          onTap: _openEditProfile,
          child: StudentAvatar(
            imageUrl: avatarUrl,
            name: user.nama,
            size: 46,
            fontSize: 15,
            dotColor: user.isFaceEnrolled
                ? AppColors.success
                : AppColors.warning,
            dotBorderColor: AppColors.background,
          ),
        ),

        const SizedBox(width: 12),

        // Greeting & Biometric Status
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Halo, $namaClean',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMain,
                  letterSpacing: -0.35,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  if (user.isFaceEnrolled)
                    PulsingDot(color: AppColors.success, size: 6.5)
                  else
                    Container(
                      width: 6.5,
                      height: 6.5,
                      decoration: BoxDecoration(
                        color: AppColors.warning,
                        shape: BoxShape.circle,
                      ),
                    ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      user.isFaceEnrolled
                          ? 'Wajah terdaftar • ${user.kelas}'
                          : 'Belum rekam wajah • ${user.kelas}',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: user.isFaceEnrolled
                            ? AppColors.success
                            : AppColors.warningText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(width: 10),

        // Notification Bell
        _NotificationBell(
          onTap: () {
            HapticFeedback.lightImpact();
            NotificationSheet.show(context);
          },
        ),
      ],
    );
  }

  Widget _buildPresensiCard(
    UserModel user,
    SessionDetail? sesi,
    bool hasSesi,
    bool sudahHadir,
  ) {
    final now = DateTime.now();
    const hari = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const bulan = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final tglStr =
        '${hari[now.weekday - 1]}, ${now.day} ${bulan[now.month - 1]} ${now.year}';

    return Container(
      decoration: AppColors.cardDecoration(radius: 22, elevated: true),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Row: Session Status Pill + Isolated 60fps Live WIB Clock
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: IosStatusPill(
                  label: hasSesi
                      ? (sudahHadir
                          ? 'Presensi Tercatat'
                          : 'Sesi Presensi Aktif')
                      : 'Di Luar Jam Presensi',
                  showDot: true,
                  pulseDot: hasSesi && !sudahHadir,
                  color: hasSesi
                      ? (sudahHadir ? AppColors.success : AppColors.brandTint)
                      : AppColors.warningText,
                  backgroundColor: hasSesi
                      ? (sudahHadir ? AppColors.successBg : AppColors.infoBg)
                      : AppColors.warningBg,
                ),
              ),
              const SizedBox(width: 8),
              _buildIsolatedClock(sesi?.jamSelesai, hasSesi),
            ],
          ),

          const SizedBox(height: 10),

          // Class & Date Row
          Text(
            user.kelas,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.textMain,
              letterSpacing: -0.4,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            tglStr,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),

          const SizedBox(height: 14),

          // Live Interactive Campus Geofence Map
          CampusMapWidget(
            geofencing: widget.data.geofencing,
            geofenceResult: widget.geofenceResult,
            geofenceListenable: widget.geofenceListenable,
            isRefreshingLocation: widget.isRefreshingLocation,
            onRefreshLocation: widget.onRefreshLocation,
            onBadgeTap: _handleMapBadgeTap,
            onOpenGoogleMaps: _openGoogleMaps,
          ),

          const SizedBox(height: 14),

          // Primary CTA Area
          if (!hasSesi) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.separator),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      IosIconSquircle(
                        icon: LucideIcons.clock,
                        color: AppColors.warning,
                        backgroundColor: AppColors.warningBg,
                        size: 38,
                        iconSize: 18,
                        radius: 11,
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Presensi Hari Ini Belum Dibuka',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textMain,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Presensi pagi dibuka setiap hari sekolah pukul 06:30 – 07:30 WIB.',
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                height: 1.38,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          LucideIcons.clock,
                          size: 15,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          'Belum Ada Sesi Aktif',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ] else if (sudahHadir) ...[
            Container(
              padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 14),
              decoration: BoxDecoration(
                color: AppColors.successBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.successBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    LucideIcons.checkCircle2,
                    size: 18,
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Sudah Presensi Hari Ini',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.success,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (!user.isFaceEnrolled) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.warningBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IosStatusPill(
                      label: 'Perlu Aktivasi Wajah',
                      icon: LucideIcons.scanFace,
                      color: AppColors.warningText,
                      backgroundColor: AppColors.warningBg,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Rekam wajah dulu sebelum melakukan presensi pertama.',
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMain,
                    ),
                  ),
                  const SizedBox(height: 12),
                  IosPrimaryButton(
                    label: 'Rekam Wajah Sekarang',
                    icon: LucideIcons.scanFace,
                    height: 48,
                    onPressed: widget.onOpenEnrollment ?? widget.onOpenScanner,
                  ),
                ],
              ),
            ),
          ] else ...[
            IosPrimaryButton(
              label: 'Buka Kamera & Scan Wajah',
              icon: LucideIcons.scanFace,
              height: 50,
              onPressed: widget.onOpenScanner,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildIsolatedClock(String? jamSelesai, bool hasSesi) {
    final listenable = widget.clockListenable;
    if (listenable != null) {
      return ValueListenableBuilder<String>(
        valueListenable: listenable,
        builder: (_, liveTime, __) => _SessionClock(
          nowLabel: liveTime.isNotEmpty ? liveTime : widget.currentTimeWIB,
          jamSelesai: jamSelesai,
          hasSesi: hasSesi,
        ),
      );
    }
    return _SessionClock(
      nowLabel: widget.currentTimeWIB,
      jamSelesai: jamSelesai,
      hasSesi: hasSesi,
    );
  }

  Future<void> _openGoogleMaps() async {
    final geoCfg = widget.data.geofencing;
    final lat = geoCfg?.latitude ?? ApiConstants.defaultSchoolLat;
    final lng = geoCfg?.longitude ?? ApiConstants.defaultSchoolLng;
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
    );
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  Future<void> _handleMapBadgeTap() async {
    HapticFeedback.lightImpact();
    final issue = widget.geofenceResult?.issue ?? LocationIssue.none;
    if (issue == LocationIssue.serviceDisabled) {
      await LocationService.openLocationSettings();
      return;
    }
    if (issue == LocationIssue.permissionDeniedForever) {
      await LocationService.openAppSettings();
      return;
    }
    if (widget.onRefreshLocation != null) {
      widget.onRefreshLocation!();
    }
  }

  /// Asymmetric High-Signal Bento Row (replaces repetitive 4-box pastel squircle grid).
  /// Left (60%): Live Semester Attendance Ratio Card -> taps to Kehadiran tab.
  /// Right (40%): Two stacked contextual utility tiles (Rekap + Panduan). Zero Izin button.
  Widget _buildAsymmetricBento() {
    final stats = widget.data.stats;
    final pctColor = AppColors.attendanceStatusColor(stats.persentase);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Left: High-Signal Semester Attendance Bento Card
          Expanded(
            flex: 6,
            child: TactileScale(
              onTap: widget.onOpenKehadiran,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: AppColors.cardDecoration(radius: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'KEHADIRAN SEMESTER',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textMuted,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        Icon(
                          LucideIcons.chevronRight,
                          size: 14,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '${stats.persentase}%',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: pctColor,
                            letterSpacing: -0.9,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            stats.persentase >= 75 ? 'Memenuhi' : 'Perlu naik',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: pctColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: SizedBox(
                        height: 6,
                        child: Row(
                          children: [
                            if (stats.hadir > 0)
                              Expanded(
                                flex: stats.hadir,
                                child: Container(color: AppColors.success),
                              ),
                            if (stats.izin > 0)
                              Expanded(
                                flex: stats.izin,
                                child: Container(color: AppColors.warning),
                              ),
                            if (stats.sakit > 0)
                              Expanded(
                                flex: stats.sakit,
                                child: Container(color: AppColors.info),
                              ),
                            if (stats.alpa > 0)
                              Expanded(
                                flex: stats.alpa,
                                child: Container(color: AppColors.danger),
                              ),
                            if (stats.total == 0)
                              Expanded(
                                child: Container(color: AppColors.surfaceMuted),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${stats.hadir} Hadir • ${stats.total} Sesi',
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
              ),
            ),
          ),

          const SizedBox(width: 10),

          // Right: Stacked Contextual Action Tiles
          Expanded(
            flex: 4,
            child: Column(
              children: [
                Expanded(
                  child: _buildBentoActionTile(
                    icon: LucideIcons.fileBarChart2,
                    label: 'Rekap',
                    subtitle: 'Laporan',
                    accentColor: AppColors.brandTint,
                    accentBg: AppColors.infoBg,
                    onTap: widget.onOpenRekap,
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: _buildBentoActionTile(
                    icon: LucideIcons.bookOpen,
                    label: 'Panduan',
                    subtitle: 'Aturan',
                    accentColor: AppColors.warning,
                    accentBg: AppColors.warningBg,
                    onTap: () {
                      if (widget.onOpenPanduan != null) {
                        widget.onOpenPanduan!();
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBentoActionTile({
    required IconData icon,
    required String label,
    required String subtitle,
    required Color accentColor,
    required Color accentBg,
    required VoidCallback onTap,
  }) {
    return TactileScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: AppColors.cardDecoration(radius: 16),
        child: Row(
          children: [
            IosIconSquircle(
              icon: icon,
              color: accentColor,
              backgroundColor: accentBg,
              size: 32,
              iconSize: 16,
              radius: 9,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textMain,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTemanSekelasStoryRow(UserModel user) {
    final list = widget.data.temanSekelas;
    if (list.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: AppColors.cardDecoration(radius: 18),
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        LucideIcons.users,
                        size: 16,
                        color: AppColors.brandTint,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: RichText(
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          text: TextSpan(
                            text: 'Teman Sekelas ',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textMain,
                            ),
                            children: [
                              TextSpan(
                                text: '(${list.length})',
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                TactileScale(
                  onTap: widget.onOpenTeman,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Lihat Semua',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandTint,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        LucideIcons.chevronRight,
                        size: 14,
                        color: AppColors.brandTint,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          SizedBox(
            height: 86,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: list.length + 1,
              separatorBuilder: (_, __) => const SizedBox(width: 11),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return TactileScale(
                    onTap: _openEditProfile,
                    child: SizedBox(
                      width: 64,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.infoBg,
                              border: Border.all(
                                color: AppColors.brandTint,
                                width: 1.4,
                              ),
                            ),
                            child: Center(
                              child: Icon(
                                LucideIcons.edit3,
                                color: AppColors.brandTint,
                                size: 18,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Profilku',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.brandTint,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final friend = list[index - 1];
                final isHadir = friend.statusHariIni.toLowerCase() == 'hadir';
                final isIzin = friend.statusHariIni.toLowerCase() == 'izin';
                final isSakit = friend.statusHariIni.toLowerCase() == 'sakit';
                final avatarUrl = _formatAvatarUrl(friend.avatar);
                final shortName = friend.nama.trim().split(' ').first;

                final Color ringColor = isHadir
                    ? AppColors.success
                    : isIzin
                        ? AppColors.warning
                        : isSakit
                            ? AppColors.info
                            : AppColors.surfaceMuted;

                return TactileScale(
                  onTap: () {
                    ClassmateDetailDialog.show(
                      context,
                      classmate: friend,
                      kelasNama: user.kelas,
                    );
                  },
                  child: SizedBox(
                    width: 64,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StudentAvatar(
                          imageUrl: avatarUrl,
                          name: friend.nama,
                          size: 52,
                          fontSize: 13,
                          ringColor: ringColor,
                          ringWidth: isHadir ? 2.2 : 1.3,
                          ringPadding: 2,
                          dotColor: (isHadir || isIzin || isSakit)
                              ? ringColor
                              : null,
                          dotBorderColor: AppColors.surface,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _toTitleCase(shortName),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationBell extends StatefulWidget {
  final VoidCallback onTap;
  const _NotificationBell({required this.onTap});

  @override
  State<_NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<_NotificationBell> {
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final n = await NotificationService.unreadCount();
    if (mounted) setState(() => _unread = n);
  }

  @override
  Widget build(BuildContext context) {
    return TactileScale(
      onTap: () async {
        widget.onTap();
        await Future.delayed(const Duration(milliseconds: 2200));
        _check();
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.separator,
                width: 0.9,
              ),
            ),
            child: Icon(
              LucideIcons.bell,
              size: 18,
              color: AppColors.brandTint,
            ),
          ),
          if (_unread > 0)
            Positioned(
              top: -2,
              right: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                constraints: const BoxConstraints(minWidth: 17),
                decoration: BoxDecoration(
                  color: AppColors.danger,
                  borderRadius: const BorderRadius.all(Radius.circular(9)),
                  border: Border.all(color: AppColors.background, width: 1.5),
                ),
                child: Text(
                  _unread > 9 ? '9+' : '$_unread',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SessionClock extends StatelessWidget {
  final String nowLabel;
  final String? jamSelesai;
  final bool hasSesi;

  const _SessionClock({
    required this.nowLabel,
    this.jamSelesai,
    required this.hasSesi,
  });

  int? _minutesLeft() {
    final js = jamSelesai;
    if (js == null || js.isEmpty) return null;
    final parts = js.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    final now = DateTime.now().toUtc().add(const Duration(hours: 7));
    final end = DateTime(now.year, now.month, now.day, h, m);
    final diff = end.difference(now).inMinutes;
    return diff >= 0 ? diff : null;
  }

  @override
  Widget build(BuildContext context) {
    final left = hasSesi ? _minutesLeft() : null;
    final closingSoon = left != null && left <= 10;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          nowLabel.isEmpty ? '--:--:-- WIB' : nowLabel,
          style: GoogleFonts.jetBrainsMono(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textMain,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (left != null) ...[
          const SizedBox(height: 3),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: closingSoon ? AppColors.dangerBg : AppColors.warningBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              left <= 0 ? 'Sesi ditutup' : 'Tutup dalam $left mnt',
              style: GoogleFonts.inter(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: closingSoon ? AppColors.danger : AppColors.warningText,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
