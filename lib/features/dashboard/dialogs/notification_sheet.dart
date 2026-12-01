import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ios_primitives.dart';
import '../../../core/widgets/skeleton.dart';

/// Kotak masuk notifikasi siswa (iOS 18 Minimalist Inset-Grouped Sheet).
class NotificationSheet extends StatefulWidget {
  const NotificationSheet({super.key});

  static Future<void> show(BuildContext context) {
    HapticFeedback.lightImpact();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const NotificationSheet(),
    );
  }

  static const _seenKey = 'seen_notification_ids_v1';

  @override
  State<NotificationSheet> createState() => _NotificationSheetState();
}

class _NotificationSheetState extends State<NotificationSheet> {
  bool _loading = true;
  List<AppNotification> _items = [];
  Set<String> _seen = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await NotificationService.fetch();
    final prefs = await SharedPreferences.getInstance();
    final seen =
        (prefs.getStringList(NotificationSheet._seenKey) ?? []).toSet();
    if (!mounted) return;
    setState(() {
      _items = items;
      _seen = seen;
      _loading = false;
    });
    final ids = items.map((e) => e.id).toList();
    await prefs.setStringList(NotificationSheet._seenKey, ids);
  }

  Color _toneColor(String tone) {
    switch (tone) {
      case 'success':
        return AppColors.success;
      case 'danger':
        return AppColors.danger;
      case 'warning':
        return AppColors.warning;
      default:
        return AppColors.brandTint;
    }
  }

  IconData _toneIcon(String category) {
    return category == 'late' ? LucideIcons.clock : LucideIcons.fileText;
  }

  @override
  Widget build(BuildContext context) {
    return IosSheetContainer(
      title: 'Notifikasi',
      subtitle: 'Informasi presensi & aktivitas terbaru',
      maxHeightFactor: 0.82,
      bodyPadding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        MediaQuery.of(context).padding.bottom + 24,
      ),
      child: _loading
          ? const SkeletonShimmer(
              child: Column(
                children: [
                  _NotifSkeletonCard(),
                  SizedBox(height: 10),
                  _NotifSkeletonCard(),
                  SizedBox(height: 10),
                  _NotifSkeletonCard(),
                ],
              ),
            )
          : _items.isEmpty
              ? IosInsetGroupedList(
                  radius: 18,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: 40, horizontal: 20),
                      child: Column(
                        children: [
                          Icon(
                            LucideIcons.bellOff,
                            size: 34,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Belum ada notifikasi',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              : IosInsetGroupedList(
                  radius: 18,
                  dividerIndent: 64,
                  children: _items.map((n) {
                    final color = _toneColor(n.tone);
                    final isNew = !_seen.contains(n.id);
                    return Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          IosIconSquircle(
                            icon: _toneIcon(n.category),
                            color: color,
                            backgroundColor: color.withOpacity(0.12),
                            size: 36,
                            iconSize: 17,
                            radius: 11,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        n.title,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textMain,
                                        ),
                                      ),
                                    ),
                                    if (isNew) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        width: 7.5,
                                        height: 7.5,
                                        decoration: BoxDecoration(
                                          color: color,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  n.body,
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    height: 1.4,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                if (n.time.isNotEmpty) ...[
                                  const SizedBox(height: 5),
                                  Text(
                                    n.time,
                                    style: GoogleFonts.inter(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
    );
  }
}

/// Kerangka kartu notifikasi sambil menunggu data.
class _NotifSkeletonCard extends StatelessWidget {
  const _NotifSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppColors.cardDecoration(radius: 16),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(width: 36, height: 36, radius: 11),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 140, height: 13),
                SizedBox(height: 8),
                SkeletonBox(width: double.infinity, height: 11),
                SizedBox(height: 6),
                SkeletonBox(width: 90, height: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
