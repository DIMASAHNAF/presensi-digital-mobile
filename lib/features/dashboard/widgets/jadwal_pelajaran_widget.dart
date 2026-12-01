import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/models/dashboard_full_model.dart';
import '../../../core/models/session_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ios_primitives.dart';

//  JADWAL PELAJARAN MINGGUAN — Open-Canvas Header + Minimalist iOS Inset-Grouped Timeline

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

  static const List<String> _dayShortNames = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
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

  int? _parseMinutes(String raw) {
    try {
      final parts = raw.trim().split(':').map(int.parse).toList();
      if (parts.length < 2) return null;
      return parts[0] * 60 + parts[1];
    } catch (_) {
      return null;
    }
  }

  int? _activeRemainingMinutes(JadwalItemData item, bool isToday) {
    if (!isToday) return null;
    final startMin = _parseMinutes(item.startStr);
    final endMin = _parseMinutes(item.endStr);
    if (startMin == null || endMin == null) return null;
    final now = DateTime.now();
    final nowMin = now.hour * 60 + now.minute;
    if (nowMin >= startMin && nowMin < endMin) {
      return endMin - nowMin;
    }
    return null;
  }

  int? _findNextUpcomingIndex(List<JadwalItemData> items, bool isToday) {
    if (!isToday) return null;
    final now = DateTime.now();
    final nowMin = now.hour * 60 + now.minute;
    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      if (item.isBreak) continue;
      final startMin = _parseMinutes(item.startStr);
      if (startMin != null && startMin > nowMin) {
        return i;
      }
    }
    return null;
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
    final nextUpcomingIdx = _findNextUpcomingIndex(items, isTodaySelected);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Open-Canvas Section Header
        IosSectionHeader(
          title: 'JADWAL PELAJARAN',
          trailingText: widget.namaKelas,
        ),

        const SizedBox(height: 10),

        // 2. Clean Minimalist 5-Day Equal-Width Capsule Selector directly on canvas
        Row(
          children: List.generate(_dayShortNames.length, (idx) {
            final isSelected = _selectedDayIndex == idx;
            final isActualToday =
                (nowWeekday >= 1 && nowWeekday <= 5) && (idx == nowWeekday - 1);

            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: idx < 4 ? 6 : 0),
                child: TactileScale(
                  pressedScale: 0.95,
                  onTap: () {
                    if (_selectedDayIndex != idx) {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedDayIndex = idx);
                    }
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    height: 34,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primaryBlue
                          : (isActualToday
                              ? AppColors.infoBg
                              : AppColors.surface),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (isActualToday) ...[
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.brandTint,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                        ],
                        Flexible(
                          child: Text(
                            _dayShortNames[idx],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: isSelected || isActualToday
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: isSelected
                                  ? Colors.white
                                  : (isActualToday
                                      ? AppColors.brandTint
                                      : AppColors.textSecondary),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ),

        const SizedBox(height: 10),

        // 3. Single Flat Inset-Grouped Timeline Card
        if (items.isEmpty)
          IosInsetGroupedList(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
                child: Column(
                  children: [
                    Icon(
                      LucideIcons.calendarX,
                      size: 24,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tidak ada jadwal pelajaran',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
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
            dividerIndent: 78,
            children: List.generate(items.length, (index) {
              final it = items[index];
              final remMins = _activeRemainingMinutes(it, isTodaySelected);
              final isActive = remMins != null;
              final isNext = !isActive && nextUpcomingIdx == index;

              if (it.isBreak) {
                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 52,
                        child: Text(
                          _shortTime(it.startStr, it.jam),
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Icon(
                        LucideIcons.coffee,
                        size: 14.5,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          it.mapel,
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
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
                color: isActive
                    ? AppColors.successBg.withOpacity(0.65)
                    : Colors.transparent,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Minimal Left Hairline Accent Rail
                      Container(
                        width: 2.5,
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppColors.success
                              : (isNext
                                  ? AppColors.brandTint
                                  : AppColors.brandTint.withOpacity(0.26)),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 10),

                      // Compact Tabular Time Column
                      SizedBox(
                        width: 50,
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

                      // Subject + Live Standing Pill + Teacher & Room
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
                                if (isActive) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 7, vertical: 2.5),
                                    decoration: BoxDecoration(
                                      color: AppColors.success,
                                      borderRadius: BorderRadius.circular(
                                          AppColors.radiusPill),
                                    ),
                                    child: Text(
                                      remMins >= 1
                                          ? 'Berlangsung • $remMins mnt'
                                          : 'Berlangsung',
                                      style: GoogleFonts.inter(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ] else if (isNext) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 7, vertical: 2.5),
                                    decoration: BoxDecoration(
                                      color: AppColors.infoBg,
                                      borderRadius: BorderRadius.circular(
                                          AppColors.radiusPill),
                                    ),
                                    child: Text(
                                      'Berikutnya',
                                      style: GoogleFonts.inter(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.brandTint,
                                      ),
                                    ),
                                  ),
                                ] else if (widget.sudahHadir &&
                                    isTodaySelected) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 7, vertical: 2.5),
                                    decoration: BoxDecoration(
                                      color: AppColors.successBg,
                                      borderRadius: BorderRadius.circular(
                                          AppColors.radiusPill),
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
            }),
          ),
      ],
    );
  }
}
