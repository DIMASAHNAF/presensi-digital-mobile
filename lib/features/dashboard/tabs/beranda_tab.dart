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
import '../../../core/services/theme_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ios_primitives.dart';
import '../dialogs/classmate_detail_dialog.dart';
import '../dialogs/edit_profile_dialog.dart';
import '../dialogs/notification_sheet.dart';
import '../widgets/campus_map_widget.dart';
import '../widgets/jadwal_pelajaran_widget.dart';

//  BERANDA TAB — Minimalist iOS 18 Open-Canvas + Unified Hero Sheet
//  • Compact Open Greeting Bar (StudentAvatar + Quick Theme Switch + Bell)
//  • Unified Hero Attendance Card (Status + Map + CTA + Integrated Standing & Actions)
//  • Open-Canvas Teman Sekelas Story Strip + Open-Canvas Left-Rail Jadwal Pelajaran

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
          // 1. Minimalist Open Greeting Bar
          _buildCompactGreetingHeader(user)
              .animate()
              .fadeIn(duration: 240.ms, curve: Curves.easeOutCubic),

          const SizedBox(height: 12),

          // 2. Unified Hero Card — Presensi Hari Ini, Live Map & Integrated Standing Strip
          _buildPresensiCard(user, sesi, hasSesi, sudahHadir)
              .animate()
              .fadeIn(duration: 280.ms, delay: 30.ms, curve: Curves.easeOutCubic)
              .slideY(
                begin: 0.02,
                end: 0,
                duration: 280.ms,
                delay: 30.ms,
                curve: Curves.easeOutCubic,
              ),

          // 3. Open-Canvas Teman Sekelas Horizontal Strip (No Wrapping Box)
          if (widget.data.temanSekelas.isNotEmpty) ...[
            const SizedBox(height: 20),
            _buildTemanSekelasStoryRow(user)
                .animate()
                .fadeIn(
                    duration: 280.ms, delay: 70.ms, curve: Curves.easeOutCubic),
          ],

          const SizedBox(height: 20),

          // 4. Open-Canvas Jadwal Header + Inset-Grouped Left-Rail Timeline
          JadwalPelajaranWidget(
            activeSession: sesi,
            namaKelas: user.kelas,
            sudahHadir: sudahHadir,
            jadwal: widget.data.jadwal,
          )
              .animate()
              .fadeIn(
                  duration: 280.ms, delay: 110.ms, curve: Curves.easeOutCubic),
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
            size: 42,
            fontSize: 14,
            dotColor: user.isFaceEnrolled
                ? AppColors.success
                : AppColors.warning,
            dotBorderColor: AppColors.background,
          ),
        ),

        const SizedBox(width: 11),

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
              const SizedBox(height: 2),
              Row(
                children: [
                  if (user.isFaceEnrolled)
                    PulsingDot(color: AppColors.success, size: 6)
                  else
                    Container(
                      width: 6,
                      height: 6,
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
                        fontSize: 11.5,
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

        const SizedBox(width: 8),

        // Minimal Quick iOS Theme Switcher + Notification Bell
        const _QuickThemeToggle(),
        const SizedBox(width: 8),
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
          // Top Row: Clean Open-Type Session Status (No Boxed Badge) + Isolated 60fps Clock
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (hasSesi && !sudahHadir)
                        PulsingDot(color: AppColors.brandTint, size: 7)
                      else
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: hasSesi
                                ? AppColors.success
                                : AppColors.warningText,
                            shape: BoxShape.circle,
                          ),
                        ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          hasSesi
                              ? (sudahHadir
                                  ? 'Presensi Tercatat'
                                  : 'Sesi Presensi Aktif')
                              : 'Di Luar Jam Presensi',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: hasSesi
                                ? (sudahHadir
                                    ? AppColors.success
                                    : AppColors.brandTint)
                                : AppColors.warningText,
                          ),
                        ),
                      ),
                    ],
                  ),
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

          // Integrated Minimalist Standing + Utility Action Strip (No Extra Bento Card-itis)
          _buildIntegratedStandingStrip(),
        ],
      ),
    );
  }

  /// Concise integrated footer inside Hero card replacing redundant boxed bento tiles.
  Widget _buildIntegratedStandingStrip() {
    final stats = widget.data.stats;
    final pctColor = AppColors.attendanceStatusColor(stats.persentase);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        Divider(height: 0.8, thickness: 0.6, color: AppColors.separator),
        const SizedBox(height: 12),

        // Tappable Attendance Summary Strip -> Opens Kehadiran Tab
        TactileScale(
          pressedScale: 0.985,
          onTap: widget.onOpenKehadiran,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'KEHADIRAN SEMESTER',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted,
                        letterSpacing: 0.55,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${stats.persentase}%',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: pctColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 3),
                  Icon(
                    LucideIcons.chevronRight,
                    size: 13.5,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
              const SizedBox(height: 7),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  height: 5,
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
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Compact Rekap & Panduan Minimal Tinted Pills (Zero Izin Button)
        Row(
          children: [
            Expanded(
              child: _buildMinimalUtilityPill(
                icon: LucideIcons.fileBarChart2,
                label: 'Rekap',
                color: AppColors.brandTint,
                backgroundColor: AppColors.infoBg,
                onTap: widget.onOpenRekap,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildMinimalUtilityPill(
                icon: LucideIcons.bookOpen,
                label: 'Panduan',
                color: AppColors.warningText,
                backgroundColor: AppColors.warningBg,
                onTap: () {
                  if (widget.onOpenPanduan != null) {
                    widget.onOpenPanduan!();
                  }
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMinimalUtilityPill({
    required IconData icon,
    required String label,
    required Color color,
    required Color backgroundColor,
    required VoidCallback onTap,
  }) {
    return TactileScale(
      onTap: onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15.5, color: color),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ],
        ),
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

  /// Open-Canvas Teman Sekelas Story Strip (Zero Outer Box Clutter)
  Widget _buildTemanSekelasStoryRow(UserModel user) {
    final list = widget.data.temanSekelas;
    if (list.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IosSectionHeader(
          title: 'TEMAN SEKELAS (${list.length})',
          actionLabel: 'Lihat Semua',
          onAction: widget.onOpenTeman,
        ),

        const SizedBox(height: 10),

        SizedBox(
          height: 82,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: list.length + 1,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              if (index == 0) {
                return TactileScale(
                  onTap: _openEditProfile,
                  child: SizedBox(
                    width: 60,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.infoBg,
                            border: Border.all(
                              color: AppColors.brandTint.withOpacity(0.55),
                              width: 1.2,
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              LucideIcons.edit3,
                              color: AppColors.brandTint,
                              size: 17,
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
                          : AppColors.separator;

              return TactileScale(
                onTap: () {
                  ClassmateDetailDialog.show(
                    context,
                    classmate: friend,
                    kelasNama: user.kelas,
                  );
                },
                child: SizedBox(
                  width: 60,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      StudentAvatar(
                        imageUrl: avatarUrl,
                        name: friend.nama,
                        size: 50,
                        fontSize: 13,
                        ringColor: ringColor,
                        ringWidth: isHadir ? 2.0 : 1.0,
                        ringPadding: 2,
                        dotColor:
                            (isHadir || isIzin || isSakit) ? ringColor : null,
                        dotBorderColor: AppColors.background,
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
    );
  }
}

class _QuickThemeToggle extends StatelessWidget {
  const _QuickThemeToggle();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeService.mode,
      builder: (context, mode, _) {
        final isDark = mode == ThemeMode.dark ||
            (mode == ThemeMode.system &&
                MediaQuery.of(context).platformBrightness == Brightness.dark);
        return TactileScale(
          key: const ValueKey('quick_theme_toggle'),
          onTap: () {
            HapticFeedback.selectionClick();
            ThemeService.set(isDark ? ThemeMode.light : ThemeMode.dark);
          },
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.separator.withOpacity(0.6),
                width: 0.5,
              ),
            ),
            child: Icon(
              isDark ? LucideIcons.sun : LucideIcons.moonStar,
              size: 16.5,
              color: isDark ? AppColors.warning : AppColors.textSecondary,
            ),
          ),
        );
      },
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
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.separator.withOpacity(0.6),
                width: 0.5,
              ),
            ),
            child: Icon(
              LucideIcons.bell,
              size: 16.5,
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
