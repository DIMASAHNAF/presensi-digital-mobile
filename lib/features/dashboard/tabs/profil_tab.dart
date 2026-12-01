import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/link.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_version.dart';
import '../../../core/models/dashboard_full_model.dart';
import '../../../core/models/user_model.dart';
import '../../../core/services/theme_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ios_primitives.dart';
import '../dialogs/change_password_dialog.dart';
import '../dialogs/edit_profile_dialog.dart';
import '../dialogs/info_teknis_dialog.dart';

class ProfilTab extends StatelessWidget {
  final DashboardFullModel data;
  final VoidCallback onLogout;
  final VoidCallback? onOpenEnrollment;
  final ValueChanged<UserModel>? onProfileUpdated;

  const ProfilTab({
    super.key,
    required this.data,
    required this.onLogout,
    this.onOpenEnrollment,
    this.onProfileUpdated,
  });

  static String _toTitleCase(String text) {
    if (text.isEmpty) return text;
    return text.split(' ').map((word) {
      if (word.isEmpty) return '';
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  /// Resolves authentic SMKN 1 Beringin vocational majors from class name.
  static String resolveJurusan(String kelas) {
    final upper = kelas.toUpperCase();
    if (upper.contains('PPLG') || upper.contains('RPL')) {
      return 'Pengembangan Perangkat Lunak & Gim';
    }
    if (upper.contains('TJKT') || upper.contains('TKJ')) {
      return 'Teknik Jaringan Komputer & Telekomunikasi';
    }
    if (upper.contains('BUSANA')) {
      return 'Desain & Produksi Busana';
    }
    if (upper.contains('KECANTIKAN')) {
      return 'Tata Kecantikan Kulit & Rambut';
    }
    if (upper.contains('KULINER')) {
      return 'Kuliner & Tata Boga';
    }
    if (upper.contains('PERHOTELAN')) {
      return 'Perhotelan';
    }
    if (upper.contains('ULW')) {
      return 'Usaha Layanan Wisata';
    }
    return 'SMK Negeri 1 Beringin';
  }

  void _openEdit(BuildContext context) {
    HapticFeedback.lightImpact();
    EditProfileDialog.show(
      context,
      user: data.user,
      onProfileUpdated: onProfileUpdated ?? (updatedUser) {},
    );
  }

  String _themeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.dark:
        return 'Gelap';
      case ThemeMode.light:
        return 'Terang';
      case ThemeMode.system:
        return 'Sistem';
    }
  }

  Widget _buildThemeTile(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeService.mode,
      builder: (context, mode, _) {
        final isDark = mode == ThemeMode.dark ||
            (mode == ThemeMode.system &&
                MediaQuery.of(context).platformBrightness == Brightness.dark);
        return _buildTile(
          icon: isDark ? LucideIcons.moonStar : LucideIcons.sun,
          iconColor: AppColors.primaryIndigo,
          iconBg: AppColors.indigoBg,
          label: 'Tampilan',
          value: _themeLabel(mode),
          onTap: () => _openThemeSheet(context),
        );
      },
    );
  }

