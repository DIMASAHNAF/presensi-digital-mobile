import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/models/dashboard_full_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ios_primitives.dart';

class KehadiranTab extends StatefulWidget {
  final DashboardFullModel data;
  final VoidCallback? onOpenRekap;

  const KehadiranTab({
    super.key,
    required this.data,
    this.onOpenRekap,
  });

  @override
  State<KehadiranTab> createState() => _KehadiranTabState();
}

class _KehadiranTabState extends State<KehadiranTab> {
  String _selectedFilter = 'Semua';
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stats = widget.data.stats;
    final riwayatRaw = widget.data.riwayat;

    final hadirCount = riwayatRaw
        .where((i) => (i['status'] ?? '').toString().toLowerCase() == 'hadir')
        .length;
    final izinCount = riwayatRaw
        .where((i) => (i['status'] ?? '').toString().toLowerCase() == 'izin')
        .length;
    final sakitCount = riwayatRaw
        .where((i) => (i['status'] ?? '').toString().toLowerCase() == 'sakit')
        .length;
    final alpaCount = riwayatRaw.where((i) {
      final s = (i['status'] ?? '').toString().toLowerCase();
      return s == 'alpa' || s == 'alpha';
    }).length;

    final filteredList = riwayatRaw.where((item) {
      final status = (item['status'] ?? '').toString().toLowerCase();
      if (_selectedFilter == 'Hadir' && status != 'hadir') return false;
      if (_selectedFilter == 'Izin' && status != 'izin') return false;
      if (_selectedFilter == 'Sakit' && status != 'sakit') return false;
      if (_selectedFilter == 'Alpa' && status != 'alpa' && status != 'alpha') {
        return false;
      }

      if (_searchQuery.isNotEmpty) {
        final mapel = (item['mapel'] ?? '').toString().toLowerCase();
        final guru = (item['guru'] ?? '').toString().toLowerCase();
        final tgl = (item['tanggal'] ?? '').toString().toLowerCase();
        final q = _searchQuery.toLowerCase();
        return mapel.contains(q) || guru.contains(q) || tgl.contains(q);
      }
      return true;
    }).toList();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Figcraft 09 Ringkasan Kehadiran Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: AppColors.cardDecoration(radius: 20, elevated: true),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'TOTAL KEHADIRAN SISWA',
                        style: GoogleFonts.inter(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textMuted,
                          letterSpacing: 0.6,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IosStatusPill(
                      label: widget.data.user.kelas,
                      color: AppColors.brandTint,
                      backgroundColor: AppColors.infoBg,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      '${stats.persentase}%',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                        color: AppColors.attendanceStatusColor(stats.persentase),
                        letterSpacing: -1.2,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Rasio kehadiran terverifikasi pada seluruh sesi belajar semester ini.',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Proportional Segmented Activity Bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: SizedBox(
                    height: 8,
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

                const SizedBox(height: 14),

                // Sleek single hairline-divided 4-column metric bar (zero box-in-box)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: IntrinsicHeight(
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
                            width: 1, thickness: 0.8, color: AppColors.separator),
                        Expanded(
                          child: _buildMetricCell(
                            'Izin',
                            '${stats.izin}',
                            AppColors.warningText,
                          ),
                        ),
                        VerticalDivider(
                            width: 1, thickness: 0.8, color: AppColors.separator),
                        Expanded(
                          child: _buildMetricCell(
                            'Sakit',
                            '${stats.sakit}',
                            AppColors.brandTint,
                          ),
                        ),
                        VerticalDivider(
                            width: 1, thickness: 0.8, color: AppColors.separator),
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
                ),

                const SizedBox(height: 14),
                Divider(height: 1, color: AppColors.separator),
                const SizedBox(height: 10),

