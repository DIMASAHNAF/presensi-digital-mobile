import 'dart:async';
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../core/models/dashboard_full_model.dart';
import '../../core/models/user_model.dart';
import '../../core/services/api_service.dart';
import '../../core/services/location_service.dart';
import '../../core/services/scan_queue_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ios_primitives.dart';
import '../../core/widgets/skeleton.dart';
import '../auth/login_screen.dart';
import '../enrollment/enroll_wajah_screen.dart';
import '../scanner/scanner_screen.dart';
import 'dialogs/rekap_kehadiran_dialog.dart';
import 'tabs/beranda_tab.dart';
import 'tabs/kehadiran_tab.dart';
import 'tabs/profil_tab.dart';
import 'tabs/teman_tab.dart';

//  DASHBOARD SCREEN — Portal Siswa SMKN 1 Beringin (Enterprise iOS 18)
//  60 FPS Clock Isolation via ValueNotifier + Official Co-Branded School Header

class DashboardScreen extends StatefulWidget {
  final DashboardFullModel? initialData;
  const DashboardScreen({super.key, this.initialData});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
  DashboardFullModel? _data;
  GeofenceResult? _geofenceResult;
  final ValueNotifier<GeofenceResult?> _geofenceNotifier =
      ValueNotifier<GeofenceResult?>(null);

  // 60 FPS Optimization: Isolated 1-second WIB clock prevents full Dashboard rebuilds!
  final ValueNotifier<String> _clockNotifier = ValueNotifier<String>('');

  StreamSubscription<Position>? _positionSub;
  Position? _lastPosition;
  bool _isRefreshingLocation = false;
  bool _isVerifyingInitialLocation = false;

