import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/models/dashboard_full_model.dart';
import '../../../core/models/session_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ios_primitives.dart';

//  JADWAL PELAJARAN MINGGUAN — Left-Rail Timeline (Zero Box-in-Box Clutter)

class JadwalItemData {
  final String jam;
  final String startStr;
  final String endStr;
  final String mapel;
  final String guru;
  final String ruangan;
  final bool isBreak;
  final String lesLabel;

  const JadwalItemData({
    required this.jam,
    required this.startStr,
    required this.endStr,
    required this.mapel,
    required this.guru,
    required this.ruangan,
    this.isBreak = false,
    required this.lesLabel,
  });

  factory JadwalItemData.fromJadwalItem(JadwalItem item) {
    return JadwalItemData(
      jam: item.jamLabel,
      startStr: item.jamMulai,
      endStr: item.jamSelesai,
      mapel: item.mapel,
      guru: item.guru,
      ruangan: item.ruangan,
      isBreak: item.isBreak,
      lesLabel: item.lesLabel,
    );
  }
}

class JadwalPelajaranWidget extends StatefulWidget {
  final SessionDetail? activeSession;
  final String namaKelas;
  final bool sudahHadir;
  final List<JadwalItem> jadwal;

  const JadwalPelajaranWidget({
    super.key,
    required this.activeSession,
    required this.namaKelas,
    this.sudahHadir = false,
    this.jadwal = const [],
  });

  @override
  State<JadwalPelajaranWidget> createState() => _JadwalPelajaranWidgetState();
}

class _JadwalPelajaranWidgetState extends State<JadwalPelajaranWidget> {
  late int _selectedDayIndex;