                // Lihat Rekap Lengkap Presensi Action
                TactileScale(
                  onTap: () {
                    if (widget.onOpenRekap != null) {
                      widget.onOpenRekap!();
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          LucideIcons.fileText,
                          size: 14.5,
                          color: AppColors.brandTint,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Lihat Rekap Lengkap Presensi',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.brandTint,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          LucideIcons.chevronRight,
                          size: 14,
                          color: AppColors.brandTint,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          )
              .animate()
              .fadeIn(duration: 320.ms, curve: Curves.easeOutCubic)
              .slideY(begin: 0.03, end: 0, curve: Curves.easeOutCubic),

          const SizedBox(height: 14),

          // 2. Figcraft 09 Alert-Tinted Standar Dapodik 75% Card (Contract Safe)
          _buildDapodikSafetyCard(stats)
              .animate()
              .fadeIn(duration: 320.ms, delay: 60.ms, curve: Curves.easeOutCubic),

          const SizedBox(height: 14),

          // 3. Figcraft 09 Monthly Attendance Heatmap Calendar
          _buildMonthlyHeatmap()
              .animate()
              .fadeIn(duration: 320.ms, delay: 100.ms, curve: Curves.easeOutCubic),

          const SizedBox(height: 14),

          // 4. Search Bar
          Container(
            decoration: AppColors.cardDecoration(radius: 14),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val.trim()),
              style: GoogleFonts.inter(fontSize: 13.5, color: AppColors.textMain),
              decoration: InputDecoration(
                hintText: 'Cari mata pelajaran, guru, atau tanggal...',
                hintStyle: GoogleFonts.inter(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
                prefixIcon: Icon(
                  LucideIcons.search,
                  size: 17,
                  color: AppColors.textMuted,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? GestureDetector(
                        onTap: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                        child: Icon(
                          LucideIcons.xCircle,
                          size: 16,
                          color: AppColors.textMuted,
                        ),
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // 5. Filter Capsules
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                _buildFilterChip('Semua (${riwayatRaw.length})', 'Semua'),
                const SizedBox(width: 8),
                _buildFilterChip('Hadir ($hadirCount)', 'Hadir'),
                const SizedBox(width: 8),
                _buildFilterChip('Izin ($izinCount)', 'Izin'),
                const SizedBox(width: 8),
                _buildFilterChip('Sakit ($sakitCount)', 'Sakit'),
                const SizedBox(width: 8),
                _buildFilterChip('Alpa ($alpaCount)', 'Alpa'),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 6. Riwayat Presensi Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'RIWAYAT PRESENSI',
                style: GoogleFonts.inter(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMuted,
                  letterSpacing: 0.7,
                ),
              ),
              Text(
                '${filteredList.length} sesi',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.brandTint,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          if (filteredList.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
              decoration: AppColors.cardDecoration(radius: 18),
              child: Column(
                children: [
                  IosIconSquircle(
                    icon: LucideIcons.fileText,
                    color: AppColors.textMuted,
                    backgroundColor: AppColors.surfaceElevated,
                    size: 48,
                    iconSize: 22,
                    radius: 14,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Belum ada catatan kehadiran',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMain,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Catatan harian akan muncul setelah presensi tercatat.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredList.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, idx) => _buildRiwayatCard(filteredList[idx]),
            ),
        ],
      ),
    );
  }

  Widget _buildRiwayatCard(dynamic item) {
    final status = (item['status'] ?? 'hadir').toString().toLowerCase();

    Color badgeColor;
    Color badgeBg;
    String statusLabel;
    IconData statusIcon;

    if (status == 'hadir') {
      badgeColor = AppColors.success;
      badgeBg = AppColors.successBg;
      statusLabel = 'HADIR';
      statusIcon = LucideIcons.checkCircle2;
    } else if (status == 'izin') {
      badgeColor = AppColors.warningText;
      badgeBg = AppColors.warningBg;
      statusLabel = 'IZIN';
      statusIcon = LucideIcons.fileText;
    } else if (status == 'sakit') {
      badgeColor = AppColors.brandTint;
      badgeBg = AppColors.infoBg;
      statusLabel = 'SAKIT';
      statusIcon = LucideIcons.plusCircle;
    } else {
      badgeColor = AppColors.danger;
      badgeBg = AppColors.dangerBg;
      statusLabel = 'ALPA';
      statusIcon = LucideIcons.xCircle;
    }

    final photoRaw = (item['photo'] ?? '').toString();
    final String? proofPhoto = photoRaw.isEmpty
        ? null
        : '${ApiConstants.storageBaseUrl}/${photoRaw.replaceFirst(RegExp(r'^/?(storage/)?'), '')}';
    final proofDistance = (item['distance'] as num?)?.toDouble();

    final rawMapel =
        (item['mapel'] ?? item['keterangan'] ?? 'Presensi Pembelajaran')
            .toString();
    String mapelTitle = rawMapel;
    String? sesiDetail;

    if (rawMapel.contains('(') && rawMapel.endsWith(')')) {
      final reg = RegExp(r'^(.*?)\s*\((.*?)\)$');
      final m = reg.firstMatch(rawMapel);
      if (m != null) {
        final prefix = m.group(1)!.trim();
        final inside = m.group(2)!.trim();
        if (RegExp(r'^Les\s*\d+', caseSensitive: false).hasMatch(prefix)) {
          var cleanTime = inside.replaceAllMapped(
              RegExp(r'(\d{2}):(\d{2}):\d{2}'),
              (match) => '${match.group(1)}:${match.group(2)}');
          cleanTime = cleanTime.replaceAll(RegExp(r'[\u2013\u2014-]'), ' - ');
          sesiDetail = '$prefix • $cleanTime WIB';
          mapelTitle = 'Presensi Pembelajaran';
        } else {
          mapelTitle = prefix;
          var cleanInside = inside.replaceAllMapped(
              RegExp(r'(\d{2}):(\d{2}):\d{2}'),
              (match) => '${match.group(1)}:${match.group(2)}');
          cleanInside =
              cleanInside.replaceAll(RegExp(r'[\u2013\u2014-]'), ' - ');
          if (!cleanInside.contains('WIB') &&
              RegExp(r'\d{1,2}[:.]\d{2}').hasMatch(cleanInside)) {
            cleanInside += ' WIB';
          }
          sesiDetail = cleanInside;
        }
      }
    }

    final rawJam = (item['jam'] ?? '').toString().replaceAll('WIB', '').trim();
    final isHadir = status == 'hadir';
    final hasJam = isHadir && rawJam.isNotEmpty && rawJam != '-';
    final timeStr = hasJam
        ? '${item['tanggal'] ?? '-'} • $rawJam WIB'
        : (item['tanggal'] ?? '-');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppColors.cardDecoration(radius: 16),
      child: Row(
        children: [
          if (proofPhoto != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: CachedNetworkImage(
                imageUrl: proofPhoto,
                width: 44,
                height: 44,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                  width: 44,
                  height: 44,
                  color: badgeBg,
                  child: const Center(
                    child: CupertinoActivityIndicator(radius: 7),
                  ),
                ),
                errorWidget: (_, __, ___) => IosIconSquircle(
                  icon: statusIcon,
                  color: badgeColor,
                  backgroundColor: badgeBg,
                  size: 44,
                  iconSize: 20,
                  radius: 12,
                ),
              ),
            )
          else
            IosIconSquircle(
              icon: statusIcon,
              color: badgeColor,
              backgroundColor: badgeBg,
              size: 42,
              iconSize: 20,
              radius: 12,
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mapelTitle,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMain,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (sesiDetail != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    sesiDetail,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 3),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        timeStr,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (item['guru'] != null &&
                        (item['guru'] as String).isNotEmpty) ...[
                      Text(' • ',
                          style: TextStyle(
                              fontSize: 11, color: AppColors.textQuaternary)),
                      Flexible(
                        child: Text(
                          'Guru: ${item['guru']}',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
                if (isHadir &&
                    (proofDistance != null || proofPhoto != null)) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        LucideIcons.mapPin,
                        size: 11.5,
                        color: AppColors.success,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          proofDistance != null
                              ? 'Terverifikasi • ${proofDistance.toStringAsFixed(0)} m dari sekolah'
                              : 'Terverifikasi • GPS sekolah',
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.success,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(AppColors.radiusBadge),
              border: Border.all(color: badgeColor.withOpacity(0.25)),
            ),
            child: Text(
              statusLabel,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: badgeColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Figcraft 09 Alert-Tinted Standar Dapodik 75% Card
  Widget _buildDapodikSafetyCard(StatsModel stats) {
    final isSafe = stats.persentase >= 75;
    final totalAbsence = stats.izin + stats.sakit + stats.alpa;
    final maxAllowed = stats.total > 0 ? (stats.total * 0.25).toInt() : 5;
    final remainingTolerance = (maxAllowed - totalAbsence).clamp(0, 30);

    final accentColor = isSafe ? AppColors.success : AppColors.danger;
    final cardBg = isSafe ? AppColors.successBg : AppColors.dangerBg;
    final cardBorder = isSafe ? AppColors.successBorder : AppColors.dangerBorder;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cardBorder, width: 0.9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isSafe
                    ? LucideIcons.shieldCheck
                    : LucideIcons.alertTriangle,
                size: 18,
                color: accentColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Standar Dapodik 75%',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppColors.radiusPill),
                  border: Border.all(color: cardBorder),
                ),
                child: Text(
                  isSafe ? 'Aman' : 'Perlu Perhatian',
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            isSafe
                ? 'Kehadiranmu memenuhi syarat minimal Penilaian Akhir Semester (PAS). Pertahankan kedisiplinan pagi.'
                : 'Kehadiranmu di bawah batas minimum 75% Dapodik. Penuhi sesi berikutnya agar memenuhi syarat ujian.',
            style: GoogleFonts.inter(
              fontSize: 12.5,
              color: AppColors.isDark ? AppColors.textMain : accentColor,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Sisa toleransi ketidakhadiran',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '$remainingTolerance hari',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyHeatmap() {
    final calendar = widget.data.calendar;

    final Map<int, String> dayStatus = {};
    if (calendar != null) {
      for (final d in calendar.days) {
        if (d.status != null) dayStatus[d.day] = d.status!;
      }
    } else {
      for (final r in widget.data.riwayat) {
        final tglStr = (r['tanggal'] ?? '').toString();
        final match = RegExp(r'(\d{1,2})').firstMatch(tglStr);
        if (match == null) continue;
        final d = int.tryParse(match.group(1)!) ?? 0;
        final st = (r['status'] ?? '').toString().toLowerCase();
        if (d < 1) continue;
        if (st == 'hadir' || dayStatus[d] == null) {
          dayStatus[d] = st;
        }
      }
    }

    final now = DateTime.now();
    final year = calendar?.year ?? now.year;
    final month = calendar?.month ?? now.month;
    final daysInMonth =
        calendar?.daysInMonth ?? DateTime(year, month + 1, 0).day;
    final currentDay = calendar?.todayDay ?? now.day;
    final monthLabel =
        DateFormat('MMMM yyyy', 'id_ID').format(DateTime(year, month));
    final leadingBlanks = DateTime(year, month, 1).weekday - 1;

    const dayNames = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppColors.cardDecoration(radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.calendarDays,
                size: 16,
                color: AppColors.brandTint,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'KALENDER KEHADIRAN',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textMain,
                    letterSpacing: 0.4,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                monthLabel,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.brandTint,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Row(
            children: dayNames.map((name) {
              return Expanded(
                child: Text(
                  name,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 8),

          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: leadingBlanks + daysInMonth,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 1.0,
            ),
            itemBuilder: (context, index) {
              if (index < leadingBlanks) {
                return const SizedBox.shrink();
              }
              final dayNumber = index - leadingBlanks + 1;
              final isToday = dayNumber == currentDay;
              final status = dayStatus[dayNumber];
              final isFuture = dayNumber > currentDay;

              Color cellBg;
              Color textColor;
              Border? cellBorder;

              if (status == 'hadir') {
                cellBg = AppColors.success;
                textColor = AppColors.isDark ? Colors.black : Colors.white;
              } else if (status == 'izin') {
                cellBg = AppColors.warning;
                textColor = Colors.white;
              } else if (status == 'sakit') {
                cellBg = AppColors.info;
                textColor = Colors.white;
              } else if (status == 'alpa' || status == 'alpha') {
                cellBg = AppColors.danger;
                textColor = Colors.white;
              } else if (isToday) {
                cellBg = AppColors.primaryBlue;
                textColor = Colors.white;
              } else if (isFuture) {
                cellBg = AppColors.surfaceElevated.withOpacity(0.55);
                textColor = AppColors.textQuaternary;
              } else {
                cellBg = AppColors.surfaceElevated;
                textColor = AppColors.textSecondary;
              }

              if (isToday && status != null) {
                cellBorder =
                    Border.all(color: AppColors.primaryBlue, width: 2.0);
              }

              return Container(
                decoration: BoxDecoration(
                  color: cellBg,
                  borderRadius: BorderRadius.circular(9),
                  border: cellBorder,
                ),
                child: Center(
                  child: Text(
                    '$dayNumber',
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
                      color: textColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 14),

          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 6,
            children: [
              _buildLegendDot(AppColors.success, 'Hadir'),
              _buildLegendDot(AppColors.warning, 'Izin'),
              _buildLegendDot(AppColors.info, 'Sakit'),
              _buildLegendDot(AppColors.danger, 'Alpa'),
              _buildLegendDot(AppColors.primaryBlue, 'Hari Ini'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
      ],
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

  Widget _buildFilterChip(String label, String filterKey) {
    final isSelected = _selectedFilter == filterKey;
    return TactileScale(
      onTap: () => setState(() => _selectedFilter = filterKey),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7.5),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBlue : AppColors.surface,
          borderRadius: BorderRadius.circular(AppColors.radiusPill),
          border: Border.all(
            color: isSelected ? AppColors.primaryBlue : AppColors.separator,
            width: 0.9,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
