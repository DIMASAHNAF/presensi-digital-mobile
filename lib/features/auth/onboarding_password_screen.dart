import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/models/user_model.dart';
import '../../core/services/api_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ios_primitives.dart';
import 'auth_router.dart';
import 'login_screen.dart';

class OnboardingPasswordScreen extends StatefulWidget {
  final UserModel user;

  const OnboardingPasswordScreen({super.key, required this.user});

  @override
  State<OnboardingPasswordScreen> createState() =>
      _OnboardingPasswordScreenState();
}

class _OnboardingPasswordScreenState extends State<OnboardingPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  bool get _isLengthValid => _passwordController.text.length >= 6;
  bool get _isMatching =>
      _passwordController.text.isNotEmpty &&
      _passwordController.text == _confirmPasswordController.text;

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) {
      HapticFeedback.mediumImpact();
      return;
    }

    HapticFeedback.lightImpact();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await ApiService.updatePassword(
        _passwordController.text,
        _confirmPasswordController.text,
      );

      if (!mounted) return;

      if (res.success) {
        HapticFeedback.mediumImpact();
        final updatedUser =
            res.data ?? widget.user.copyWith(hasChangedPassword: true);
        Navigator.of(context).pushReplacement(
          CupertinoPageRoute(
            builder: (_) =>
                buildAuthDestination(resolveAuthStep(updatedUser), updatedUser),
          ),
        );
      } else {
        HapticFeedback.heavyImpact();
        setState(() {
          _errorMessage = res.message;
        });
      }
    } catch (e) {
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      setState(() {
        _errorMessage = 'Terjadi kesalahan sistem: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _handleLogout() async {
    final confirm = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Keluar dari Akun?'),
        content: const Text(
          'Proses penyiapan akun belum selesai. Anda harus login kembali untuk melanjutkannya.',
        ),
        actions: [
          CupertinoDialogAction(
            child: const Text('Batal'),
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await StorageService.clear();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        CupertinoPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayName = widget.user.name.split(' ').first;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Figcraft 05 Top Nav Bar
                    Row(
                      children: [
                        const SizedBox(width: 56),
                        Expanded(
                          child: Text(
                            'Aktivasi Akun · 2/3',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textMain,
                            ),
                          ),
                        ),
                        TactileScale(
                          onTap: _handleLogout,
                          child: SizedBox(
                            width: 56,
                            child: Text(
                              'Batal',
                              textAlign: TextAlign.right,
                              style: GoogleFonts.inter(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.danger,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Figcraft 05 3-Step Stepper
                    _buildStepperHeader(),

                    const SizedBox(height: 24),

                    Center(
                      child: IosIconSquircle(
                        icon: CupertinoIcons.lock_shield_fill,
                        color: AppColors.brandTint,
                        backgroundColor: AppColors.infoBg,
                        size: 68,
                        iconSize: 32,
                        radius: 20,
                      ),
                    ).animate().scale(
                          begin: const Offset(0.85, 0.85),
                          end: const Offset(1.0, 1.0),
                          duration: 360.ms,
                          curve: Curves.easeOutBack,
                        ),

                    const SizedBox(height: 16),

                    Text(
                      'Buat Kata Sandi',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textMain,
                        letterSpacing: -0.4,
                      ),
                    ).animate(delay: 80.ms).fadeIn(duration: 300.ms),

                    const SizedBox(height: 6),

                    Text(
                      'Halo, $displayName! Buat kata sandi pribadi untuk melindungi akun presensi Anda.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                    ).animate(delay: 140.ms).fadeIn(duration: 300.ms),

                    const SizedBox(height: 22),

                    if (_errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.dangerBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.dangerBorder),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              CupertinoIcons.exclamationmark_circle_fill,
                              color: AppColors.danger,
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: GoogleFonts.inter(
                                  fontSize: 12.5,
                                  color: AppColors.danger,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                          .animate()
                          .fadeIn(duration: 220.ms)
                          .shake(hz: 3, offset: const Offset(3, 0)),
                      const SizedBox(height: 16),
                    ],

                    // Grouped Input Card
                    Container(
                      decoration: AppColors.cardDecoration(radius: 18),
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.next,
                            onChanged: (_) => setState(() {}),
                            style: GoogleFonts.inter(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMain,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Kata Sandi Baru (Min. 6 Karakter)',
                              hintStyle: GoogleFonts.inter(
                                color: AppColors.textQuaternary,
                                fontSize: 13.5,
                              ),
                              prefixIcon: Icon(
                                CupertinoIcons.lock_fill,
                                color: AppColors.textMuted,
                                size: 19,
                              ),
                              suffixIcon: GestureDetector(
                                onTap: () => setState(
                                    () => _obscurePassword = !_obscurePassword),
                                behavior: HitTestBehavior.opaque,
                                child: Icon(
                                  _obscurePassword
                                      ? CupertinoIcons.eye_slash
                                      : CupertinoIcons.eye,
                                  color: AppColors.textMuted,
                                  size: 19,
                                ),
                              ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 15,
                              ),
                            ),
                            validator: (val) {
                              if (val == null || val.trim().length < 6) {
                                return 'Kata sandi minimal 6 karakter.';
                              }
                              return null;
                            },
                          ),
                          Divider(
                              height: 1,
                              indent: 48,
                              color: AppColors.separator),
                          TextFormField(
                            controller: _confirmPasswordController,
                            obscureText: _obscureConfirm,
                            textInputAction: TextInputAction.done,
                            onChanged: (_) => setState(() {}),
                            onFieldSubmitted: (_) => _handleSubmit(),
                            style: GoogleFonts.inter(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMain,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Ulangi Kata Sandi Baru',
                              hintStyle: GoogleFonts.inter(
                                color: AppColors.textQuaternary,
                                fontSize: 13.5,
                              ),
                              prefixIcon: Icon(
                                CupertinoIcons.checkmark_shield_fill,
                                color: AppColors.textMuted,
                                size: 19,
                              ),
                              suffixIcon: GestureDetector(
                                onTap: () => setState(
                                    () => _obscureConfirm = !_obscureConfirm),
                                behavior: HitTestBehavior.opaque,
                                child: Icon(
                                  _obscureConfirm
                                      ? CupertinoIcons.eye_slash
                                      : CupertinoIcons.eye,
                                  color: AppColors.textMuted,
                                  size: 19,
                                ),
                              ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 15,
                              ),
                            ),
                            validator: (val) {
                              if (val == null || val.isEmpty) {
                                return 'Konfirmasi kata sandi wajib diisi.';
                              }
                              if (val != _passwordController.text) {
                                return 'Konfirmasi kata sandi tidak cocok.';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ).animate(delay: 180.ms).fadeIn(duration: 320.ms),

                    const SizedBox(height: 14),

                    // Figcraft 05 White Criteria Checklist Card
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: AppColors.cardDecoration(radius: 16),
                      child: Column(
                        children: [
                          _buildCriterionItem(
                            isValid: _isLengthValid,
                            text: 'Minimal 6 karakter huruf atau angka',
                          ),
                          const SizedBox(height: 8),
                          _buildCriterionItem(
                            isValid: _isMatching,
                            text: 'Konfirmasi kata sandi cocok',
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    IosPrimaryButton(
                      label: 'Simpan & Lanjut Rekam Wajah',
                      trailingIcon: CupertinoIcons.arrow_right,
                      isLoading: _isLoading,
                      onPressed: _handleSubmit,
                      height: 52,
                    ).animate(delay: 240.ms).fadeIn(duration: 320.ms),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepperHeader() {
    const labels = ['1 · Data Diri', '2 · Kata Sandi', '3 · Rekam Wajah'];
    return Row(
      children: List.generate(3, (i) {
        final isActive = i <= 1;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i < 2 ? 8 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  labels[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                    color:
                        isActive ? AppColors.brandTint : AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  height: 3.5,
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.primaryBlue
                        : AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildCriterionItem({required bool isValid, required String text}) {
    return Row(
      children: [
        Icon(
          isValid
              ? CupertinoIcons.checkmark_circle_fill
              : CupertinoIcons.circle,
          size: 16,
          color: isValid ? AppColors.success : AppColors.textQuaternary,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              color: isValid ? AppColors.success : AppColors.textSecondary,
              fontWeight: isValid ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
