import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/constants/app_version.dart';
import '../../core/models/dashboard_full_model.dart';
import '../../core/services/api_service.dart';
import '../../core/services/school_branding.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ios_primitives.dart';
import '../auth/auth_router.dart';
import '../auth/login_screen.dart';
import '../dashboard/dashboard_screen.dart';
import 'force_update_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _exitController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;
  DashboardFullModel? _preloadedDashboardData;

  @override
  void initState() {
    super.initState();
    // Preload dashboard data in parallel while splash animation runs
    if (StorageService.isLoggedIn()) {
      ApiService.getDashboardFull().then((res) {
        if (res.success && res.data != null) {
          _preloadedDashboardData = res.data;
        }
      }).catchError((_) {});
    }

    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.18).animate(
      CurvedAnimation(
        parent: _exitController,
        curve: Curves.easeInOutCubic,
      ),
    );

    _opacityAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _exitController,
        curve: const Interval(0.25, 1.0, curve: Curves.easeOut),
      ),
    );

    _startLaunchSequence();
  }

  @override
  void dispose() {
    _exitController.dispose();
    super.dispose();
  }

  Future<void> _startLaunchSequence() async {
    final appCfg = await ApiService.getAppConfig();
    if (appCfg != null) {
      final minBuild = (appCfg['min_build'] as num?)?.toInt() ?? 0;
      if (kAppBuild < minBuild) {
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => const ForceUpdateScreen(),
          ),
        );
        return;
      }
    }

    await Future.delayed(const Duration(milliseconds: 1850));
    if (!mounted) return;

    await _exitController.forward();
    if (!mounted) return;

    final bool loggedIn = StorageService.isLoggedIn();
    final user = StorageService.getUser();
    Widget destination;
    if (!loggedIn || user == null) {
      destination = const LoginScreen();
    } else {
      final step = resolveAuthStep(user);
      destination = step == AuthStep.dashboard
          ? DashboardScreen(initialData: _preloadedDashboardData)
          : buildAuthDestination(step, user);
    }

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 360),
        pageBuilder: (_, animation, __) => FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          ),
          child: destination,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final overlay = AppColors.isDark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: overlay.copyWith(statusBarColor: Colors.transparent),
        child: SafeArea(
          child: AnimatedBuilder(
            animation: _exitController,
            builder: (context, child) {
              return Opacity(
                opacity: _opacityAnimation.value,
                child: Transform.scale(
                  scale: _scaleAnimation.value,
                  child: child,
                ),
              );
            },
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Spacer(flex: 3),

                    // GPU-isolated 60fps concentric shockwave + Real School Crest
                    RepaintBoundary(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 132,
                            height: 132,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.primaryBlue.withOpacity(0.22),
                                width: 1.5,
                              ),
                            ),
                          )
                              .animate(onPlay: (c) => c.repeat())
                              .scale(
                                begin: const Offset(0.86, 0.86),
                                end: const Offset(1.32, 1.32),
                                duration: 1700.ms,
                                curve: Curves.easeOutCubic,
                              )
                              .fadeOut(duration: 1700.ms),
                          const SchoolCrestBadge(size: 102, padding: 14)
                              .animate()
                              .scale(
                                begin: const Offset(0.72, 0.72),
                                end: const Offset(1.0, 1.0),
                                duration: 560.ms,
                                curve: Curves.easeOutBack,
                              )
                              .fadeIn(duration: 320.ms),
                        ],
                      ),
                    ),

                    const SizedBox(height: 26),

                    // Figcraft 01 Title & School Subtitle
                    Text(
                      'Presensi Siswa',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textMain,
                        letterSpacing: -0.5,
                      ),
                    )
                        .animate(delay: 220.ms)
                        .fadeIn(duration: 360.ms)
                        .slideY(
                            begin: 0.12, end: 0, curve: Curves.easeOutCubic),

                    const SizedBox(height: 5),

                    Text(
                      SchoolBranding.name,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.brandTint,
                        letterSpacing: 0.1,
                      ),
                    )
                        .animate(delay: 320.ms)
                        .fadeIn(duration: 360.ms)
                        .slideY(
                            begin: 0.12, end: 0, curve: Curves.easeOutCubic),

                    const SizedBox(height: 36),

                    // Smooth 60fps iOS Progress Track
                    RepaintBoundary(
                      child: Container(
                        width: 140,
                        height: 4.5,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              width: 140,
                              decoration: BoxDecoration(
                                color: AppColors.primaryBlue,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            )
                                .animate()
                                .scaleX(
                                  begin: 0.12,
                                  end: 0.88,
                                  alignment: Alignment.centerLeft,
                                  duration: 1500.ms,
                                  curve: Curves.easeInOutCubic,
                                ),
                          ),
                        ),
                      ),
                    ).animate(delay: 400.ms).fadeIn(duration: 320.ms),

                    const Spacer(flex: 3),

                    // Official Kolaborasi Sumut Berkah Co-Branding Footer
                    Column(
                      children: [
                        const KolaborasiSumutLogo(height: 24),
                        const SizedBox(height: 8),
                        Text(
                          'Portal Presensi Siswa • v$kAppVersionName',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ).animate(delay: 520.ms).fadeIn(duration: 420.ms),

                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