  static const List<String> _dayNames = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
  ];

  static const List<String> _hariKeys = [
    'senin',
    'selasa',
    'rabu',
    'kamis',
    'jumat',
  ];

  @override
  void initState() {
    super.initState();
    final weekday = DateTime.now().weekday;
    _selectedDayIndex = (weekday >= 1 && weekday <= 5) ? weekday - 1 : 0;
  }

  List<JadwalItemData> _getScheduleForDay(int dayIndex) {
    final key = _hariKeys[dayIndex];
    return widget.jadwal
        .where((j) => j.hari.toLowerCase() == key)
        .map((j) => JadwalItemData.fromJadwalItem(j))
        .toList();
  }

  bool _isItemActive(JadwalItemData item, bool isToday) {
    if (!isToday) return false;
    final now = DateTime.now();
    final nowMin = now.hour * 60 + now.minute;
    try {
      final startParts = item.startStr.split(':').map(int.parse).toList();
      final endParts = item.endStr.split(':').map(int.parse).toList();
      final startMin = startParts[0] * 60 + startParts[1];
      final endMin = endParts[0] * 60 + endParts[1];
      return nowMin >= startMin && nowMin < endMin;
    } catch (_) {
      return false;
    }
  }

  String _shortTime(String raw, String fallback) {
    final clean = raw.trim();
    if (clean.length >= 5) return clean.substring(0, 5);
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final nowWeekday = DateTime.now().weekday;
    final isTodaySelected = (nowWeekday >= 1 && nowWeekday <= 5) &&
        (_selectedDayIndex == nowWeekday - 1);
    final items = _getScheduleForDay(_selectedDayIndex);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppColors.cardDecoration(radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Lucide calendar icon + JADWAL PELAJARAN + Class Pill
          Row(
            children: [
              IosIconSquircle(
                icon: LucideIcons.calendarDays,
                color: AppColors.brandTint,
                backgroundColor: AppColors.infoBg,
                size: 32,
                iconSize: 16,
                radius: 10,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'JADWAL PELAJARAN',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textMain,
                        letterSpacing: 0.4,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Roster kelas aktif',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IosStatusPill(
                label: widget.namaKelas,
                icon: LucideIcons.school,
                color: AppColors.brandTint,
                backgroundColor: AppColors.infoBg,
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Day Selector Capsules
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: List.generate(_dayNames.length, (idx) {
                final isSelected = _selectedDayIndex == idx;
                final isActualToday =
                    (nowWeekday >= 1 && nowWeekday <= 5) &&
                        (idx == nowWeekday - 1);

                return Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: TactileScale(
                    onTap: () => setState(() => _selectedDayIndex = idx),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 13, vertical: 7),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primaryBlue
                            : (isActualToday
                                ? AppColors.infoBg
                                : AppColors.surfaceElevated),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primaryBlue
                              : (isActualToday
                                  ? AppColors.infoBorder
                                  : AppColors.separator),
                          width: 0.9,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isActualToday) ...[
                            Container(
                              width: 5.5,
                              height: 5.5,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.brandTint,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                          ],
                          Text(
                            _dayNames[idx],
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: isSelected
                                  ? Colors.white
                                  : (isActualToday
                                      ? AppColors.brandTint
                                      : AppColors.textSecondary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),

          const SizedBox(height: 14),

          // Hairline Left-Rail Timeline List (no box-in-box nesting)
          if (items.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Icon(LucideIcons.calendarX,
                      size: 26, color: AppColors.textMuted),
                  const SizedBox(height: 8),
                  Text(
                    'Tidak ada jadwal pelajaran',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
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
              itemCount: items.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                thickness: 0.7,
                color: AppColors.separator,
              ),
              itemBuilder: (context, index) {
                final it = items[index];
                final isActive = _isItemActive(it, isTodaySelected);

                if (it.isBreak) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 54,
                          child: Text(
                            _shortTime(it.startStr, it.jam),
                            style: GoogleFonts.jetBrainsMono(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Icon(
                          LucideIcons.coffee,
                          size: 14,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            it.mapel,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isActive ? 10 : 2,
                    vertical: 11,
                  ),
                  decoration: isActive
                      ? BoxDecoration(
                          color: AppColors.successBg,
                          borderRadius: BorderRadius.circular(12),
                        )
                      : null,
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Left Accent Rail
                        Container(
                          width: 3,
                          decoration: BoxDecoration(
                            color: isActive
                                ? AppColors.success
                                : AppColors.brandTint.withOpacity(0.28),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 10),

                        // Compact Tabular Time Column
                        SizedBox(
                          width: 56,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _shortTime(it.startStr, it.jam),
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: isActive
                                      ? AppColors.success
                                      : AppColors.textMain,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                _shortTime(it.endStr, it.lesLabel),
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                  color: isActive
                                      ? AppColors.success
                                      : AppColors.textMuted,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(width: 10),

                        // Subject + Teacher + Room
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      it.mapel,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: isActive
                                            ? AppColors.success
                                            : AppColors.textMain,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (isActive)
                                    Container(
                                      margin: const EdgeInsets.only(left: 6),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 7, vertical: 2.5),
                                      decoration: BoxDecoration(
                                        color: AppColors.success,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        'Berlangsung',
                                        style: GoogleFonts.inter(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    )
                                  else if (widget.sudahHadir && isTodaySelected)
                                    Container(
                                      margin: const EdgeInsets.only(left: 6),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 7, vertical: 2.5),
                                      decoration: BoxDecoration(
                                        color: AppColors.successBg,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        'Hadir',
                                        style: GoogleFonts.inter(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.success,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  Icon(
                                    LucideIcons.user,
                                    size: 11.5,
                                    color: AppColors.textMuted,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      it.guru,
                                      style: GoogleFonts.inter(
                                        fontSize: 11.5,
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Icon(
                                    LucideIcons.mapPin,
                                    size: 11.5,
                                    color: AppColors.textMuted,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      '${it.lesLabel} • ${it.ruangan}',
                                      style: GoogleFonts.inter(
                                        fontSize: 11,
                                        color: AppColors.textMuted,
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
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
