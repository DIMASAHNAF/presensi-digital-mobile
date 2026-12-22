import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  int? _selectedCalDay;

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
          // 1. Unified Editorial Hero Card (Ring + Metrics + Inline Dapodik + Rekap)
          _buildEditorialHeroCard(stats)
              .animate()
              .fadeIn(duration: 280.ms, curve: Curves.easeOutCubic)
              .slideY(begin: 0.025, end: 0, curve: Curves.easeOutCubic),

          const SizedBox(height: 20),

          // 2. Open-Canvas Kalender Header + Flat Interactive Monthly Grid
          _buildMonthlyHeatmapSection()
              .animate()
              .fadeIn(duration: 280.ms, delay: 50.ms, curve: Curves.easeOutCubic),

          const SizedBox(height: 20),

          // 3. Riwayat Presensi Section Header + Soft Native Search + Capsules
          IosSectionHeader(
            title: 'RIWAYAT PRESENSI',
            trailingText: '${filteredList.length} sesi',
          ),

          const SizedBox(height: 10),

          IosSearchField(
            controller: _searchController,
            placeholder: 'Cari mata pelajaran, guru, atau tanggal...',
            onChanged: (val) => setState(() => _searchQuery = val.trim()),
          ),

          const SizedBox(height: 10),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                _buildFilterChip('Semua (${riwayatRaw.length})', 'Semua'),
                const SizedBox(width: 7),
                _buildFilterChip('Hadir ($hadirCount)', 'Hadir'),
                const SizedBox(width: 7),
                _buildFilterChip('Izin ($izinCount)', 'Izin'),
                const SizedBox(width: 7),
                _buildFilterChip('Sakit ($sakitCount)', 'Sakit'),
                const SizedBox(width: 7),
                _buildFilterChip('Alpa ($alpaCount)', 'Alpa'),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // 4. True Apple Inset-Grouped List for Riwayat Items
          if (filteredList.isEmpty)
            IosInsetGroupedList(
              radius: 18,
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
                  child: Column(
                    children: [
                      Icon(
                        LucideIcons.fileText,
                        size: 28,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(height: 10),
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
                ),
              ],
            )
          else
            IosInsetGroupedList(
              radius: 18,
              dividerIndent: 68,
              children: filteredList
                  .map((item) => _buildRiwayatRow(context, item))
                  .toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildEditorialHeroCard(StatsModel stats) {
    final pctColor = AppColors.attendanceStatusColor(stats.persentase);
    final isSafe = stats.persentase >= 75;
    final totalAbsence = stats.izin + stats.sakit + stats.alpa;
    final maxAllowed = stats.total > 0 ? (stats.total * 0.25).toInt() : 5;
    final remainingTolerance = (maxAllowed - totalAbsence).clamp(0, 30);
    final dapodikColor = isSafe ? AppColors.success : AppColors.danger;
    final dapodikBg = isSafe ? AppColors.successBg : AppColors.dangerBg;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppColors.cardDecoration(radius: 22, elevated: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'TOTAL KEHADIRAN SISWA',
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                    letterSpacing: 0.6,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                widget.data.user.kelas,
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.brandTint,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Main Visual: Apple-Fitness-Inspired Progress Ring + Concise Summary
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              IosCircularProgressRing(
                progress: stats.persentase / 100.0,
                targetMarker: 0.75,
                color: pctColor,
                size: 74,
                strokeWidth: 7,
                child: Text(
                  '${stats.persentase}%',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: pctColor,
                    letterSpacing: -0.6,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isSafe ? 'Kehadiran Terjaga Baik' : 'Perlu Ditingkatkan',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textMain,
                        letterSpacing: -0.25,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Rasio kehadiran terverifikasi semester ini • Target minimal 75% Dapodik.',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Proportional Segmented Activity Bar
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

          const SizedBox(height: 14),

          // Hairline-divided 4-column metrics directly on surface (no nested gray box)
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

          const SizedBox(height: 14),
          Divider(height: 0.8, thickness: 0.6, color: AppColors.separator),
          const SizedBox(height: 12),

          // Inline Standar Dapodik 75% Status Strip (Contract Safe, Zero Outer Box Stack)
          Row(
            children: [
              Icon(
                isSafe ? LucideIcons.shieldCheck : LucideIcons.alertTriangle,
                size: 16.5,
                color: dapodikColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Standar Dapodik 75%',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMain,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                decoration: BoxDecoration(
                  color: dapodikBg,
                  borderRadius: BorderRadius.circular(AppColors.radiusPill),
                ),
                child: Text(
                  isSafe ? 'Aman' : 'Perlu Perhatian',
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: dapodikColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${isSafe ? 'Memenuhi syarat minimal ujian semester.' : 'Kehadiran di bawah batas minimum 75%.'} Sisa toleransi ketidakhadiran: $remainingTolerance hari.',
            style: GoogleFonts.inter(
              fontSize: 11.5,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),

          const SizedBox(height: 14),
          Divider(height: 0.8, thickness: 0.6, color: AppColors.separator),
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
                  Flexible(
                    child: Text(
                      'Lihat Rekap Lengkap Presensi',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.brandTint,
                      ),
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
    );
  }

  Widget _buildMonthlyHeatmapSection() {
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

    String statusText(String st) {
      switch (st.toLowerCase()) {
        case 'hadir':
          return 'Hadir';
        case 'izin':
          return 'Izin';
        case 'sakit':
          return 'Sakit';
        default:
          return 'Alpa';
      }
    }

    Color statusTone(String st) {
      switch (st.toLowerCase()) {
        case 'hadir':
          return AppColors.success;
        case 'izin':
          return AppColors.warningText;
        case 'sakit':
          return AppColors.brandTint;
        default:
          return AppColors.danger;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IosSectionHeader(
          title: 'KALENDER KEHADIRAN',
          trailingText: monthLabel,
        ),

        const SizedBox(height: 10),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: AppColors.cardDecoration(radius: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                  final isSelectedDay = _selectedCalDay == dayNumber;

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

                  if (isSelectedDay) {
                    cellBorder =
                        Border.all(color: AppColors.textMain, width: 2.0);
                  } else if (isToday && status != null) {
                    cellBorder =
                        Border.all(color: AppColors.primaryBlue, width: 1.8);
                  }

                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _selectedCalDay =
                            isSelectedDay ? null : dayNumber;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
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
                            fontWeight: isToday || isSelectedDay
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: textColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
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

              if (_selectedCalDay != null) ...[
                const SizedBox(height: 12),
                Divider(height: 0.8, thickness: 0.6, color: AppColors.separator),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      LucideIcons.calendarCheck,
                      size: 14.5,
                      color: dayStatus[_selectedCalDay] != null
                          ? statusTone(dayStatus[_selectedCalDay]!)
                          : AppColors.textMuted,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        dayStatus[_selectedCalDay] != null
                            ? 'Tanggal $_selectedCalDay $monthLabel • Status: ${statusText(dayStatus[_selectedCalDay]!)}'
                            : 'Tanggal $_selectedCalDay $monthLabel • Tidak ada catatan presensi',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: dayStatus[_selectedCalDay] != null
                              ? statusTone(dayStatus[_selectedCalDay]!)
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRiwayatRow(BuildContext context, dynamic item) {
    final parsed = _parseRiwayatItem(item);

    return TactileScale(
      pressedScale: 0.985,
      onTap: () => _showRiwayatDetailSheet(context, item, parsed),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            if (parsed.proofPhoto != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: CachedNetworkImage(
                  imageUrl: parsed.proofPhoto!,
                  width: 42,
                  height: 42,
                  fit: BoxFit.cover,
                  memCacheWidth: 160,
                  fadeInDuration: const Duration(milliseconds: 180),
                  placeholder: (_, __) => Container(
                    width: 42,
                    height: 42,
                    color: parsed.badgeBg,
                    child: const Center(
                      child: CupertinoActivityIndicator(radius: 7),
                    ),
                  ),
                  errorWidget: (_, __, ___) => IosIconSquircle(
                    icon: parsed.statusIcon,
                    color: parsed.badgeColor,
                    backgroundColor: parsed.badgeBg,
                    size: 42,
                    iconSize: 18,
                    radius: 11,
                  ),
                ),
              )
            else
              IosIconSquircle(
                icon: parsed.statusIcon,
                color: parsed.badgeColor,
                backgroundColor: parsed.badgeBg,
                size: 42,
                iconSize: 18,
                radius: 11,
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    parsed.mapelTitle,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMain,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (parsed.sesiDetail != null) ...[
                    const SizedBox(height: 1.5),
                    Text(
                      parsed.sesiDetail!,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 2.5),
                  Text(
                    parsed.timeAndTeacherLine,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
              decoration: BoxDecoration(
                color: parsed.badgeBg,
                borderRadius: BorderRadius.circular(AppColors.radiusPill),
              ),
              child: Text(
                parsed.statusLabel,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: parsed.badgeColor,
                ),
              ),
            ),
            const SizedBox(width: 5),
            Icon(
              LucideIcons.chevronRight,
              size: 14,
              color: AppColors.textQuaternary,
            ),
          ],
        ),
      ),
    );
  }

  _ParsedRiwayat _parseRiwayatItem(dynamic item) {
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
    final guru = (item['guru'] ?? '').toString().trim();
    final timeAndTeacherLine =
        guru.isNotEmpty ? '$timeStr • Guru: $guru' : timeStr;

    return _ParsedRiwayat(
      badgeColor: badgeColor,
      badgeBg: badgeBg,
      statusLabel: statusLabel,
      statusIcon: statusIcon,
      proofPhoto: proofPhoto,
      proofDistance: proofDistance,
      mapelTitle: mapelTitle,
      sesiDetail: sesiDetail,
      timeStr: timeStr,
      guru: guru,
      timeAndTeacherLine: timeAndTeacherLine,
      isHadir: isHadir,
    );
  }

  void _showRiwayatDetailSheet(
    BuildContext context,
    dynamic item,
    _ParsedRiwayat parsed,
  ) {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => IosSheetContainer(
        title: parsed.mapelTitle,
        subtitle: parsed.sesiDetail ?? 'Detail Catatan Presensi',
        bodyPadding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          MediaQuery.of(context).padding.bottom + 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (parsed.proofPhoto != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: AspectRatio(
                  aspectRatio: 16 / 10,
                  child: CachedNetworkImage(
                    imageUrl: parsed.proofPhoto!,
                    fit: BoxFit.cover,
                    memCacheWidth: 480,
                    fadeInDuration: const Duration(milliseconds: 180),
                    placeholder: (_, __) => Container(
                      color: AppColors.surfaceElevated,
                      child: const Center(child: CupertinoActivityIndicator()),
                    ),
                    errorWidget: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            IosInsetGroupedList(
              dividerIndent: 16,
              children: [
                _detailRow('Status', parsed.statusLabel,
                    valueColor: parsed.badgeColor),
                _detailRow('Waktu', parsed.timeStr),
                if (parsed.guru.isNotEmpty) _detailRow('Guru', parsed.guru),
                if (parsed.isHadir)
                  _detailRow(
                    'Verifikasi Lokasi',
                    parsed.proofDistance != null
                        ? '${parsed.proofDistance!.toStringAsFixed(0)} m dari sekolah'
                        : 'GPS sekolah terverifikasi',
                    valueColor: AppColors.success,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            IosPrimaryButton(
              label: 'Tutup',
              height: 46,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: valueColor ?? AppColors.textMain,
              ),
            ),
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
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBlue : AppColors.surface,
          borderRadius: BorderRadius.circular(AppColors.radiusPill),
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

class _ParsedRiwayat {
  final Color badgeColor;
  final Color badgeBg;
  final String statusLabel;
  final IconData statusIcon;
  final String? proofPhoto;
  final double? proofDistance;
  final String mapelTitle;
  final String? sesiDetail;
  final String timeStr;
  final String guru;
  final String timeAndTeacherLine;
  final bool isHadir;

  const _ParsedRiwayat({
    required this.badgeColor,
    required this.badgeBg,
    required this.statusLabel,
    required this.statusIcon,
    required this.proofPhoto,
    required this.proofDistance,
    required this.mapelTitle,
    required this.sesiDetail,
    required this.timeStr,
    required this.guru,
    required this.timeAndTeacherLine,
    required this.isHadir,
  });
}