  bool _isLoading = true;
  String? _errorMessage;
  late Timer _clockTimer;
  Timer? _pollTimer;
  bool _isPolling = false;
  int _pendingScans = 0;
  int _tickCounter = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _updateClock();
    _clockTimer =
        Timer.periodic(const Duration(seconds: 1), (_) => _updateClock());
    _pollTimer =
        Timer.periodic(const Duration(seconds: 5), (_) => _pollSession());
    if (widget.initialData != null) {
      _data = widget.initialData;
      _isLoading = false;
      _initLocationTracking();
    } else {
      _loadInitialData();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopLocationStream();
    _geofenceNotifier.dispose();
    _clockNotifier.dispose();
    _pollTimer?.cancel();
    _clockTimer.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _stopLocationStream();
    } else if (state == AppLifecycleState.resumed) {
      if (_data?.geofencing != null) {
        _initLocationTracking(forceVerify: true);
      }
    }
  }

  void _setGeofenceResult(GeofenceResult? res) {
    if (res?.position != null && !(res?.isMocked ?? false)) {
      _lastPosition = res!.position;
    }
    _geofenceNotifier.value = res;
    if (mounted) {
      setState(() => _geofenceResult = res);
    }
  }

  void _stopLocationStream() {
    _positionSub?.cancel();
    _positionSub = null;
  }

  Future<void> _initLocationTracking({bool forceVerify = false}) async {
    final cfg = _data?.geofencing;
    if (cfg == null) return;
    if (_isVerifyingInitialLocation && !forceVerify) return;
    _isVerifyingInitialLocation = true;
    try {
      final geoRes = await LocationService.verifyGeofence(
        cfg,
        networkConfig: _data?.network,
      );
      if (!mounted) return;
      _setGeofenceResult(geoRes);
      await _startLocationStreamIfAllowed();
    } finally {
      _isVerifyingInitialLocation = false;
    }
  }

  Future<void> _startLocationStreamIfAllowed() async {
    if (_positionSub != null || !mounted) return;
    if (!await LocationService.hasActivePermission()) return;
    if (!mounted) return;

    try {
      _positionSub = LocationService.positionStream().listen(
        (Position pos) async {
          if (!mounted || _data?.geofencing == null) return;
          _lastPosition = pos;
          final nativeMock = await LocationService.isMockLocation();
          if (!mounted || _data?.geofencing == null) return;
          final evaluated = LocationService.evaluatePosition(
            pos,
            _data!.geofencing!,
            networkConfig: _data!.network,
            isNativeMocked: nativeMock,
          );
          _setGeofenceResult(evaluated);
        },
        onError: (_) {
          _stopLocationStream();
        },
        cancelOnError: false,
      );
    } catch (_) {
      _stopLocationStream();
    }
  }

  Future<void> _refreshPendingScans() async {
    final n = await ScanQueueService.pendingCount();
    if (mounted && n != _pendingScans) setState(() => _pendingScans = n);
  }

  void _updateClock() {
    final now =
        DateTime.now().toUtc().add(const Duration(hours: 7)); // WIB (UTC+7)
    final formatted = DateFormat('HH:mm:ss').format(now);
    _clockNotifier.value = '$formatted WIB';
    _tickCounter++;
    if (_tickCounter % 5 == 0) {
      _refreshPendingScans();
    }
  }

  Future<void> _pollSession() async {
    if (_isPolling || _data == null) return;
    _isPolling = true;
    try {
      final res = await ApiService.getActiveSession();
      if (mounted && res.success && res.data != null) {
        final polled = _data!.applySessionPoll(res.data!);
        setState(() => _data = polled);
        if (polled.geofencing != null) {
          if (_lastPosition != null) {
            final evaluated = LocationService.evaluatePosition(
              _lastPosition!,
              polled.geofencing!,
              networkConfig: polled.network,
              isNativeMocked: _geofenceResult?.isMocked ?? false,
            );
            _setGeofenceResult(evaluated);
            if (_positionSub == null) {
              _startLocationStreamIfAllowed();
            }
          } else if (_positionSub == null && !_isVerifyingInitialLocation) {
            _initLocationTracking();
          }
        }
      }
    } finally {
      _isPolling = false;
    }
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final res = await ApiService.getDashboardFull();
    if (!mounted) return;

    if (res.success && res.data != null) {
      _data = res.data;
      setState(() => _isLoading = false);
      _initLocationTracking(forceVerify: true);
    } else {
      setState(() {
        _isLoading = false;
        _errorMessage = res.message;
      });
    }
  }

  void _openEnrollment() {
    HapticFeedback.lightImpact();
    Navigator.of(context)
        .push(
          CupertinoPageRoute(
            builder: (_) => const EnrollWajahScreen(),
          ),
        )
        .then((_) => _loadInitialData());
  }

  void _openScanner() {
    if (_data == null) {
      _showToast('Data presensi belum siap.');
      return;
    }

    if (!_data!.user.isFaceEnrolled) {
      HapticFeedback.heavyImpact();
      _showToast(
          'Wajah belum terdaftar. Silakan rekam biometrik wajah terlebih dahulu.');
      _openEnrollment();
      return;
    }

    if (_data!.geofencing == null) {
      _showToast('Konfigurasi presensi belum siap.');
      return;
    }

    Navigator.of(context)
        .push(
          CupertinoPageRoute(
            builder: (_) => ScannerScreen(
              geofenceConfig: _data!.geofencing!,
              sessionDetail: _data!.sesi,
              networkConfig: _data!.network,
              canScanMorning: _data!.canScanMorning,
            ),
          ),
        )
        .then((_) => _loadInitialData());
  }

  void _openRekapModal() {
    if (_data == null) return;
    HapticFeedback.lightImpact();
    RekapKehadiranDialog.show(context, data: _data!);
  }

  Future<void> _refreshLocation() async {
    if (_data == null || _data!.geofencing == null || _isRefreshingLocation) {
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() => _isRefreshingLocation = true);
    _showToast('Mengunci koordinat GPS terbaru...');
    try {
      final geoRes = await LocationService.verifyGeofence(
        _data!.geofencing!,
        networkConfig: _data!.network,
      );
      if (!mounted) return;
      _setGeofenceResult(geoRes);
      await _startLocationStreamIfAllowed();

      if (!mounted) return;
      final isPolygon = _data!.geofencing!.mode == 'polygon' &&
          _data!.geofencing!.polygonPoints.length >= 3;
      final maxRadius = _data!.geofencing!.radiusMeters.toInt();

      if (geoRes.issue == LocationIssue.serviceDisabled) {
        _showActionToast(
          'GPS perangkat sedang mati. Nyalakan Lokasi untuk presensi.',
          actionLabel: 'Aktifkan',
          onAction: () => LocationService.openLocationSettings(),
        );
        return;
      }
      if (geoRes.issue == LocationIssue.permissionDeniedForever) {
        _showActionToast(
          'Izin lokasi diblokir. Aktifkan di Pengaturan Aplikasi.',
          actionLabel: 'Pengaturan',
          onAction: () => LocationService.openAppSettings(),
        );
        return;
      }
      _showToast(geoRes.isInside
          ? (geoRes.verifiedByWifi
              ? 'Terverifikasi melalui jaringan WiFi resmi sekolah.'
              : geoRes.geofencingDisabled
                  ? 'Geofencing sedang nonaktif. Presensi diizinkan dari lokasi saat ini.'
                  : 'Lokasi valid: ${geoRes.distanceMeters.toStringAsFixed(0)} m dari sekolah.')
          : (geoRes.errorMessage ??
              (isPolygon
                  ? 'Di luar batas area sekolah: ${geoRes.distanceMeters > 2000 ? '>2 km' : '${geoRes.distanceMeters.toStringAsFixed(0)} m'} dari batas.'
                  : 'Di luar area sekolah: ${geoRes.distanceMeters > 2000 ? '>2 km' : '${geoRes.distanceMeters.toStringAsFixed(0)} m'} (Maks ${maxRadius}m).')));
    } finally {
      if (mounted) {
        setState(() => _isRefreshingLocation = false);
      }
    }
  }

  void _showActionToast(
    String message, {
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(
              fontWeight: FontWeight.w600, color: Colors.white),
        ),
        action: SnackBarAction(
          label: actionLabel,
          textColor: AppColors.info,
          onPressed: onAction,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        backgroundColor: AppColors.primaryDeep,
        margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      ),
    );
  }

  void _showToast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(
              fontWeight: FontWeight.w600, color: Colors.white),
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        backgroundColor: AppColors.primaryDeep,
        margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      ),
    );
  }

  void _handleProfileUpdated(UserModel updatedUser) {
    if (_data != null) {
      setState(() {
        _data = _data!.copyWith(user: updatedUser);
      });
    }
  }

  /// Figcraft 17B — Panduan Kehadiran Modal
  void _showPanduanDialog() {
    final radiusM = _data?.geofencing?.radiusMeters.toInt() ?? 110;
    final rules = [
      '1. Presensi pagi dibuka pukul 06:30 – 07:30 WIB (Tepat Waktu).',
      '2. Pastikan berada di area sekolah (radius ${radiusM}m) atau WiFi resmi sekolah.',
      '3. Matikan lokasi palsu (Fake GPS) sebelum memindai.',
      '4. Hadapkan wajah lurus ke kamera ponsel dengan pencahayaan cukup.',
      '5. Izin dan sakit diajukan langsung oleh Orang Tua ke Wali Kelas.',
    ];

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surface,
        insetPadding: const EdgeInsets.symmetric(horizontal: 22),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IosIconSquircle(
                    icon: CupertinoIcons.book_fill,
                    color: AppColors.brandTint,
                    backgroundColor: AppColors.infoBg,
                    size: 38,
                    iconSize: 18,
                    radius: 11,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Panduan Kehadiran',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textMain,
                            letterSpacing: -0.3,
                          ),
                        ),
                        Text(
                          'Aturan resmi SMK Negeri 1 Beringin',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              for (final rule in rules) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.separator),
                  ),
                  child: Text(
                    rule,
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMain,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              IosPrimaryButton(
                label: 'Mengerti',
                height: 46,
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmLogout() {
    final userName = _data?.user.nama ?? 'Siswa';
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(
          'Keluar dari Akun?',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
        ),
        content: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            'Sesi aktif $userName akan diakhiri dari perangkat ini.',
            style: GoogleFonts.inter(fontSize: 13),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () async {
              Navigator.of(ctx).pop();
              await StorageService.clear();
              if (!mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                CupertinoPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final overlayStyle = AppColors.isDark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;
    final screenW = MediaQuery.of(context).size.width;
    final isWide = screenW > 560;

    final bodyContent = _isLoading
        ? _buildSkeletonLoading()
        : _errorMessage != null
            ? _buildErrorState()
            : _buildMainContent();

    return Scaffold(
      backgroundColor: isWide
          ? (AppColors.isDark
              ? const Color(0xFF0A0A0C)
              : const Color(0xFFE6ECF4))
          : AppColors.background,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: overlayStyle.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
        ),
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
                      boxShadow: AppColors.isDark
                          ? null
                          : [
                              BoxShadow(
                                color: AppColors.shadow.withOpacity(0.08),
                                blurRadius: 32,
                                offset: const Offset(0, 8),
                              ),
                            ],
                    ),
                    child: bodyContent,
                  ),
                )
              : bodyContent,
        ),
      ),
    );
  }

  Widget _buildMainContent() {
    if (_data == null) return const SizedBox.shrink();

    const tabSubtitles = [
      'Portal Siswa',
      'Kehadiran & Rekap',
      'Teman Sekelas',
      'Profil & Pengaturan',
    ];

    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Figcraft Official Co-Branded Institutional Header (SMKN 1 Beringin + Kolaborasi Sumut Berkah)
            SchoolBrandHeader(
              subtitle: tabSubtitles[_currentIndex.clamp(0, 3)],
            ),

            // Active Tab Content
            Expanded(
              child: IndexedStack(
                index: _currentIndex,
                children: [
                  BerandaTab(
                    data: _data!,
                    geofenceResult: _geofenceResult,
                    geofenceListenable: _geofenceNotifier,
                    clockListenable: _clockNotifier,
                    isRefreshingLocation: _isRefreshingLocation,
                    currentTimeWIB: _clockNotifier.value,
                    onOpenScanner: _openScanner,
                    onOpenEnrollment: _openEnrollment,
                    onOpenRekap: _openRekapModal,
                    onOpenKehadiran: () => setState(() => _currentIndex = 1),
                    onOpenTeman: () => setState(() => _currentIndex = 2),
                    onOpenPanduan: _showPanduanDialog,
                    onRefreshLocation: _refreshLocation,
                    onProfileUpdated: _handleProfileUpdated,
                  ),
                  KehadiranTab(
                    data: _data!,
                    onOpenRekap: _openRekapModal,
                  ),
                  TemanTab(data: _data!),
                  ProfilTab(
                    data: _data!,
                    onOpenEnrollment: _openEnrollment,
                    onProfileUpdated: _handleProfileUpdated,
                    onLogout: _confirmLogout,
                  ),
                ],
              ),
            ),
          ],
        ),

        // Figcraft State 04: Floating Offline Sync Queue Banner
        if (_pendingScans > 0)
          Positioned(
            top: 64,
            left: 16,
            right: 16,
            child: _buildPendingBanner(),
          ),

        // Apple iOS 18 Translucent Frosted Tab Bar
        _buildIosBottomTabBar(),
      ],
    );
  }

  Widget _buildPendingBanner() {
    return TactileScale(
      onTap: () async {
        final sent = await ScanQueueService.syncPending();
        await _refreshPendingScans();
        if (!mounted) return;
        _showToast(
          sent > 0
              ? '$sent presensi offline berhasil dikirim.'
              : 'Belum bisa terhubung. Data akan dikirim otomatis saat koneksi pulih.',
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: AppColors.warningBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.warningBorder),
          boxShadow: AppColors.isDark
              ? null
              : [
                  BoxShadow(
                    color: AppColors.shadow.withOpacity(0.08),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Row(
          children: [
            IosIconSquircle(
              icon: CupertinoIcons.cloud_upload_fill,
              color: AppColors.warning,
              backgroundColor: AppColors.warning.withOpacity(0.14),
              size: 32,
              iconSize: 16,
              radius: 9,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$_pendingScans presensi tersimpan lokal',
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.warningText,
                    ),
                  ),
                  Text(
                    'Ketuk Kirim atau tunggu jaringan pulih otomatis',
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      color: AppColors.warningText.withOpacity(0.85),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.warning,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Kirim',
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 240.ms).slideY(begin: -0.2, end: 0);
  }

  static const List<
          ({String title, IconData activeIcon, IconData inactiveIcon})>
      _navItems = [
    (
      title: 'Beranda',
      activeIcon: CupertinoIcons.house_fill,
      inactiveIcon: CupertinoIcons.house,
    ),
    (
      title: 'Kehadiran',
      activeIcon: CupertinoIcons.calendar_today,
      inactiveIcon: CupertinoIcons.calendar,
    ),
    (
      title: 'Teman',
      activeIcon: CupertinoIcons.person_2_fill,
      inactiveIcon: CupertinoIcons.person_2,
    ),
    (
      title: 'Profil',
      activeIcon: CupertinoIcons.person_crop_circle_fill,
      inactiveIcon: CupertinoIcons.person_crop_circle,
    ),
  ];

  Widget _buildIosBottomTabBar() {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: RepaintBoundary(
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              padding: EdgeInsets.fromLTRB(
                  8, 6, 8, bottomInset > 0 ? bottomInset + 4 : 10),
              decoration: BoxDecoration(
                color: AppColors.tabBar,
                border: Border(
                  top: BorderSide(
                    color: AppColors.separator,
                    width: 0.7,
                  ),
                ),
              ),
              child: Row(
                children: List.generate(_navItems.length, (index) {
                  final item = _navItems[index];
                  final isSelected = _currentIndex == index;
                  final activeColor = AppColors.brandTint;

                  return Expanded(
                    child: TactileScale(
                      pressedScale: 0.92,
                      onTap: () {
                        if (_currentIndex != index) {
                          setState(() => _currentIndex = index);
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeOutCubic,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 4),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.infoBg
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                isSelected
                                    ? item.activeIcon
                                    : item.inactiveIcon,
                                size: 21,
                                color: isSelected
                                    ? activeColor
                                    : AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 10.5,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? activeColor
                                    : AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Figcraft State 01 — Loading Skeleton (GPU isolated 60fps shimmer)
  Widget _buildSkeletonLoading() {
    return Column(
      children: [
        const SchoolBrandHeader(),
        Expanded(
          child: SkeletonShimmer(
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      SkeletonBox(width: 46, height: 46, radius: 23),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SkeletonBox(width: 160, height: 16, radius: 8),
                            SizedBox(height: 6),
                            SkeletonBox(width: 110, height: 11, radius: 6),
                          ],
                        ),
                      ),
                      SkeletonBox(width: 38, height: 38, radius: 19),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: AppColors.cardDecoration(radius: 18),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            SkeletonBox(width: 120, height: 22, radius: 11),
                            SkeletonBox(width: 78, height: 16, radius: 6),
                          ],
                        ),
                        SizedBox(height: 12),
                        SkeletonBox(width: 140, height: 22, radius: 6),
                        SizedBox(height: 14),
                        SkeletonBox(
                            width: double.infinity, height: 170, radius: 14),
                        SizedBox(height: 14),
                        SkeletonBox(
                            width: double.infinity, height: 48, radius: 14),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: List.generate(
                      4,
                      (i) => Expanded(
                        child: Container(
                          margin: EdgeInsets.only(right: i < 3 ? 8 : 0),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: AppColors.cardDecoration(radius: 16),
                          child: const Column(
                            children: [
                              SkeletonBox(width: 40, height: 40, radius: 12),
                              SizedBox(height: 8),
                              SkeletonBox(width: 40, height: 10, radius: 5),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState() {
    return Column(
      children: [
        const SchoolBrandHeader(),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: AppColors.cardDecoration(radius: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IosIconSquircle(
                      icon: CupertinoIcons.wifi_exclamationmark,
                      color: AppColors.danger,
                      backgroundColor: AppColors.dangerBg,
                      size: 56,
                      iconSize: 28,
                      radius: 16,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Gagal Memuat Data',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textMain,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _errorMessage ?? 'Periksa koneksi internet Anda lalu coba lagi.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        height: 1.45,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    IosPrimaryButton(
                      label: 'Coba Lagi',
                      icon: CupertinoIcons.refresh,
                      height: 46,
                      onPressed: _loadInitialData,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