  void _openThemeSheet(BuildContext context) {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => IosSheetContainer(
        title: 'Pilih Tampilan',
        subtitle: 'Sesuaikan tema antarmuka iOS',
        bodyPadding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          MediaQuery.of(ctx).padding.bottom + 24,
        ),
        child: IosInsetGroupedList(
          dividerIndent: 56,
          children: [
            for (final entry in const [
              (ThemeMode.system, 'Ikuti Sistem', LucideIcons.smartphone),
              (ThemeMode.light, 'Mode Terang', LucideIcons.sun),
              (ThemeMode.dark, 'Mode Gelap (OLED)', LucideIcons.moonStar),
            ])
              TactileScale(
                pressedScale: 0.985,
                onTap: () {
                  HapticFeedback.selectionClick();
                  ThemeService.set(entry.$1);
                  Navigator.of(ctx).pop();
                },
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  child: Row(
                    children: [
                      IosIconSquircle(
                        icon: entry.$3,
                        color: AppColors.primaryIndigo,
                        backgroundColor: AppColors.indigoBg,
                        size: 30,
                        iconSize: 15,
                        radius: 9,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          entry.$2,
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMain,
                          ),
                        ),
                      ),
                      if (ThemeService.mode.value == entry.$1)
                        Icon(LucideIcons.check,
                            color: AppColors.brandTint, size: 18),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openChangePassword(BuildContext context) {
    HapticFeedback.lightImpact();
    ChangePasswordDialog.show(context);
  }

  void _launchWebsite(String url) async {
    final cleanUrl = url.startsWith('http') ? url : 'https://$url';
    final uri = Uri.parse(cleanUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _launchWhatsApp(String phone) async {
    var cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanPhone.startsWith('0')) {
      cleanPhone = '62${cleanPhone.substring(1)}';
    }
    final uri = Uri.parse('https://wa.me/$cleanPhone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _copyToClipboard(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$label disalin ke papan klip!',
          style: GoogleFonts.inter(
              fontWeight: FontWeight.w600, color: Colors.white),
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: AppColors.primaryDeep,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = data.user;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.only(left: 16, right: 16, top: 10, bottom: 124),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Minimalist Apple ID Identity Header (Clean Canvas or Subtle Cover)
          _buildMinimalAppleIdHeader(context, user)
              .animate()
              .fadeIn(duration: 280.ms, curve: Curves.easeOutCubic)
              .slideY(begin: 0.02, end: 0, curve: Curves.easeOutCubic),

          const SizedBox(height: 22),

          // 2. Notifikasi WhatsApp Orang Tua (Clean Apple Inset-Grouped Rows)
          const IosSectionHeader(title: 'NOTIFIKASI WHATSAPP ORANG TUA'),
          const SizedBox(height: 8),
          _buildWhatsAppNotificationGroup(context, user),

          const SizedBox(height: 20),

          // 3. Biometrik & Keamanan
          const IosSectionHeader(title: 'BIOMETRIK & KEAMANAN'),
          const SizedBox(height: 8),
          IosInsetGroupedList(
            radius: 16,
            dividerIndent: 56,
            children: [
              _buildTile(
                icon: LucideIcons.scanFace,
                iconColor:
                    user.isFaceEnrolled ? AppColors.success : AppColors.warning,
                iconBg: user.isFaceEnrolled
                    ? AppColors.successBg
                    : AppColors.warningBg,
                label: 'Biometrik Wajah',
                value: user.isFaceEnrolled ? 'Aktif' : 'Belum Rekam',
                valueColor: user.isFaceEnrolled
                    ? AppColors.success
                    : AppColors.warningText,
                onTap: !user.isFaceEnrolled ? onOpenEnrollment : null,
              ),
              _buildActionTile(
                icon: LucideIcons.shieldCheck,
                iconColor: AppColors.brandTint,
                iconBg: AppColors.infoBg,
                label: 'Ubah Kata Sandi Akun',
                onTap: () => _openChangePassword(context),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // 4. Pengaturan (Right-aligned trailing values + aligned Lucide chevrons)
          const IosSectionHeader(title: 'PENGATURAN'),
          const SizedBox(height: 8),
          IosInsetGroupedList(
            radius: 16,
            dividerIndent: 56,
            children: [
              _buildThemeTile(context),
              _buildTile(
                icon: LucideIcons.info,
                iconColor: AppColors.brandTint,
                iconBg: AppColors.infoBg,
                label: 'Info Teknis & Keamanan',
                value: 'v$kAppVersionName',
                onTap: () => InfoTeknisDialog.show(context),
              ),
              _buildActionTile(
                icon: LucideIcons.edit3,
                iconColor: AppColors.brandTint,
                iconBg: AppColors.infoBg,
                label: 'Edit Profil Siswa',
                onTap: () => _openEdit(context),
              ),
              _buildActionTile(
                icon: LucideIcons.logOut,
                iconColor: AppColors.danger,
                iconBg: AppColors.dangerBg,
                label: 'Keluar dari Akun',
                textColor: AppColors.danger,
                onTap: onLogout,
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Minimal Institutional Footer
          Column(
            children: [
              const KolaborasiSumutLogo(height: 19),
              const SizedBox(height: 6),
              Text(
                'Portal Siswa • SMK Negeri 1 Beringin • v$kAppVersionName',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Authentic Apple ID Minimalist Identity Header directly on grouped canvas.
  Widget _buildMinimalAppleIdHeader(BuildContext context, UserModel user) {
    final bannerUrl = ApiConstants.resolveStorageUrl(user.banner);
    final hasBanner = bannerUrl.isNotEmpty;
    final avatarUrl = ApiConstants.resolveStorageUrl(user.avatar);
    final jurusan = resolveJurusan(user.kelas);

    return Column(
      children: [
        if (hasBanner)
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  height: 96,
                  width: double.infinity,
                  child: CachedNetworkImage(
                    imageUrl: bannerUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      color: AppColors.surfaceElevated,
                    ),
                    errorWidget: (_, __, ___) => Container(
                      decoration: BoxDecoration(
                        gradient: AppColors.maroonBannerGradient,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -42,
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.12),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: StudentAvatar(
                    imageUrl: avatarUrl,
                    name: user.nama,
                    size: 84,
                    fontSize: 27,
                    ringColor: AppColors.background,
                    ringWidth: 3.0,
                    dotColor: user.isFaceEnrolled ? AppColors.success : null,
                    dotBorderColor: AppColors.background,
                  ),
                ),
              ),
            ],
          )
        else
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: StudentAvatar(
              imageUrl: avatarUrl,
              name: user.nama,
              size: 86,
              fontSize: 28,
              ringColor: AppColors.surface,
              ringWidth: 3.0,
              dotColor: user.isFaceEnrolled ? AppColors.success : null,
              dotBorderColor: AppColors.background,
            ),
          ),

        SizedBox(height: hasBanner ? 50 : 12),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                _toTitleCase(user.nama),
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMain,
                  letterSpacing: -0.35,
                ),
              ),
            ),
            const SizedBox(width: 5),
            Icon(
              LucideIcons.badgeCheck,
              color: AppColors.brandTint,
              size: 18,
            ),
          ],
        ),

        const SizedBox(height: 4),

        Text(
          '${user.kelas} • $jurusan',
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),

        const SizedBox(height: 12),

        // Centered minimal capsule strip: NISN Copy + Edit Profil + Website
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            TactileScale(
              onTap: () => _copyToClipboard(context, user.nisn, 'NISN'),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppColors.radiusPill),
                  border: Border.all(
                    color: AppColors.separator.withOpacity(0.75),
                    width: 0.6,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'NISN ${user.nisn}',
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMain,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 5),
                    Icon(
                      LucideIcons.copy,
                      size: 12,
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
            TactileScale(
              onTap: () => _openEdit(context),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.infoBg,
                  borderRadius: BorderRadius.circular(AppColors.radiusPill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.edit3,
                      size: 12,
                      color: AppColors.brandTint,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Edit Profil',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.brandTint,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (user.website != null && user.website!.isNotEmpty)
              Link(
                uri: Uri.parse(user.website!.startsWith('http')
                    ? user.website!
                    : 'https://${user.website!}'),
                target: LinkTarget.blank,
                builder: (context, followLink) => TactileScale(
                  onTap: () {
                    if (followLink != null) {
                      followLink();
                    } else {
                      _launchWebsite(user.website!);
                    }
                  },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppColors.radiusPill),
                      border: Border.all(
                        color: AppColors.separator.withOpacity(0.75),
                        width: 0.6,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.link,
                          size: 12,
                          color: AppColors.brandTint,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          user.website!,
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.brandTint,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          LucideIcons.externalLink,
                          size: 11,
                          color: AppColors.brandTint,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildWhatsAppNotificationGroup(
      BuildContext context, UserModel user) {
    final namaOrtu = (user.namaOrtu != null && user.namaOrtu!.isNotEmpty)
        ? user.namaOrtu!
        : 'Belum diatur';
    final noHpOrtu = (user.noHpOrtu != null && user.noHpOrtu!.isNotEmpty)
        ? user.noHpOrtu!
        : 'Belum diatur';
    final hasPhone = user.noHpOrtu != null && user.noHpOrtu!.isNotEmpty;

    return IosInsetGroupedList(
      radius: 16,
      dividerIndent: 56,
      children: [
        _buildTile(
          icon: LucideIcons.userCheck,
          iconColor: AppColors.success,
          iconBg: AppColors.successBg,
          label: 'Nama Orang Tua / Wali',
          value: namaOrtu,
          valueColor: AppColors.textMain,
        ),
        _buildTile(
          icon: LucideIcons.smartphone,
          iconColor: hasPhone ? AppColors.success : AppColors.textMuted,
          iconBg: hasPhone ? AppColors.successBg : AppColors.surfaceElevated,
          label: 'Nomor WhatsApp',
          value: noHpOrtu,
          valueColor: hasPhone ? AppColors.success : AppColors.textMuted,
          onTap: hasPhone
              ? () => _launchWhatsApp(user.noHpOrtu!)
              : () => _openEdit(context),
        ),
        TactileScale(
          pressedScale: 0.985,
          onTap: () {
            if (hasPhone) {
              _launchWhatsApp(user.noHpOrtu!);
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Silakan lengkapi nomor WhatsApp Orang Tua terlebih dahulu.',
                    style: GoogleFonts.inter(fontSize: 12, color: Colors.white),
                  ),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  backgroundColor: AppColors.primaryDeep,
                ),
              );
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11.5),
            child: Row(
              children: [
                const WhatsAppBrandIcon(size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Uji Pesan ke WhatsApp Wali',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.success,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  LucideIcons.chevronRight,
                  size: 15,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Settings row with strictly right-aligned trailing value + aligned chevron (no 50/50 split bug).
  Widget _buildTile({
    required IconData icon,
    required Color iconColor,
    Color? iconBg,
    required String label,
    required String value,
    Color? valueColor,
    VoidCallback? onTap,
  }) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11.5),
      child: Row(
        children: [
          IosIconSquircle(
            icon: icon,
            color: iconColor,
            backgroundColor: iconBg,
            size: 30,
            iconSize: 15,
            radius: 9,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textMain,
              ),
            ),
          ),
          const SizedBox(width: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 165),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    value,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: valueColor ?? AppColors.textMuted,
                    ),
                  ),
                ),
                if (onTap != null) ...[
                  const SizedBox(width: 6),
                  Icon(
                    LucideIcons.chevronRight,
                    size: 15,
                    color: AppColors.textMuted,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return row;
    return TactileScale(pressedScale: 0.985, onTap: onTap, child: row);
  }

  Widget _buildActionTile({
    required IconData icon,
    required Color iconColor,
    Color? iconBg,
    required String label,
    required VoidCallback onTap,
    Color? textColor,
  }) {
    return TactileScale(
      pressedScale: 0.985,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11.5),
        child: Row(
          children: [
            IosIconSquircle(
              icon: icon,
              color: iconColor,
              backgroundColor: iconBg,
              size: 30,
              iconSize: 15,
              radius: 9,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: textColor ?? AppColors.textMain,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Icon(
              LucideIcons.chevronRight,
              size: 15,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

/// Vector WhatsApp speech-bubble + handset glyph inside rounded brand squircle.
class WhatsAppBrandIcon extends StatelessWidget {
  final double size;
  const WhatsAppBrandIcon({super.key, this.size = 30});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.waGreen,
        borderRadius: BorderRadius.circular(size * 0.30),
      ),
      child: Center(
        child: CustomPaint(
          size: Size(size * 0.62, size * 0.62),
          painter: _WhatsAppGlyphPainter(),
        ),
      ),
    );
  }
}

class _WhatsAppGlyphPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w * 0.52, h * 0.48);
    final radius = w * 0.42;

    final outlinePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.11).clamp(1.2, 2.6)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final bubblePath = Path()
      ..addArc(
        Rect.fromCircle(center: center, radius: radius),
        2.35,
        5.55,
      )
      ..lineTo(w * 0.10, h * 0.90)
      ..close();
    canvas.drawPath(bubblePath, outlinePaint);

    final phonePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.12).clamp(1.3, 2.8)
      ..strokeCap = StrokeCap.round;

    final phonePath = Path()
      ..moveTo(w * 0.38, h * 0.34)
      ..quadraticBezierTo(w * 0.36, h * 0.54, w * 0.64, h * 0.60);
    canvas.drawPath(phonePath, phonePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
