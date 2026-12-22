import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/constants/app_version.dart';
import '../../core/services/api_service.dart';
import '../../core/services/school_branding.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ios_primitives.dart';
import '../splash/force_update_screen.dart';
import 'auth_router.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nisnController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _firstTimeHint = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _checkAppVersion();
  }

  Future<void> _checkAppVersion() async {
    try {
      final appCfg = await ApiService.getAppConfig();
      if (appCfg != null && mounted) {
        final minBuild = (appCfg['min_build'] as num?)?.toInt() ?? 0;
        if (kAppBuild < minBuild) {
          Navigator.of(context).pushReplacement(
            PageRouteBuilder(
              pageBuilder: (_, __, ___) => const ForceUpdateScreen(),
            ),
          );
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _nisnController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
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
      final res = await ApiService.login(
        _nisnController.text.trim(),
        _passwordController.text,
      );

      if (!mounted) return;

      if (res.success && res.data != null) {
        HapticFeedback.mediumImpact();
        final user = res.data!;
        Navigator.of(context).pushReplacement(
          CupertinoPageRoute(
            builder: (_) =>
                buildAuthDestination(resolveAuthStep(user), user),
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
        _errorMessage = 'Terjadi kesalahan sistem saat proses login.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _toggleFirstTimeHint() {
    HapticFeedback.selectionClick();
    setState(() {
      _firstTimeHint = !_firstTimeHint;
      if (_firstTimeHint) {
        _passwordController.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Official Crest + Co-Branding Badge
                    const Center(
                      child: SchoolCrestBadge(size: 82, padding: 12),
                    )
                        .animate()
                        .fadeIn(duration: 340.ms)
                        .scale(
                          begin: const Offset(0.86, 0.86),
                          end: const Offset(1.0, 1.0),
                          duration: 420.ms,
                          curve: Curves.easeOutBack,
                        ),

                    const SizedBox(height: 18),

                    // Figcraft 03 Brand Header
                    Text(
                      'Masuk Portal Siswa',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textMain,
                        letterSpacing: -0.5,
                      ),
                    )
                        .animate(delay: 80.ms)
                        .fadeIn(duration: 320.ms)
                        .slideY(
                            begin: 0.08, end: 0, curve: Curves.easeOutCubic),

                    const SizedBox(height: 4),

                    Text(
                      SchoolBranding.name,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ).animate(delay: 130.ms).fadeIn(duration: 320.ms),

                    const SizedBox(height: 12),

                    Center(
                      child: IosStatusPill(
                        label: 'Biometrik & Geofencing Aktif',
                        icon: LucideIcons.scanFace,
                        color: AppColors.brandTint,
                        backgroundColor: AppColors.infoBg,
                        borderColor: AppColors.infoBorder,
                      ),
                    ).animate(delay: 170.ms).fadeIn(duration: 320.ms),

                    const SizedBox(height: 24),

                    // Error Banner
                    if (_errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.dangerBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.dangerBorder,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              LucideIcons.alertCircle,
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
                                  height: 1.35,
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

                    // Figcraft 03 Clean Labeled Input Stack
                    _buildLabeledInput(
                      label: 'NISN atau Username',
                      child: TextFormField(
                        controller: _nisnController,
                        keyboardType: TextInputType.text,
                        textInputAction: TextInputAction.next,
                        style: GoogleFonts.inter(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMain,
                        ),
                        decoration: _inputDecoration(
                          hint: 'Masukkan NISN atau username siswa',
                          icon: LucideIcons.user,
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'NISN atau Username wajib diisi.';
                          }
                          return null;
                        },
                      ),
                    ).animate(delay: 200.ms).fadeIn(duration: 320.ms),

                    const SizedBox(height: 14),

                    _buildLabeledInput(
                      label: 'Kata Sandi',
                      child: TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _handleLogin(),
                        style: GoogleFonts.inter(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMain,
                        ),
                        decoration: _inputDecoration(
                          hint: _firstTimeHint
                              ? 'Biarkan kosong untuk aktivasi perdana'
                              : 'Masukkan kata sandi akun',
                          icon: LucideIcons.lock,
                          suffix: GestureDetector(
                            onTap: () => setState(
                                () => _obscurePassword = !_obscurePassword),
                            behavior: HitTestBehavior.opaque,
                            child: Icon(
                              _obscurePassword
                                  ? LucideIcons.eyeOff
                                  : LucideIcons.eye,
                              color: AppColors.textMuted,
                              size: 19,
                            ),
                          ),
                        ),
                        validator: (_) => null,
                      ),
                    ).animate(delay: 240.ms).fadeIn(duration: 320.ms),

                    if (_firstTimeHint) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(
                          color: AppColors.infoBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.infoBorder),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              LucideIcons.sparkles,
                              size: 15,
                              color: AppColors.brandTint,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Mode aktivasi perdana aktif: isi NISN Anda lalu ketuk Masuk tanpa kata sandi.',
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.brandTint,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ).animate().fadeIn(duration: 200.ms),
                    ],

                    const SizedBox(height: 20),

                    // Primary CTA
                    IosPrimaryButton(
                      label: 'Masuk',
                      trailingIcon: LucideIcons.arrowRight,
                      isLoading: _isLoading,
                      onPressed: _handleLogin,
                      height: 52,
                    ).animate(delay: 280.ms).fadeIn(duration: 320.ms),

                    const SizedBox(height: 12),

                    // Figcraft 03: Aktivasi akun pertama kali button
                    Center(
                      child: TactileScale(
                        onTap: _toggleFirstTimeHint,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          child: Text(
                            _firstTimeHint
                                ? 'Sudah punya kata sandi? Masuk biasa'
                                : 'Aktivasi akun pertama kali',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.brandTint,
                            ),
                          ),
                        ),
                      ),
                    ).animate(delay: 310.ms).fadeIn(duration: 320.ms),

                    const SizedBox(height: 14),

                    // Figcraft 03 Bantuan Card
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: AppColors.cardDecoration(radius: 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          IosIconSquircle(
                            icon: LucideIcons.info,
                            color: AppColors.brandTint,
                            backgroundColor: AppColors.infoBg,
                            size: 32,
                            iconSize: 16,
                            radius: 9,
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Text(
                              'Gunakan NISN resmi sekolah. Jika lupa kata sandi atau akun terkunci, hubungi wali kelas atau Tim IT ${SchoolBranding.name}.',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ).animate(delay: 340.ms).fadeIn(duration: 320.ms),

                    const SizedBox(height: 18),

                    // Register Link
                    Center(
                      child: TactileScale(
                        onTap: () {
                          Navigator.of(context).push(
                            CupertinoPageRoute(
                              builder: (_) => const RegisterScreen(),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 6),
                          child: Text.rich(
                            TextSpan(
                              text: 'Belum punya akun? ',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                              children: [
                                TextSpan(
                                  text: 'Daftar',
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    color: AppColors.brandTint,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ).animate(delay: 370.ms).fadeIn(duration: 320.ms),

                    const SizedBox(height: 22),

                    // Subtle Kolaborasi Sumut Berkah Co-Branding
                    const Center(
                      child: KolaborasiSumutLogo(height: 20),
                    ).animate(delay: 400.ms).fadeIn(duration: 360.ms),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabeledInput({
    required String label,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Container(
          decoration: AppColors.cardDecoration(radius: 14),
          child: child,
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.inter(
        color: AppColors.textQuaternary,
        fontSize: 13.5,
      ),
      prefixIcon: Icon(icon, color: AppColors.textMuted, size: 19),
      suffixIcon: suffix,
      border: InputBorder.none,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    );
  }
}
