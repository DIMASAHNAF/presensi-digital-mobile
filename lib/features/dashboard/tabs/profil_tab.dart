import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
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
          icon: isDark
              ? CupertinoIcons.moon_stars_fill
              : CupertinoIcons.sun_max_fill,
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
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppColors.radiusSheet),
        ),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const IosSheetGrabber(),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
              child: Text(
                'Pilih Tampilan',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMain,
                ),
              ),
            ),
            for (final entry in const [
              (
                ThemeMode.system,
                'Ikuti Sistem',
                CupertinoIcons.device_phone_portrait,
              ),
              (ThemeMode.light, 'Mode Terang', CupertinoIcons.sun_max_fill),
              (
                ThemeMode.dark,
                'Mode Gelap (OLED)',
                CupertinoIcons.moon_stars_fill,
              ),
            ])
              ListTile(
                leading: IosIconSquircle(
                  icon: entry.$3,
                  color: AppColors.primaryIndigo,
                  backgroundColor: AppColors.indigoBg,
                  size: 34,
                  iconSize: 17,
                  radius: 10,
                ),
                title: Text(
                  entry.$2,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMain,
                  ),
                ),
                trailing: ThemeService.mode.value == entry.$1
                    ? Icon(CupertinoIcons.checkmark_alt,
                        color: AppColors.brandTint)
                    : null,
                onTap: () {
                  HapticFeedback.selectionClick();
                  ThemeService.set(entry.$1);
                  Navigator.of(ctx).pop();
                },
              ),
            const SizedBox(height: 10),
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
      padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 124),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Figcraft 11 Apple ID Hero Card with Signature Maroon Cover Banner
          _buildAppleIDHero(context, user)
              .animate()
              .fadeIn(duration: 320.ms, curve: Curves.easeOutCubic)
              .slideY(begin: 0.03, end: 0, curve: Curves.easeOutCubic),

          const SizedBox(height: 14),

          // 2. Data Akademik & Identitas Card (DAPODIK)
          _buildDapodikAcademicCard(context, user)
              .animate()
              .fadeIn(duration: 320.ms, delay: 60.ms, curve: Curves.easeOutCubic),

          const SizedBox(height: 16),

          // 3. Notifikasi WhatsApp Orang Tua
          _buildSectionHeader('NOTIFIKASI WHATSAPP ORANG TUA'),
          const SizedBox(height: 8),
          _buildWhatsAppNotificationCard(context, user),

          const SizedBox(height: 16),

          // 4. Biometrik & Keamanan
          _buildSectionHeader('BIOMETRIK & KEAMANAN'),
          const SizedBox(height: 8),
          _buildGroupedCard([
            _buildTile(
              icon: CupertinoIcons.viewfinder,
              iconColor:
                  user.isFaceEnrolled ? AppColors.success : AppColors.warning,
              iconBg: user.isFaceEnrolled
                  ? AppColors.successBg
                  : AppColors.warningBg,
              label: 'Biometrik Wajah',
              value: user.isFaceEnrolled
                  ? 'Terverifikasi & Aktif'
                  : 'Belum Rekam',
              valueColor:
                  user.isFaceEnrolled ? AppColors.success : AppColors.warningText,
              onTap: !user.isFaceEnrolled ? onOpenEnrollment : null,
            ),
            _buildActionTile(
              icon: CupertinoIcons.lock_shield_fill,
              iconColor: AppColors.brandTint,
              iconBg: AppColors.infoBg,
              label: 'Ubah Kata Sandi Akun',
              isLast: true,
              onTap: () => _openChangePassword(context),
            ),
          ]),

          const SizedBox(height: 16),

          // 5. Pengaturan (Figcraft 11 + 17A Info Teknis Sheet)
          _buildSectionHeader('PENGATURAN'),
          const SizedBox(height: 8),
          _buildGroupedCard([
            _buildThemeTile(context),
            _buildTile(
              icon: CupertinoIcons.info_circle_fill,
              iconColor: AppColors.brandTint,
              iconBg: AppColors.infoBg,
              label: 'Info Teknis & Keamanan',
              value: 'v$kAppVersionName',
              onTap: () => InfoTeknisDialog.show(context),
            ),
            _buildActionTile(
              icon: CupertinoIcons.pencil,
              iconColor: AppColors.brandTint,
              iconBg: AppColors.infoBg,
              label: 'Edit Profil Siswa',
              onTap: () => _openEdit(context),
            ),
            _buildActionTile(
              icon: CupertinoIcons.square_arrow_right,
              iconColor: AppColors.danger,
              iconBg: AppColors.dangerBg,
              label: 'Keluar dari Akun',
              textColor: AppColors.danger,
              isLast: true,
              onTap: onLogout,
            ),
          ]),

          const SizedBox(height: 22),

          // Official School & Kolaborasi Sumut Berkah Co-Branding Footer
          Column(
            children: [
              const KolaborasiSumutLogo(height: 20),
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

  Widget _buildAppleIDHero(BuildContext context, UserModel user) {
    final bannerUrl = ApiConstants.resolveStorageUrl(user.banner);
    final hasBanner = bannerUrl.isNotEmpty;
    final avatarUrl = ApiConstants.resolveStorageUrl(user.avatar);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: AppColors.cardDecoration(radius: 22, elevated: true),
      child: Column(
        children: [
          // Figcraft 11 Signature Maroon Curved Wave Cover Banner
          ClipPath(
            clipper: _ProfileWaveClipper(),
            child: Container(
              height: 122,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: AppColors.maroonBannerGradient,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (hasBanner)
                    Image.network(
                      bannerUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.black.withOpacity(0.28),
                          Colors.transparent,
                          Colors.black.withOpacity(0.32),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                  // Top-left Biometric Status Pill
                  Positioned(
                    top: 12,
                    left: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4.5),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.52),
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.24),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6.5,
                            height: 6.5,
                            decoration: BoxDecoration(
                              color: user.isFaceEnrolled
                                  ? const Color(0xFF4ADE80)
                                  : const Color(0xFFFB923C),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            user.isFaceEnrolled
                                ? 'Biometrik Aktif'
                                : 'Belum Wajah',
                            style: GoogleFonts.inter(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Top-right Edit Profil Button
                  Positioned(
                    top: 10,
                    right: 12,
                    child: TactileScale(
                      onTap: () => _openEdit(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 11, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.52),
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.28),
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(CupertinoIcons.pencil,
                                size: 12, color: Colors.white),
                            const SizedBox(width: 4),
                            Text(
                              'Edit Profil',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
            child: Column(
              children: [
                Transform.translate(
                  offset: const Offset(0, -38),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.infoBg,
                          border: Border.all(
                            color: AppColors.surface,
                            width: 3.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.14),
                              blurRadius: 14,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: avatarUrl.isNotEmpty
                              ? Image.network(
                                  avatarUrl,
                                  fit: BoxFit.cover,
                                  width: 84,
                                  height: 84,
                                  errorBuilder: (_, __, ___) =>
                                      _buildFallback(user),
                                )
                              : _buildFallback(user),
                        ),
                      ),
                      if (user.isFaceEnrolled)
                        Positioned(
                          bottom: 2,
                          right: 2,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: AppColors.success,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.surface,
                                width: 2.2,
                              ),
                            ),
                            child: const Center(
                              child: Icon(
                                CupertinoIcons.checkmark_alt,
                                color: Colors.white,
                                size: 12,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                Transform.translate(
                  offset: const Offset(0, -24),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              _toTitleCase(user.nama),
                              textAlign: TextAlign.center,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textMain,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Icon(
                            CupertinoIcons.checkmark_seal_fill,
                            color: AppColors.brandTint,
                            size: 17,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Siswa Aktif • SMK Negeri 1 Beringin',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (user.website != null && user.website!.isNotEmpty) ...[
                        const SizedBox(height: 10),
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
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 11, vertical: 5.5),
                              decoration: BoxDecoration(
                                color: AppColors.infoBg,
                                borderRadius: BorderRadius.circular(100),
                                border: Border.all(color: AppColors.infoBorder),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    CupertinoIcons.link,
                                    size: 12,
                                    color: AppColors.brandTint,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      user.website!,
                                      style: GoogleFonts.inter(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.brandTint,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    CupertinoIcons.arrow_up_right,
                                    size: 11,
                                    color: AppColors.brandTint,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDapodikAcademicCard(BuildContext context, UserModel user) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppColors.cardDecoration(radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'DATA AKADEMIK & IDENTITAS',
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
                label: 'DAPODIK',
                icon: CupertinoIcons.building_2_fill,
                color: AppColors.brandTint,
                backgroundColor: AppColors.infoBg,
              ),
            ],
          ),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.separator),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'KELAS & ROMBEL',
                              style: GoogleFonts.inter(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              user.kelas,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textMain,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          user.kelas.contains('PPLG')
                              ? 'Pengembangan Perangkat Lunak & Gim'
                              : 'Kejuruan SMKN 1 Beringin',
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.brandTint,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.separator),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'NISN NASIONAL',
                                    style: GoogleFonts.inter(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textMuted,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                TactileScale(
                                  onTap: () => _copyToClipboard(
                                      context, user.nisn, 'NISN'),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                          color: AppColors.separator),
                                    ),
                                    child: Text(
                                      'Salin',
                                      style: GoogleFonts.inter(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.brandTint,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              user.nisn,
                              style: GoogleFonts.jetBrainsMono(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textMain,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'ID Siswa Kemendikbud',
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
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
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: GoogleFonts.inter(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: AppColors.textMuted,
          letterSpacing: 0.7,
        ),
      ),
    );
  }

  Widget _buildWhatsAppNotificationCard(BuildContext context, UserModel user) {
    final namaOrtu = (user.namaOrtu != null && user.namaOrtu!.isNotEmpty)
        ? user.namaOrtu!
        : 'Belum diatur';
    final noHpOrtu = (user.noHpOrtu != null && user.noHpOrtu!.isNotEmpty)
        ? user.noHpOrtu!
        : 'Belum diatur';
    final hasPhone = user.noHpOrtu != null && user.noHpOrtu!.isNotEmpty;

    return Container(
      decoration: AppColors.cardDecoration(radius: 18),
      padding: const EdgeInsets.all(15),
      child: Column(
        children: [
          Row(
            children: [
              IosIconSquircle(
                icon: CupertinoIcons.person_crop_circle_badge_checkmark,
                color: AppColors.success,
                backgroundColor: AppColors.successBg,
                size: 38,
                iconSize: 19,
                radius: 11,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nama Orang Tua / Wali',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      namaOrtu,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMain,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Divider(height: 1, indent: 50, color: AppColors.separator),
          const SizedBox(height: 11),
          TactileScale(
            pressedScale: 0.985,
            onTap: hasPhone
                ? () => _launchWhatsApp(user.noHpOrtu!)
                : () => _openEdit(context),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.successBg,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Center(child: WhatsAppBrandIcon(size: 24)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nomor WhatsApp Terdaftar',
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        noHpOrtu,
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color:
                              hasPhone ? AppColors.success : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  CupertinoIcons.chevron_right,
                  size: 14,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TactileScale(
            onTap: () {
              if (hasPhone) {
                _launchWhatsApp(user.noHpOrtu!);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Silakan lengkapi nomor WhatsApp Orang Tua terlebih dahulu.',
                      style:
                          GoogleFonts.inter(fontSize: 12, color: Colors.white),
                    ),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    backgroundColor: AppColors.primaryDeep,
                  ),
                );
              }
            },
            child: Container(
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.successBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.successBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const WhatsAppBrandIcon(size: 18),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Uji Pesan ke WhatsApp Wali',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.success,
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

  Widget _buildGroupedCard(List<Widget> children) {
    return Container(
      decoration: AppColors.cardDecoration(radius: 18),
      child: Column(children: children),
    );
  }

  Widget _buildTile({
    required IconData icon,
    required Color iconColor,
    Color? iconBg,
    required String label,
    required String value,
    Color? valueColor,
    bool isLast = false,
    VoidCallback? onTap,
  }) {
    return Column(
      children: [
        TactileScale(
          pressedScale: 0.985,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                IosIconSquircle(
                  icon: icon,
                  color: iconColor,
                  backgroundColor: iconBg,
                  size: 34,
                  iconSize: 16,
                  radius: 10,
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
                const SizedBox(width: 8),
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          value,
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
                        const SizedBox(width: 5),
                        Icon(
                          CupertinoIcons.chevron_right,
                          size: 13,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!isLast)
          Divider(height: 1, indent: 60, color: AppColors.separator),
      ],
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required Color iconColor,
    Color? iconBg,
    required String label,
    required VoidCallback onTap,
    Color? textColor,
    bool isLast = false,
  }) {
    return Column(
      children: [
        TactileScale(
          pressedScale: 0.985,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                IosIconSquircle(
                  icon: icon,
                  color: iconColor,
                  backgroundColor: iconBg,
                  size: 34,
                  iconSize: 16,
                  radius: 10,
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
                const SizedBox(width: 8),
                Icon(
                  CupertinoIcons.chevron_right,
                  size: 13,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
        if (!isLast)
          Divider(height: 1, indent: 60, color: AppColors.separator),
      ],
    );
  }

  Widget _buildFallback(UserModel user) {
    final parts = user.nama.trim().split(RegExp(r'\s+'));
    final initials = parts.length >= 2
        ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
        : (user.nama.isNotEmpty ? user.nama[0].toUpperCase() : 'S');
    return Container(
      color: AppColors.infoBg,
      alignment: Alignment.center,
      child: Text(
        initials,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: AppColors.brandTint,
        ),
      ),
    );
  }
}

class _ProfileWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 22);
    path.quadraticBezierTo(
      size.width * 0.25,
      size.height,
      size.width * 0.55,
      size.height - 13,
    );
    path.quadraticBezierTo(
      size.width * 0.82,
      size.height - 26,
      size.width,
      size.height - 16,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class WhatsAppBrandIcon extends StatelessWidget {
  final double size;
  const WhatsAppBrandIcon({super.key, this.size = 32});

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
        child: Icon(
          CupertinoIcons.phone_fill,
          size: size * 0.54,
          color: Colors.white,
        ),
      ),
    );
  }
}
