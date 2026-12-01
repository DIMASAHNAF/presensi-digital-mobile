import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/models/kelas_model.dart';
import '../../core/services/api_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ios_primitives.dart';
import '../dashboard/dashboard_screen.dart';
import '../enrollment/enroll_wajah_screen.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _nisnController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _namaOrtuController = TextEditingController();
  final _noHpOrtuController = TextEditingController();

  KelasModel? _selectedKelas;
  List<KelasModel> _kelasList = [];
  bool _isLoadingKelas = true;

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadKelas();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _nisnController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _namaOrtuController.dispose();
    _noHpOrtuController.dispose();
    super.dispose();
  }

  Future<void> _loadKelas() async {
    final res = await ApiService.getKelas();
    if (!mounted) return;
    setState(() {
      _isLoadingKelas = false;
      if (res.success && res.data != null) {
        _kelasList = res.data!;
      } else {
        _errorMessage = res.message;
      }
    });
  }

  void _proceedToFace() {
    if (!_formKey.currentState!.validate()) {
      HapticFeedback.mediumImpact();
      return;
    }
    if (_selectedKelas == null) {
      HapticFeedback.heavyImpact();
      setState(() => _errorMessage = 'Kelas wajib dipilih.');
      return;
    }
    if (_passwordController.text != _confirmController.text) {
      HapticFeedback.heavyImpact();
      setState(() => _errorMessage = 'Konfirmasi password tidak cocok.');
      return;
    }

    HapticFeedback.lightImpact();
    Navigator.of(context)
        .push(
      CupertinoPageRoute(
        builder: (_) => EnrollWajahScreen(
          onSubmitExternal: (images) => ApiService.register(
            name: _nameController.text,
            username: _usernameController.text,
            nisn: _nisnController.text,
            kelasId: _selectedKelas!.id,
            password: _passwordController.text,
            passwordConfirmation: _confirmController.text,
            faceImagesBase64: images,
            namaOrtu: _namaOrtuController.text.trim().isEmpty
                ? null
                : _namaOrtuController.text.trim(),
            noHpOrtu: _noHpOrtuController.text.trim().isEmpty
                ? null
                : _noHpOrtuController.text.trim(),
          ),
        ),
      ),
    )
        .then((registered) {
      if (registered == true && mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          CupertinoPageRoute(builder: (_) => const DashboardScreen()),
          (route) => false,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Figcraft 04 Top Nav Bar
                    Row(
                      children: [
                        TactileScale(
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.separator),
                            ),
                            child: Icon(
                              CupertinoIcons.chevron_back,
                              size: 18,
                              color: AppColors.brandTint,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'Buat Akun · 1/3',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textMain,
                            ),
                          ),
                        ),
                        const SizedBox(width: 38),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Figcraft 04 3-Step Linear Stepper
                    _buildThreeStepHeader(activeStep: 1),

                    const SizedBox(height: 20),

                    Text(
                      'Data Diri Siswa',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textMain,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Lengkapi identitas sesuai data resmi sekolah.',
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                      ),
                    ),

                    const SizedBox(height: 18),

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
                      ),
                      const SizedBox(height: 14),
                    ],

                    _buildFieldCard()
                        .animate()
                        .fadeIn(duration: 320.ms, curve: Curves.easeOutCubic),

                    const SizedBox(height: 20),

                    IosPrimaryButton(
                      label: 'Lanjut Rekam Wajah',
                      trailingIcon: CupertinoIcons.arrow_right_circle_fill,
                      onPressed: _proceedToFace,
                      height: 52,
                    ),

                    const SizedBox(height: 16),

                    Center(
                      child: TactileScale(
                        onTap: () {
                          Navigator.of(context).pushReplacement(
                            CupertinoPageRoute(
                                builder: (_) => const LoginScreen()),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 6),
                          child: Text.rich(
                            TextSpan(
                              text: 'Sudah punya akun? ',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                              children: [
                                TextSpan(
                                  text: 'Masuk',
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
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildThreeStepHeader({required int activeStep}) {
    const labels = ['1 · Data Diri', '2 · Kata Sandi', '3 · Rekam Wajah'];
    return Row(
      children: List.generate(3, (i) {
        final stepNum = i + 1;
        final isActive = stepNum <= activeStep;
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

  Widget _buildFieldCard() {
    return Container(
      decoration: AppColors.cardDecoration(radius: 18),
      child: Column(
        children: [
          _field(
            controller: _nameController,
            hint: 'Nama Lengkap',
            icon: CupertinoIcons.person,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Nama wajib diisi.' : null,
          ),
          _divider(),
          _field(
            controller: _usernameController,
            hint: 'Username (huruf/angka/_)',
            icon: CupertinoIcons.at,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Username wajib diisi.';
              if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(v.trim())) {
                return 'Username hanya huruf, angka, strip, underscore.';
              }
              return null;
            },
          ),
          _divider(),
          _field(
            controller: _nisnController,
            hint: 'NISN (10 digit)',
            icon: CupertinoIcons.number,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'NISN wajib diisi.';
              if (v.trim().length != 10) return 'NISN harus 10 digit angka.';
              return null;
            },
          ),
          _divider(),
          _buildKelasDropdown(),
          _divider(),
          _field(
            controller: _passwordController,
            hint: 'Password (min 6 karakter)',
            icon: CupertinoIcons.lock,
            obscure: _obscurePassword,
            onToggleObscure: () =>
                setState(() => _obscurePassword = !_obscurePassword),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Password wajib diisi.';
              if (v.length < 6) return 'Password minimal 6 karakter.';
              return null;
            },
          ),
          _divider(),
          _field(
            controller: _confirmController,
            hint: 'Konfirmasi Password',
            icon: CupertinoIcons.lock_shield,
            obscure: _obscureConfirm,
            onToggleObscure: () =>
                setState(() => _obscureConfirm = !_obscureConfirm),
            validator: (v) {
              if (v != _passwordController.text) {
                return 'Konfirmasi password tidak cocok.';
              }
              return null;
            },
          ),
          _divider(),
          _field(
            controller: _namaOrtuController,
            hint: 'Nama Orang Tua / Wali (opsional)',
            icon: CupertinoIcons.person_2,
          ),
          _divider(),
          _field(
            controller: _noHpOrtuController,
            hint: 'No. WhatsApp Wali Murid (opsional)',
            icon: CupertinoIcons.phone,
            keyboardType: TextInputType.phone,
          ),
        ],
      ),
    );
  }

  Widget _divider() =>
      Divider(height: 1, indent: 48, color: AppColors.separator);

  Widget _field({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscure = false,
    VoidCallback? onToggleObscure,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      style: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.textMain,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle:
            GoogleFonts.inter(color: AppColors.textQuaternary, fontSize: 13.5),
        prefixIcon: Icon(icon, color: AppColors.textMuted, size: 19),
        suffixIcon: onToggleObscure != null
            ? GestureDetector(
                onTap: onToggleObscure,
                behavior: HitTestBehavior.opaque,
                child: Icon(
                  obscure ? CupertinoIcons.eye_slash : CupertinoIcons.eye,
                  color: AppColors.textMuted,
                  size: 18,
                ),
              )
            : null,
        border: InputBorder.none,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      ),
      validator: validator,
    );
  }

  Widget _buildKelasDropdown() {
    if (_isLoadingKelas) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: CupertinoActivityIndicator(radius: 10),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: DropdownButtonFormField<KelasModel>(
        value: _selectedKelas,
        isExpanded: true,
        dropdownColor: AppColors.surface,
        icon: Icon(CupertinoIcons.chevron_down,
            size: 15, color: AppColors.textMuted),
        decoration: InputDecoration(
          prefixIcon: Icon(CupertinoIcons.building_2_fill,
              color: AppColors.textMuted, size: 19),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        ),
        hint: Text(
          'Pilih Kelas',
          style: GoogleFonts.inter(
              color: AppColors.textQuaternary, fontSize: 13.5),
        ),
        items: _kelasList
            .map((k) => DropdownMenuItem<KelasModel>(
                  value: k,
                  child: Text(
                    k.namaKelas,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMain,
                    ),
                  ),
                ))
            .toList(),
        onChanged: (k) => setState(() => _selectedKelas = k),
        validator: (_) =>
            _selectedKelas == null ? 'Kelas wajib dipilih.' : null,
      ),
    );
  }
}
