import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/storage_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../auth/auth_router.dart';
import '../auth/login_screen.dart';
import '../dashboard/dashboard_screen.dart';

/// Zero-delay startup router: renders a dashboard skeleton silhouette on frame 0
/// and immediately transitions to LoginScreen or DashboardScreen with zero artificial wait.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _routeImmediately());
  }

  void _routeImmediately() {
    if (!mounted) return;
    final bool loggedIn = StorageService.isLoggedIn();
    final user = StorageService.getUser();
    final Widget destination;
    if (!loggedIn || user == null) {
      destination = const LoginScreen();
    } else {
      final step = resolveAuthStep(user);
      destination = step == AuthStep.dashboard
          ? const DashboardScreen()
          : buildAuthDestination(step, user);
    }

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (_, __, ___) => destination,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final overlay = AppColors.isDark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;
    final screenW = MediaQuery.of(context).size.width;
    final isWide = screenW > 560;

    return Scaffold(
      backgroundColor: isWide
          ? (AppColors.isDark
              ? const Color(0xFF0A0A0C)
              : const Color(0xFFE6ECF4))
          : AppColors.background,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: overlay.copyWith(statusBarColor: Colors.transparent),
        child: SafeArea(
          top: true,
          bottom: false,
          child: isWide
              ? Center(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 480),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      border: Border.symmetric(
                        vertical: BorderSide(
                          color: AppColors.separator,
                          width: 1.0,
                        ),
                      ),
                    ),
                    child: const DashboardSkeletonView(),
                  ),
                )
              : const DashboardSkeletonView(),
        ),
      ),
    );
  }
}
