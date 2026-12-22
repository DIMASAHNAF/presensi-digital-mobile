import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/models/dashboard_full_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ios_primitives.dart';
import '../dialogs/classmate_detail_dialog.dart';

class TemanTab extends StatefulWidget {
  final DashboardFullModel data;

  const TemanTab({super.key, required this.data});

  @override
  State<TemanTab> createState() => _TemanTabState();
}

class _TemanTabState extends State<TemanTab> {
  String _selectedFilter = 'Semua';
  final _searchController = TextEditingController();
  String _searchQuery = '';

  String _toTitleCase(String text) {
    if (text.isEmpty) return text;
    return text.split(' ').map((word) {
      if (word.isEmpty) return '';
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final classmates = widget.data.temanSekelas;
    final user = widget.data.user;

    final hadirCount = classmates
        .where((c) => c.statusHariIni.toLowerCase() == 'hadir')
        .length;
    final belumCount = classmates.length - hadirCount;
    final attendancePct = classmates.isNotEmpty
        ? ((hadirCount / classmates.length) * 100).round()
        : 0;

    final filtered = classmates.where((cm) {
      if (_selectedFilter == 'Hadir' &&
          cm.statusHariIni.toLowerCase() != 'hadir') {
        return false;
      }
      if (_selectedFilter == 'Belum Hadir' &&
          cm.statusHariIni.toLowerCase() == 'hadir') {
        return false;
      }

      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final nameMatch = cm.name.toLowerCase().contains(q);
        final userMatch = cm.username.toLowerCase().contains(q);
        final bioMatch = (cm.bio ?? '').toLowerCase().contains(q);
        return nameMatch || userMatch || bioMatch;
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
          // 1. Minimalist Class Attendance Header Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: AppColors.cardDecoration(radius: 20, elevated: true),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'KEHADIRAN KELAS HARI INI',
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                    letterSpacing: 0.6,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text(
                        user.kelas,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textMain,
                          letterSpacing: -0.4,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$hadirCount/${classmates.length} Hadir ($attendancePct%)',
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.success,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    height: 6,
                    child: Row(
                      children: [
                        if (hadirCount > 0)
                          Expanded(
                            flex: hadirCount,
                            child: Container(color: AppColors.success),
                          ),
                        if (belumCount > 0)
                          Expanded(
                            flex: belumCount,
                            child: Container(color: AppColors.surfaceMuted),
                          ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total ${classmates.length} siswa aktif',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      '$belumCount belum presensi',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
              .animate()
              .fadeIn(duration: 280.ms, curve: Curves.easeOutCubic)
              .slideY(begin: 0.025, end: 0, curve: Curves.easeOutCubic),

          const SizedBox(height: 14),

          // 2. Native Soft-Filled Search Bar (No Borders or Drop Shadow)
          IosSearchField(
            controller: _searchController,
            placeholder: 'Cari teman sekelas...',
            onChanged: (val) => setState(() => _searchQuery = val.trim()),
          ),

          const SizedBox(height: 12),

          // 3. Native iOS 3-Segment Sliding Control
          IosSegmentedControl<String>(
            segments: {
              'Semua': 'Semua (${classmates.length})',
              'Hadir': 'Hadir ($hadirCount)',
              'Belum Hadir': 'Belum ($belumCount)',
            },
            selected: _selectedFilter,
            onChanged: (next) => setState(() => _selectedFilter = next),
          ),

          const SizedBox(height: 14),

          // 4. Apple Inset-Grouped Classmates List
          if (filtered.isEmpty)
            IosInsetGroupedList(
              radius: 18,
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
                  child: Column(
                    children: [
                      Icon(
                        LucideIcons.users,
                        size: 28,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Tidak ada teman yang cocok',
                        style: GoogleFonts.inter(
                          fontSize: 13,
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
              radius: 18,
              dividerIndent: 70,
              children: filtered.map((cm) {
                final isHadir = cm.statusHariIni.toLowerCase() == 'hadir';
                final avatarUrl = ApiConstants.resolveStorageUrl(cm.avatar);

                return TactileScale(
                  pressedScale: 0.985,
                  onTap: () {
                    ClassmateDetailDialog.show(
                      context,
                      classmate: cm,
                      kelasNama: user.kelas,
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        StudentAvatar(
                          imageUrl: avatarUrl,
                          name: cm.name,
                          size: 44,
                          fontSize: 14,
                          ringColor: isHadir
                              ? AppColors.success.withOpacity(0.45)
                              : AppColors.separator,
                          ringWidth: isHadir ? 1.5 : 0.8,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _toTitleCase(cm.name),
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textMain,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'NISN • ${cm.username}',
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  color: AppColors.textMuted,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: isHadir
                                ? AppColors.successBg
                                : AppColors.surfaceElevated,
                            borderRadius:
                                BorderRadius.circular(AppColors.radiusPill),
                          ),
                          child: Text(
                            isHadir
                                ? (cm.jamAbsen != null &&
                                        cm.jamAbsen!.isNotEmpty
                                    ? 'Hadir ${cm.jamAbsen}'
                                    : 'Hadir')
                                : 'Belum',
                            style: GoogleFonts.inter(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: isHadir
                                  ? AppColors.success
                                  : AppColors.textMuted,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          LucideIcons.chevronRight,
                          size: 14,
                          color: AppColors.textQuaternary,
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}
