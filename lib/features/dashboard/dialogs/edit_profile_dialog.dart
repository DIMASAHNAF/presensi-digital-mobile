import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/models/user_model.dart';
import '../../../core/services/api_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ios_primitives.dart';

class EditProfileDialog extends StatefulWidget {
  final UserModel user;
  final ValueChanged<UserModel> onProfileUpdated;

  const EditProfileDialog({
    super.key,
    required this.user,
    required this.onProfileUpdated,
  });

  static Future<void> show(
    BuildContext context, {
    required UserModel user,
    required ValueChanged<UserModel> onProfileUpdated,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => EditProfileDialog(
        user: user,
        onProfileUpdated: onProfileUpdated,
      ),
    );
  }

  @override
  State<EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<EditProfileDialog> {
  final _picker = ImagePicker();

  late TextEditingController _usernameController;
  late TextEditingController _websiteController;
  late TextEditingController _namaOrtuController;
  late TextEditingController _noHpOrtuController;
  late TextEditingController _bioController;

  XFile? _newAvatarFile;
  XFile? _newBannerFile;
  bool _removeAvatar = false;
  bool _removeBanner = false;

  bool _isSaving = false;
  String? _alertMessage;
  bool _isAlertError = false;

  @override
  void initState() {
    super.initState();
    final u = widget.user;
    _usernameController = TextEditingController(text: u.username);
    _websiteController = TextEditingController(
      text: (u.website ?? '').replaceAll(RegExp(r'^https?:\/\/'), ''),
    );
    _namaOrtuController = TextEditingController(text: u.namaOrtu ?? '');
    _noHpOrtuController = TextEditingController(text: u.noHpOrtu ?? '');
    _bioController = TextEditingController(text: u.bio ?? '');
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _websiteController.dispose();
    _namaOrtuController.dispose();
    _noHpOrtuController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickBanner() async {
    try {
      final img = await _picker.pickImage(
          source: ImageSource.gallery, imageQuality: 85);
      if (img != null) {
        setState(() {
          _newBannerFile = img;
          _removeBanner = false;
        });
      }
    } catch (_) {}
  }

  Future<void> _pickAvatar() async {
    try {
      final img = await _picker.pickImage(
          source: ImageSource.gallery, imageQuality: 85);
      if (img != null) {
        setState(() {
          _newAvatarFile = img;
          _removeAvatar = false;
        });
      }
    } catch (_) {}
  }

  Future<void> _handleSave() async {
    final username = _usernameController.text.trim();
    if (username.isEmpty) {
      setState(() {
        _alertMessage = 'Username tidak boleh kosong.';
        _isAlertError = true;
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _alertMessage = null;
    });

    final res = await ApiService.updateProfile(
      username: username,
      website: _websiteController.text.trim(),
      namaOrtu: _namaOrtuController.text.trim(),
      noHpOrtu: _noHpOrtuController.text.trim(),
      bio: _bioController.text.trim(),
      avatarFile: _newAvatarFile,
      bannerFile: _newBannerFile,
      removeAvatar: _removeAvatar,
      removeBanner: _removeBanner,
    );

    if (!mounted) return;

    if (res.success && res.data != null) {
      widget.onProfileUpdated(res.data!);
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
         SnackBar(
          content: const Text('Profil berhasil diperbarui!'),
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      setState(() {
        _isSaving = false;
        _alertMessage = res.message;
        _isAlertError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      margin: EdgeInsets.only(bottom: bottomInset),
      decoration:  BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          //  Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Edit Profil Siswa',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textMain,
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(LucideIcons.x,
                        size: 16, color: AppColors.textMuted),
                  ),
                ),
              ],
            ),
          ),
           Divider(height: 1, color: AppColors.borderLight),

          //  Scrollable Body
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Banner Preview
                  _buildBannerSection(),

                  // 2. Avatar Circle overlapping banner
                  _buildAvatarSection(),

                  // 3. Form Inputs
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_alertMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _isAlertError
                                  ? AppColors.dangerBg
                                  : AppColors.successBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _isAlertError
                                    ? AppColors.dangerBorder
                                    : AppColors.successBorder,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _isAlertError
                                      ? LucideIcons.circleAlert
                                      : LucideIcons.circleCheck,
                                  size: 16,
                                  color: _isAlertError
                                      ? AppColors.danger
                                      : AppColors.success,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _alertMessage!,
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: _isAlertError
                                          ? AppColors.danger
                                          : AppColors.success,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                              .animate()
                              .fadeIn(duration: 200.ms)
                              .shake(hz: 3, offset: const Offset(3, 0)),
                          const SizedBox(height: 14),
                        ],

                        // Nama Lengkap (Locked)
                        _buildLockedField(
                          label: 'Nama Lengkap',
                          value: widget.user.name,
                          helper:
                              'Nama siswa diverifikasi langsung sesuai data Dapodik sekolah.',
                        ),
                        const SizedBox(height: 14),

                        // NISN & Kelas
                        Row(
                          children: [
                            Expanded(
                              child: _buildLockedField(
                                label: 'NISN',
                                value: widget.user.nisn.isNotEmpty
                                    ? widget.user.nisn
                                    : '-',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _buildLockedField(
                                label: 'Kelas',
                                value:
                                    widget.user.kelasNama ?? 'Reguler',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Username (Editable)
                        _buildEditableField(
                          label: 'Username',
                          controller: _usernameController,
                          prefix: Icon(LucideIcons.atSign,
                              size: 17, color: AppColors.textMuted),
                          suffix: Icon(LucideIcons.badgeCheck,
                              size: 17, color: AppColors.success),
                        ),
                        const SizedBox(height: 14),

                        // Website
                        _buildWebsiteField(),
                        const SizedBox(height: 14),

                        // Kontak Orang Tua
                        _buildKontakOrtuCard(),
                        const SizedBox(height: 14),

                        // Bio
                        _buildBioField(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          //  Footer Action Buttons
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration:  BoxDecoration(
              color: AppColors.surface,
              border: Border(
                  top: BorderSide(color: AppColors.borderLight, width: 0.5)),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: OutlinedButton(
                    onPressed:
                        _isSaving ? null : () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                      side: BorderSide(color: AppColors.borderLight, width: 1),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'Batal',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _handleSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white),
                            ),
                          )
                        : Text(
                            'Simpan Perubahan',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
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

  Widget _buildBannerSection() {
    final existingBannerUrl = ApiConstants.resolveStorageUrl(widget.user.banner);
    return Container(
      height: 120,
      width: double.infinity,
      color: AppColors.isDark
          ? const Color(0xFF1F222A)
          : const Color(0xFFE9EEF6),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!_removeBanner && _newBannerFile != null)
            (kIsWeb
                ? Image.network(
                    _newBannerFile!.path,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  )
                : Image.file(File(_newBannerFile!.path), fit: BoxFit.cover))
          else if (!_removeBanner && existingBannerUrl.isNotEmpty)
            CachedNetworkImage(
              imageUrl: existingBannerUrl,
              fit: BoxFit.cover,
              memCacheWidth: 960,
              fadeInDuration: const Duration(milliseconds: 180),
              placeholder: (_, __) => const SizedBox.shrink(),
              errorWidget: (_, __, ___) => const SizedBox.shrink(),
            ),

          Container(color: Colors.black.withOpacity(0.28)),

          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: _pickBanner,
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.55),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(LucideIcons.camera,
                        size: 18, color: Colors.white),
                  ),
                ),
                if (!_removeBanner &&
                    (_newBannerFile != null ||
                        existingBannerUrl.isNotEmpty)) ...[
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _newBannerFile = null;
                        _removeBanner = true;
                      });
                    },
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.55),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(LucideIcons.x,
                          size: 18, color: Colors.white),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarSection() {
    final existingAvatarUrl = ApiConstants.resolveStorageUrl(widget.user.avatar);
    final hasNewAvatar = !_removeAvatar && _newAvatarFile != null;

    return Transform.translate(
      offset: const Offset(0, -36),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                if (hasNewAvatar)
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.surface, width: 3.0),
                      color: AppColors.infoBg,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: kIsWeb
                        ? Image.network(
                            _newAvatarFile!.path,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Center(
                              child: Icon(
                                LucideIcons.user,
                                size: 32,
                                color: AppColors.brandTint,
                              ),
                            ),
                          )
                        : Image.file(
                            File(_newAvatarFile!.path),
                            fit: BoxFit.cover,
                          ),
                  )
                else
                  StudentAvatar(
                    imageUrl: _removeAvatar ? '' : existingAvatarUrl,
                    name: widget.user.name,
                    size: 84,
                    fontSize: 24,
                    ringColor: AppColors.surface,
                    ringWidth: 3.0,
                  ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: GestureDetector(
                    onTap: _pickAvatar,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.surface,
                          width: 2,
                        ),
                      ),
                      child: const Icon(LucideIcons.camera,
                          size: 13, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!_removeAvatar &&
                    (_newAvatarFile != null ||
                        existingAvatarUrl.isNotEmpty)) ...[
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _newAvatarFile = null;
                        _removeAvatar = true;
                      });
                    },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Hapus Foto',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    'Maks 2MB',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLockedField({
    required String label,
    required String value,
    String? helper,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            if (helper != null) ...[
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.warningBg,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.warningBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.lock, size: 10, color: AppColors.warning),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'Data Resmi Terkunci',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: AppColors.warning,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
        ),
        if (helper != null) ...[
          const SizedBox(height: 4),
          Text(
            helper,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: AppColors.textQuaternary,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildEditableField({
    required String label,
    required TextEditingController controller,
    Widget? prefix,
    Widget? suffix,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: TextField(
            controller: controller,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textMain,
            ),
            decoration: InputDecoration(
              prefixIcon: prefix,
              suffixIcon: suffix,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWebsiteField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Website / Instagram / Portfolio',
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 12),
                decoration:  BoxDecoration(
                  color: AppColors.background,
                  borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(13)),
                  border: Border(
                      right: BorderSide(color: AppColors.border)),
                ),
                child: Text(
                  'https://',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              Expanded(
                child: TextField(
                  controller: _websiteController,
                  style: GoogleFonts.inter(
                      fontSize: 13, color: AppColors.textMain),
                  decoration: const InputDecoration(
                    hintText: 'portofolio-kamu.id',
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                        horizontal: 12, vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildKontakOrtuCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.successBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.successBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const WhatsAppBrandIcon(size: 30),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kontak Orang Tua / Wali',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color:  AppColors.success,
                      ),
                    ),
                    Text(
                      'Notifikasi presensi otomatis akan dikirim ke nomor WhatsApp ini.',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        color:  AppColors.success,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Nama Orang Tua / Wali',
            style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color:  AppColors.success),
          ),
          const SizedBox(height: 4),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.successBorder),
            ),
            child: TextField(
              controller: _namaOrtuController,
              style: GoogleFonts.inter(
                  fontSize: 12, color: AppColors.textMain),
              decoration: const InputDecoration(
                hintText: 'Contoh: Bpk. Budi Santoso',
                border: InputBorder.none,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'No. WhatsApp Orang Tua',
            style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color:  AppColors.success),
          ),
          const SizedBox(height: 4),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.successBorder),
            ),
            child: TextField(
              controller: _noHpOrtuController,
              keyboardType: TextInputType.phone,
              style: GoogleFonts.inter(
                  fontSize: 12, color: AppColors.textMain),
              decoration: const InputDecoration(
                hintText: '083111536065',
                border: InputBorder.none,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBioField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Biografi',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _bioController,
              builder: (_, val, __) => Flexible(
                child: Text(
                  '${180 - val.text.length} karakter tersisa',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                      fontSize: 10, color: AppColors.textQuaternary),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: TextField(
            controller: _bioController,
            maxLines: 3,
            maxLength: 180,
            style: GoogleFonts.inter(
                fontSize: 13, color: AppColors.textMain),
            decoration: InputDecoration(
              hintText: 'Tulis bio singkat tentang kamu...',
              hintStyle: GoogleFonts.inter(
                  fontSize: 12, color: AppColors.textQuaternary),
              border: InputBorder.none,
              counterText: '',
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 10),
            ),
          ),
        ),
      ],
    );
  }
}
