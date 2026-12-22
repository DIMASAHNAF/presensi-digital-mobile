import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/models/dashboard_full_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ios_primitives.dart';

/// Minimalist iOS 18 peer profile sheet: clean banner surface, defensive avatar
/// with initials fallback, calm typography, and inset-grouped metadata.
class ClassmateDetailDialog extends StatelessWidget {
  final ClassmateModel classmate;
  final String kelasNama;

  const ClassmateDetailDialog({
    super.key,
    required this.classmate,
    required this.kelasNama,
  });

  static String _toTitleCase(String text) {
    if (text.trim().isEmpty) return text;
    return text.trim().split(RegExp(r'\s+')).map((word) {
      if (word.isEmpty) return '';
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  static Future<void> show(
    BuildContext context, {
    required ClassmateModel classmate,
    required String kelasNama,
  }) {
    HapticFeedback.lightImpact();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ClassmateDetailDialog(
        classmate: classmate,
        kelasNama: kelasNama,
      ),
    );
  }

  Future<void> _openWebsite(String url) async {
    try {
      final validUrl = url.startsWith('http') ? url : 'https://$url';
      final uri = Uri.parse(validUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final status = classmate.statusHariIni.toLowerCase();
    final isHadir = status == 'hadir';
    final isIzin = status == 'izin';
    final isSakit = status == 'sakit';

    late Color statusColor;
    late Color statusBgColor;
    late Color statusBorderColor;
    late String statusLabel;

    if (isHadir) {
      statusColor = AppColors.success;
      statusBgColor = AppColors.successBg;
      statusBorderColor = AppColors.successBorder;
      statusLabel =
          (classmate.jamAbsen != null && classmate.jamAbsen!.isNotEmpty)
              ? 'Hadir ${classmate.jamAbsen} WIB'
              : 'Hadir Hari Ini';
    } else if (isIzin) {
      statusColor = AppColors.warningText;
      statusBgColor = AppColors.warningBg;
      statusBorderColor = AppColors.warningBorder;
      statusLabel = 'Izin';
    } else if (isSakit) {
      statusColor = AppColors.info;
      statusBgColor = AppColors.infoBg;
      statusBorderColor = AppColors.infoBorder;
      statusLabel = 'Sakit';
    } else {
      statusColor = AppColors.textMuted;
      statusBgColor = AppColors.surfaceElevated;
      statusBorderColor = AppColors.border;
      statusLabel = 'Belum Presensi';
    }

    final bannerUrl = ApiConstants.resolveStorageUrl(classmate.banner);
    final avatarUrl = ApiConstants.resolveStorageUrl(classmate.avatar);
    final hasBio = classmate.bio != null && classmate.bio!.trim().isNotEmpty;
    final hasWebsite =
        classmate.website != null && classmate.website!.trim().isNotEmpty;
    final cleanUsername =
        classmate.username.trim().isNotEmpty ? classmate.username.trim() : 'siswa';
    final resolvedKelas =
        kelasNama.trim().isNotEmpty ? kelasNama.trim() : 'SMKN 1 Beringin';
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Minimalist Banner Surface (no AssetImage, graceful fallback)
          Stack(
            children: [
              SizedBox(
                height: 112,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _MinimalBannerSurface(),
                    if (bannerUrl.isNotEmpty)
                      CachedNetworkImage(
                        imageUrl: bannerUrl,
                        fit: BoxFit.cover,
                        memCacheWidth: 960,
                        fadeInDuration: const Duration(milliseconds: 180),
                        placeholder: (_, __) => _MinimalBannerSurface(),
                        errorWidget: (_, __, ___) => _MinimalBannerSurface(),
                      ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.black.withOpacity(0.18),
                            Colors.transparent,
                            Colors.black.withOpacity(0.14),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Positioned(
                top: 2,
                left: 0,
                right: 0,
                child: IosSheetGrabber(color: Color(0x88FFFFFF)),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: TactileScale(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.surface.withOpacity(0.88),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.separator,
                        width: 0.6,
                      ),
                    ),
                    child: Icon(
                      LucideIcons.x,
                      size: 15,
                      color: AppColors.textMain,
                    ),
                  ),
                ),
              ),
            ],
          ),

          // 2. Overlapping Defensive StudentAvatar & Status Pill
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Transform.translate(
                  offset: const Offset(0, -34),
                  child: StudentAvatar(
                    imageUrl: avatarUrl,
                    name: classmate.name,
                    size: 84,
                    fontSize: 26,
                    ringColor: AppColors.surface,
                    ringWidth: 3.5,
                    dotColor: isHadir ? AppColors.success : null,
                    dotBorderColor: AppColors.surface,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: IosStatusPill(
                    label: statusLabel,
                    color: statusColor,
                    backgroundColor: statusBgColor,
                    borderColor: statusBorderColor,
                    showDot: true,
                    pulseDot: isHadir,
                  ),
                ),
              ],
            ),
          ),

          // 3. Identity & Inset Metadata
          Transform.translate(
            offset: const Offset(0, -14),
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, bottomPad + 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          _toTitleCase(classmate.name),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textMain,
                            letterSpacing: -0.35,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        LucideIcons.badgeCheck,
                        color: AppColors.brandTint,
                        size: 18,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '@$cleanUsername',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 7),
                        child: Text(
                          '•',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppColors.textQuaternary,
                          ),
                        ),
                      ),
                      Text(
                        resolvedKelas,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  if (hasBio) ...[
                    const SizedBox(height: 12),
                    Text(
                      classmate.bio!.trim(),
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  IosInsetGroupedList(
                    dividerIndent: 52,
                    backgroundColor: AppColors.background,
                    children: [
                      _MetaRow(
                        icon: LucideIcons.graduationCap,
                        iconColor: AppColors.brandTint,
                        label: 'Kelas',
                        value: resolvedKelas,
                      ),
                      _MetaRow(
                        icon: isHadir
                            ? LucideIcons.circleCheck
                            : LucideIcons.clock,
                        iconColor: statusColor,
                        label: 'Presensi Hari Ini',
                        value: statusLabel,
                        valueColor: statusColor,
                      ),
                      if (hasWebsite)
                        _MetaRow(
                          icon: LucideIcons.globe,
                          iconColor: AppColors.primaryIndigo,
                          label: 'Portofolio',
                          value: classmate.website!
                              .trim()
                              .replaceAll(RegExp(r'^https?:\/\/'), ''),
                          valueColor: AppColors.brandTint,
                          trailingIcon: LucideIcons.externalLink,
                          onTap: () => _openWebsite(classmate.website!.trim()),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  TactileScale(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.separator,
                          width: 0.7,
                        ),
                      ),
                      child: Text(
                        'Tutup',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMain,
                        ),
                      ),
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

class _MinimalBannerSurface extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.isDark
            ? const Color(0xFF1F222A)
            : const Color(0xFFE9EEF6),
        border: Border(
          bottom: BorderSide(
            color: AppColors.separator,
            width: 0.6,
          ),
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final Color? valueColor;
  final IconData? trailingIcon;
  final VoidCallback? onTap;

  const _MetaRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.valueColor,
    this.trailingIcon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          IosIconSquircle(
            icon: icon,
            color: iconColor,
            size: 28,
            iconSize: 14.5,
            radius: 8,
          ),
          const SizedBox(width: 11),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: valueColor ?? AppColors.textMain,
              ),
            ),
          ),
          if (trailingIcon != null) ...[
            const SizedBox(width: 5),
            Icon(
              trailingIcon,
              size: 13.5,
              color: valueColor ?? AppColors.textMuted,
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return content;
    return TactileScale(onTap: onTap, child: content);
  }
}
