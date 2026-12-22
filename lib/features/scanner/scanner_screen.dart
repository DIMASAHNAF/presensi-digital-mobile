import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import '../../core/services/device_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/models/session_model.dart';
import '../../core/services/api_service.dart';
import '../../core/services/telemetry_service.dart';
import '../../core/services/location_service.dart';
import '../../core/services/scan_queue_service.dart';
import '../../core/services/web_face_detector.dart';
import '../../core/widgets/ios_primitives.dart';
import 'package:image/image.dart' as img;

//  SCANNER SCREEN — face scan experience
//  • Natural 1x Wide Angle View (No awkward digital zoom)
//  • animated radial scan indicator
//  • animated face-alignment overlay
//  • Auto-Recognition & Tactile Shutter Trigger
//  • verification status modal
//  • animated face glyph and success checkmark

enum ScanState { ready, processing, success, failed }

enum LivenessState { waitingFace, faceAligned, actionSuccess }

/// Keterangan jam scan dari server, mis. "Pukul 07:12 WIB • Tepat Waktu".
/// Kosong bila server tidak mengirim jam (mis. sudah presensi sebelumnya).
String scanSuccessLabel(Map<String, dynamic>? data) {
  final jam = data?['waktu_scan']?.toString() ?? '';
  if (jam.isEmpty) return '';
  final late = (data?['late_minutes'] as num?)?.toInt() ?? 0;
  final hhmm = jam.length >= 5 ? jam.substring(0, 5) : jam;
  return 'Pukul $hhmm WIB • ${late > 0 ? 'Terlambat $late menit' : 'Tepat Waktu'}';
}

class ScannerScreen extends StatefulWidget {
  final GeofenceConfig geofenceConfig;
  final SessionDetail? sessionDetail;
  final NetworkConfig? networkConfig;
  final bool canScanMorning;

  const ScannerScreen({
    super.key,
    required this.geofenceConfig,
    this.sessionDetail,
    this.networkConfig,
    this.canScanMorning = false,
  });

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen>
    with TickerProviderStateMixin {
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  int _selectedCameraIdx = 0;
  bool _isCameraReady = false;
  String _cameraErrorDetail = '';

  ScanState _scanState = ScanState.ready;
  LivenessState _livenessState = LivenessState.waitingFace;
  double _actionProgress = 0.0; // 0.0 to 1.0

  String _livenessPrompt = 'Posisikan wajah di dalam lingkaran';
  String _scanErrorMessage = '';
  String _waktuScanSuccess = '';
  bool _scanQueuedOffline = false;
  bool _showShutterFlash = false;

  GeofenceResult? _geofenceResult;
  bool _isGpsValid = false;
  Timer? _gpsTimer;
  Timer? _policyTimer;
  Timer? _autoAlignmentTimer;
  late GeofenceConfig _geofenceConfig;
  NetworkConfig? _networkConfig;
  SessionDetail? _sessionDetail;
  bool _policyReady = false;
  bool _canScanMorning = false;
  bool _isPolicyPolling = false;

  // Animations
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  late AnimationController _scanBeamController;
  late Animation<double> _scanBeamAnimation;

  late AnimationController _hudMorphController;
  late Animation<double> _hudMorphAnimation;

  @override
  void initState() {
    super.initState();
    _geofenceConfig = widget.geofenceConfig;
    _networkConfig = widget.networkConfig;
    _sessionDetail = widget.sessionDetail;
    _canScanMorning = widget.canScanMorning;
    _policyReady = true;
    _initAnimations();
    _initGps();
    _initCamera();
    _pollAttendancePolicy();
    _policyTimer = Timer.periodic(
        const Duration(seconds: 5), (_) => _pollAttendancePolicy());
  }

  void _initAnimations() {
    // 1. Subtle breathing pulse for Face ID Ring
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.98, end: 1.02).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // 2. Holographic depth scanning beam traversing the face
    _scanBeamController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _scanBeamAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _scanBeamController, curve: Curves.easeInOut),
    );

    // 3. Apple Face ID HUD morph animation (Brackets snap & Checkmark pop)
    _hudMorphController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );

    _hudMorphAnimation = CurvedAnimation(
      parent: _hudMorphController,
      curve: Curves.elasticOut,
    );
  }

  Future<void> _initGps() async {
    if (!_geofenceConfig.active) {
      if (!mounted) return;
      setState(() {
        _isGpsValid = true;
      });
      return;
    }

    final result = await LocationService.verifyGeofence(
      _geofenceConfig,
      networkConfig: _networkConfig,
    );
    if (!mounted) return;
    setState(() {
      _geofenceResult = result;
      _isGpsValid = result.isInside && !result.isMocked;
      if (!_isGpsValid && result.errorMessage != null) {
        _livenessPrompt = result.errorMessage!;
      }
    });

    // Periodic GPS refresh every 10s
    _gpsTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
      if (!_geofenceConfig.active) return;
      final res = await LocationService.verifyGeofence(
        _geofenceConfig,
        networkConfig: _networkConfig,
      );
      if (mounted) {
        setState(() {
          _geofenceResult = res;
          _isGpsValid = res.isInside && !res.isMocked;
        });
      }
    });
  }

  Future<void> _pollAttendancePolicy() async {
    if (_isPolicyPolling) return;
    _isPolicyPolling = true;
    try {
      final response = await ApiService.getActiveSession();
      final poll = response.data;
      if (!mounted || !response.success || poll == null) return;
      final nextGeofence = poll.geofencing ?? _geofenceConfig;
      final geofenceChanged = nextGeofence.active != _geofenceConfig.active ||
          nextGeofence.mode != _geofenceConfig.mode ||
          nextGeofence.latitude != _geofenceConfig.latitude ||
          nextGeofence.longitude != _geofenceConfig.longitude ||
          nextGeofence.radiusMeters != _geofenceConfig.radiusMeters;
      setState(() {
        _geofenceConfig = nextGeofence;
        _networkConfig = poll.network ?? _networkConfig;
        _sessionDetail = poll.sesi;
        _canScanMorning = canScanMorningAttendance(
          hasSesi: poll.hasSesi,
          sudahHadir: poll.sudahHadir,
          sessionType: poll.sesi?.tipe,
        );
        _policyReady = true;
      });
      if (geofenceChanged || _geofenceResult == null) {
        final result = await LocationService.verifyGeofence(
          _geofenceConfig,
          networkConfig: _networkConfig,
        );
        if (mounted) {
          setState(() {
            _geofenceResult = result;
            _isGpsValid = !_geofenceConfig.active ||
                (result.isInside && !result.isMocked);
          });
        }
      }
    } catch (_) {
      // Rust API tetap memvalidasi kebijakan saat polling gagal.
    } finally {
      _isPolicyPolling = false;
    }
  }

  bool _scanPolicyAllowed() {
    if (!_policyReady) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Memeriksa kebijakan presensi. Coba lagi sebentar.'),
      ));
      return false;
    }
    if (scanPolicyBlocks(_canScanMorning, _networkConfig)) {
      final networkBlocked = _networkConfig?.blocksScan == true;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(networkBlocked
            ? 'Presensi ditolak: hubungkan perangkat ke jaringan Wi-Fi resmi SMKN 1 Beringin.'
            : 'Sesi presensi pagi tidak aktif atau presensi hari ini sudah tercatat.'),
      ));
      return false;
    }
    return true;
  }

  Future<void> _initCamera() async {
    try {
      if (!kIsWeb) {
        try {
          final status = await Permission.camera.request();
          if (status.isPermanentlyDenied) {
            if (mounted) {
              setState(() {
                _scanState = ScanState.failed;
                _scanErrorMessage =
                    'Izin kamera diblokir permanen. Buka Pengaturan Aplikasi dan aktifkan izin Kamera.';
              });
            }
            return;
          }
          if (status.isDenied) {
            if (mounted) {
              setState(() {
                _scanState = ScanState.failed;
                _scanErrorMessage =
                    'Izin kamera diperlukan untuk memindai wajah presensi.';
              });
            }
            return;
          }
        } catch (_) {}
      }

      _cameras = await availableCameras();
      if (_cameras == null || _cameras!.isEmpty) {
        setState(() {
          _scanState = ScanState.failed;
          _scanErrorMessage = 'Kamera tidak ditemukan di perangkat ini.';
        });
        return;
      }

      // Default to front-facing camera for Apple Face ID
      int frontIdx = _cameras!.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
      );
      _selectedCameraIdx = frontIdx != -1 ? frontIdx : 0;

      await _setupCameraController(_cameras![_selectedCameraIdx]);
    } catch (e) {
      if (mounted) {
        setState(() {
          _scanState = ScanState.failed;
          _scanErrorMessage = 'Gagal mengakses izin kamera perangkat.';
        });
      }
    }
  }

  Future<void> _setupCameraController(CameraDescription camera) async {
    // Buang controller lama dulu agar stream kamera tidak tertinggal
    // (web: stream hidup -> NotReadableError saat init ulang).
    await _disposeCamera();

    // Web kadang melaporkan kamera "sibuk" sesaat; coba beberapa kali.
    const int maxAttempts = 4;
    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      // Use ResolutionPreset.high (1280x720 / 16:9) to eliminate unnatural 4:3 zoom cropping
      final isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
      final controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup:
            isIos ? ImageFormatGroup.bgra8888 : ImageFormatGroup.jpeg,
      );

      _cameraController = controller;

      try {
        await controller.initialize();
        // Reset zoom level to minimum 1.0x wide-angle
        try {
          final minZoom = await controller.getMinZoomLevel();
          await controller.setZoomLevel(minZoom);
        } catch (_) {
          // Zoom API not supported on all web platforms
        }

        if (!mounted) return;
        setState(() {
          _isCameraReady = true;
          _armScanner();
        });
        return;
      } catch (e) {
        _cameraErrorDetail = e.toString();
        TelemetryService.report('camera', e);
        try {
          await controller.dispose();
        } catch (_) {}
        _cameraController = null;
        if (attempt < maxAttempts) {
          await Future.delayed(Duration(milliseconds: 350 * attempt));
        }
      }
    }

    if (mounted) {
      setState(() {
        _scanState = ScanState.failed;
        _scanErrorMessage =
            'Gagal menginisialisasi kamera: $_cameraErrorDetail';
      });
    }
  }

  Future<void> _disposeCamera() async {
    final controller = _cameraController;
    _cameraController = null;
    if (controller != null) {
      try {
        await controller.dispose();
      } catch (_) {}
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras == null || _cameras!.length < 2) return;
    HapticFeedback.lightImpact();
    _autoAlignmentTimer?.cancel();
    setState(() => _isCameraReady = false);

    _selectedCameraIdx = (_selectedCameraIdx + 1) % _cameras!.length;
    await _setupCameraController(_cameras![_selectedCameraIdx]);
  }

  void _armScanner() {
    _autoAlignmentTimer?.cancel();
    _scanState = ScanState.ready;
    _livenessState = LivenessState.waitingFace;
    _actionProgress = 0.0;
    _livenessPrompt = 'Posisikan wajah di dalam lingkaran';
    _hudMorphController.reset();
  }

  /// Apple Face ID Biometric Trigger on Shutter Tap
  void _onShutterPressed() {
    if (_scanState != ScanState.ready ||
        !_isCameraReady ||
        _cameraController == null) {
      return;
    }

    if (!_scanPolicyAllowed()) return;

    // Geofence enforcement if enabled by admin
    if (_geofenceConfig.active && !_isGpsValid) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _geofenceResult?.errorMessage ??
                'Presensi ditolak: Anda berada di luar radius resmi sekolah.',
          ),
          backgroundColor: const Color(0xFFFF3B30),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    _autoAlignmentTimer?.cancel();
    HapticFeedback.selectionClick();
    setState(() {
      _livenessState = LivenessState.faceAligned;
      _livenessPrompt = 'Menyiapkan pemindaian wajah...';
      _actionProgress = 0.15;
    });

    // Face ID radial tick sweep: 10 steps x 35ms = 350ms
    const int steps = 10;
    int currentStep = 0;
    _autoAlignmentTimer =
        Timer.periodic(const Duration(milliseconds: 35), (timer) {
      if (!mounted || _scanState != ScanState.ready) {
        timer.cancel();
        return;
      }

      currentStep++;
      final progress = (0.15 + (currentStep / steps) * 0.85).clamp(0.0, 1.0);
      setState(() {
        _actionProgress = progress;
      });

      if (currentStep % 3 == 0) {
        HapticFeedback.lightImpact();
      }

      if (currentStep >= steps) {
        timer.cancel();
        _captureAndSubmit();
      }
    });
  }

  Future<void> _captureAndSubmit() async {
    if (_scanState == ScanState.processing ||
        !_isCameraReady ||
        _cameraController == null) {
      return;
    }

    await _pollAttendancePolicy();
    if (!mounted) return;
    if (!_scanPolicyAllowed()) {
      setState(() => _scanState = ScanState.ready);
      return;
    }
    if (_geofenceConfig.active) {
      final fresh = await LocationService.verifyGeofence(
        _geofenceConfig,
        networkConfig: _networkConfig,
      );
      if (!mounted) return;
      setState(() {
        _geofenceResult = fresh;
        _isGpsValid = fresh.isInside && !fresh.isMocked;
      });
      if (!_isGpsValid || (fresh.position == null && !fresh.verifiedByWifi)) {
        setState(() => _scanState = ScanState.ready);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(fresh.errorMessage ??
              'Presensi ditolak: lokasi GPS belum valid.'),
          backgroundColor: const Color(0xFFFF3B30),
          behavior: SnackBarBehavior.floating,
        ));
        return;
      }
    }

    // Geofence enforcement if enabled by admin
    if (_geofenceConfig.active && !_isGpsValid) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _geofenceResult?.errorMessage ??
                'Presensi ditolak: Anda berada di luar radius resmi sekolah.',
          ),
          backgroundColor: const Color(0xFFFF3B30),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Trigger shutter flash and haptics before server verification.
    HapticFeedback.mediumImpact();
    setState(() {
      _livenessPrompt = 'Menyiapkan foto untuk verifikasi server...';
      _showShutterFlash = true;
      _livenessState = LivenessState.actionSuccess;
      _actionProgress = 1.0;
    });

    await Future.delayed(const Duration(milliseconds: 140));
    if (mounted) {
      setState(() => _showShutterFlash = false);
    }

    setState(() {
      _scanState = ScanState.processing;
    });

    try {
      // 1. Capture picture from camera preview
      final xFile = await _cameraController!.takePicture();
      final bytes = await xFile.readAsBytes();
      String base64Image = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      if (kIsWeb) {
        final bool isBackCamera =
            (_cameraController?.description.lensDirection ??
                ((_cameras != null &&
                        _cameras!.isNotEmpty &&
                        _selectedCameraIdx >= 0 &&
                        _selectedCameraIdx < _cameras!.length)
                    ? _cameras![_selectedCameraIdx].lensDirection
                    : CameraLensDirection.front)) ==
            CameraLensDirection.back;
        if (!isBackCamera) {
          base64Image = await WebFaceDetector.compressImage(
            base64Image,
            maxDim: 960,
            quality: 0.86,
            flipHorizontal: true,
          );
        }
      }

      // 2. Read GPS coordinates (support verified school WiFi fallback when indoor GPS is null)
      Position? pos;
      final bool wifiFallback = _geofenceResult?.verifiedByWifi == true;
      if (_geofenceConfig.active && !wifiFallback) {
        pos = _geofenceResult?.position ??
            await LocationService.getCurrentPosition();
      }
      final double? lat = pos?.latitude ?? (wifiFallback ? null : _geofenceConfig.latitude);
      final double? lng = pos?.longitude ?? (wifiFallback ? null : _geofenceConfig.longitude);
      final double? accuracy = pos?.accuracy ?? (wifiFallback ? null : 10.0);
      final isMocked = (pos?.isMocked ?? false) ||
          await LocationService.isMockLocationNative();
      final gpsTimestampMs = pos?.timestamp.millisecondsSinceEpoch;

      // 3. Submit payload to Rust microservice API
      final deviceId = await DeviceService.getDeviceId();
      final res = await ApiService.submitFaceScan(
        imageBase64: base64Image,
        latitude: lat,
        longitude: lng,
        accuracy: accuracy,
        isMocked: isMocked,
        gpsTimestampMs: gpsTimestampMs,
        sesiId: _sessionDetail?.id,
        deviceId: deviceId,
      );

      if (!mounted) return;

      if (res.success) {
        // Double Apple Haptic Tick
        HapticFeedback.heavyImpact();
        Future.delayed(const Duration(milliseconds: 120), () {
          HapticFeedback.mediumImpact();
        });

        _hudMorphController.forward();
        setState(() {
          _scanState = ScanState.success;
          _waktuScanSuccess = scanSuccessLabel(res.data);
        });

        // Automatically pop back to dashboard after 1.8 seconds
        Future.delayed(const Duration(milliseconds: 1800), () {
          if (mounted) {
            Navigator.of(context).pop(true);
          }
        });
      } else if (res.offline && ScanQueueService.supportsOfflineQueue) {
        // B7. Tanpa koneksi: simpan lokal, kirim otomatis saat online kembali.
        var queuedImage = base64Image;
        try {
          final rawBytes = base64Decode(base64Image.split(',').last);
          final decoded = img.decodeImage(rawBytes);
          if (decoded != null) {
            final resized = img.copyResize(decoded, width: 720);
            queuedImage = 'data:image/jpeg;base64,'
                '${base64Encode(img.encodeJpg(resized, quality: 60))}';
          }
        } catch (_) {}

        await ScanQueueService.enqueue(
          imageBase64: queuedImage,
          latitude: lat,
          longitude: lng,
          accuracy: accuracy,
          isMocked: isMocked,
          gpsTimestampMs: gpsTimestampMs,
          sesiId: _sessionDetail?.id,
          deviceId: deviceId,
        );

        if (!mounted) return;
        HapticFeedback.mediumImpact();
        setState(() {
          _scanState = ScanState.success;
          _scanQueuedOffline = true;
        });
        Future.delayed(const Duration(milliseconds: 4000), () {
          if (mounted) {
            Navigator.of(context).pop(true);
          }
        });
      } else {
        HapticFeedback.heavyImpact();
        setState(() {
          _scanState = ScanState.failed;
          _scanErrorMessage = res.message;
        });
      }
    } catch (e, stack) {
      debugPrint('Error during capture/biometric submit: $e\n$stack');
      HapticFeedback.heavyImpact();
      if (mounted) {
        setState(() {
          _scanState = ScanState.failed;
          _scanErrorMessage =
              'Gagal memproses gambar: ${e.toString().split('\n').first}';
        });
      }
    }
  }

  void _retryScan() {
    HapticFeedback.lightImpact();
    setState(() {
      _armScanner();
    });
  }

  @override
  void dispose() {
    _autoAlignmentTimer?.cancel();
    _policyTimer?.cancel();
    _gpsTimer?.cancel();
    _pulseController.dispose();
    _scanBeamController.dispose();
    _hudMorphController.dispose();
    _disposeCamera();
    super.dispose();
  }

  //  UI WIDGET TREE

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // Pure Apple OLED Black
      body: LayoutBuilder(
        builder: (context, constraints) {
          // Dynamic responsive diameter for Apple Face ID circle portal
          final circleDiameter =
              (constraints.maxWidth * 0.70).clamp(240.0, 290.0);

          return Stack(
            fit: StackFit.expand,
            children: [
              //  1. Top Navigation Bar & Apple iOS Header
              SafeArea(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: Column(
                    children: [
                      // iOS Navigation Bar
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Glass Back / Close Button
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              Navigator.of(context).pop();
                            },
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color:
                                    const Color(0xFF1C1C1E).withOpacity(0.85),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.18),
                                ),
                              ),
                              child: const Icon(
                                CupertinoIcons.xmark,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),

                          // Live WIB Clock + GPS Status Pill (Figcraft 08)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: !_geofenceConfig.active
                                  ? const Color(0xFF15803D).withOpacity(0.28)
                                  : (_isGpsValid
                                      ? const Color(0xFF15803D)
                                          .withOpacity(0.28)
                                      : const Color(0xFFB91C1C)
                                          .withOpacity(0.28)),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: !_geofenceConfig.active
                                    ? const Color(0xFF4ADE80).withOpacity(0.45)
                                    : (_isGpsValid
                                        ? const Color(0xFF4ADE80)
                                            .withOpacity(0.45)
                                        : const Color(0xFFF87171)
                                            .withOpacity(0.45)),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: !_geofenceConfig.active
                                        ? const Color(0xFF4ADE80)
                                        : (_isGpsValid
                                            ? const Color(0xFF4ADE80)
                                            : const Color(0xFFF87171)),
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  !_geofenceConfig.active
                                      ? 'Lokasi Bebas'
                                      : (_isGpsValid
                                          ? 'Lokasi Valid'
                                          : 'Di Luar Area'),
                                  style: GoogleFonts.inter(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Flip Camera Button
                          GestureDetector(
                            onTap: _switchCamera,
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color:
                                    const Color(0xFF1C1C1E).withOpacity(0.85),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.18),
                                ),
                              ),
                              child: const Icon(
                                CupertinoIcons.camera_rotate_fill,
                                color: Colors.white,
                                size: 19,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Scanner header title & live WIB clock
                      Text(
                        'Presensi Wajah',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${DateFormat('HH:mm').format(DateTime.now().toUtc().add(const Duration(hours: 7)))} WIB • Posisikan wajah di dalam lingkaran',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withOpacity(0.72),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              //  2. Center Biometric Portal (GPU-isolated 60fps RepaintBoundary)
              Positioned(
                top: 145,
                left: 0,
                right: 0,
                bottom: 245,
                child: Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // A. 60 Radial Sensory Rays (RepaintBoundary isolated)
                      RepaintBoundary(
                        child: AnimatedBuilder(
                          animation: Listenable.merge(
                              [_pulseAnimation, _scanBeamAnimation]),
                          builder: (context, _) {
                            return CustomPaint(
                              size: Size(
                                circleDiameter + 56,
                                circleDiameter + 56,
                              ),
                              painter: _AppleFaceIdRadialTickPainter(
                                progress: _actionProgress,
                                livenessState: _livenessState,
                                pulseScale: _pulseAnimation.value,
                              ),
                            );
                          },
                        ),
                      ),

                      // B. Circular Camera Window (Natural 1x Wide Angle)
                      Container(
                        width: circleDiameter,
                        height: circleDiameter,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: _livenessState == LivenessState.faceAligned
                                  ? const Color(0xFF4ADE80).withOpacity(0.32)
                                  : Colors.black.withOpacity(0.60),
                              blurRadius: 24,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              _buildCameraViewport(),
                              RepaintBoundary(
                                child: AnimatedBuilder(
                                  animation: _scanBeamAnimation,
                                  builder: (context, _) {
                                    return CustomPaint(
                                      painter: _BiometricMeshPainter(
                                        beamProgress: _scanBeamAnimation.value,
                                        progress: _actionProgress,
                                        isAligned: _livenessState ==
                                            LivenessState.faceAligned,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // C. Fine Inner Glass Ring
                      IgnorePointer(
                        child: Container(
                          width: circleDiameter,
                          height: circleDiameter,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _livenessState == LivenessState.faceAligned
                                  ? const Color(0xFF4ADE80).withOpacity(0.75)
                                  : Colors.white.withOpacity(0.30),
                              width: 2.0,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              //  3. Figcraft 08 Bottom Verification Sheet + Confirm Trigger
              if (_scanState == ScanState.ready)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Live Status Capsule (when scanning sweep active)
                        if (_livenessState == LivenessState.faceAligned) ...[
                          _buildAppleStatusCapsule(),
                          const SizedBox(height: 12),
                        ],

                        // Figcraft 08 Sleek Dark Glass Verification Sheet
                        Container(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1C1C1E).withOpacity(0.94),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.12),
                              width: 0.9,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Center(
                                child: Container(
                                  width: 36,
                                  height: 4,
                                  margin: const EdgeInsets.only(bottom: 12),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.22),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                              // 2-Row Verification Checklist (Figcraft 08)
                              Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2C2C2E),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.08),
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    _buildVerifyCheckRow(
                                      icon: CupertinoIcons.viewfinder,
                                      label: _isCameraReady
                                          ? 'Kamera biometrik aktif'
                                          : 'Menyiapkan kamera...',
                                      badgeText:
                                          _isCameraReady ? 'Siap' : 'Memuat',
                                      ok: _isCameraReady,
                                    ),
                                    Divider(
                                      height: 1,
                                      indent: 42,
                                      color: Colors.white.withOpacity(0.08),
                                    ),
                                    _buildVerifyCheckRow(
                                      icon: CupertinoIcons.location_solid,
                                      label: !_geofenceConfig.active
                                          ? 'Area bebas (kebijakan admin)'
                                          : (_geofenceResult?.verifiedByWifi ==
                                                  true
                                              ? 'WiFi resmi sekolah'
                                              : (_geofenceResult != null
                                                  ? 'Area sekolah (${_geofenceResult!.distanceMeters.toStringAsFixed(0)} m)'
                                                  : 'Mengunci lokasi kampus...')),
                                      badgeText: !_geofenceConfig.active ||
                                              _isGpsValid
                                          ? 'Lokasi valid'
                                          : 'Di luar area',
                                      ok: !_geofenceConfig.active || _isGpsValid,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              IosPrimaryButton(
                                label: 'Konfirmasi Presensi',
                                icon: CupertinoIcons.camera_viewfinder,
                                backgroundColor:
                                    _livenessState == LivenessState.faceAligned
                                        ? const Color(0xFF15803D)
                                        : const Color(0xFF0066EE),
                                height: 50,
                                onPressed: _onShutterPressed,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              //  4. Shutter Flash Effect (140ms pure white flash)
              if (_showShutterFlash)
                Container(
                  color: Colors.white,
                ),

              //  5. Verification sheet modal overlays
              if (_scanState == ScanState.processing)
                _buildAppleFaceIdModal(
                  title: 'Memverifikasi Wajah',
                  subtitle: 'Memverifikasi foto kehadiran dengan server...',
                  isProcessing: true,
                ),

              if (_scanState == ScanState.success)
                _buildAppleFaceIdModal(
                  title: _scanQueuedOffline
                      ? 'Belum Terkirim'
                      : 'Presensi Berhasil',
                  subtitle: _scanQueuedOffline
                      ? 'Dikirim otomatis bila internet kembali dalam 5 menit. Lewat dari itu, scan ulang.'
                      : (_waktuScanSuccess.isNotEmpty
                          ? _waktuScanSuccess
                          : 'Kehadiran telah tercatat di sistem'),
                  isSuccess: true,
                ),

              if (_scanState == ScanState.failed) _buildAppleFailedModal(),
            ],
          );
        },
      ),
    );
  }

  //  FIGCRAFT 08 VERIFICATION CHECK ROW

  Widget _buildVerifyCheckRow({
    required IconData icon,
    required String label,
    required String badgeText,
    required bool ok,
  }) {
    final badgeColor = ok ? const Color(0xFF4ADE80) : const Color(0xFFF87171);
    final badgeBg = ok ? const Color(0xFF0D2E16) : const Color(0xFF331214);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 17, color: Colors.white.withOpacity(0.85)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  ok
                      ? CupertinoIcons.checkmark_alt
                      : CupertinoIcons.exclamationmark,
                  size: 11,
                  color: badgeColor,
                ),
                const SizedBox(width: 4),
                Text(
                  badgeText,
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: badgeColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  //  CAMERA VIEWPORT (Natural Wide Angle, 1:1 Aspect Fit)

  Widget _buildCameraViewport() {
    if (!_isCameraReady || _cameraController == null) {
      return Container(
        color: const Color(0xFF1C1C1E),
        child: const Center(
          child: CircularProgressIndicator(
            color: Color(0xFF007AFF),
            strokeWidth: 2.5,
          ),
        ),
      );
    }

    // Inside a 1:1 square/circle, FittedBox(fit: BoxFit.cover) preserves
    // the full horizontal sensor width (1x wide angle), resolving zoom crop!
    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: _cameraController!.value.previewSize?.height ?? 720,
        height: _cameraController!.value.previewSize?.width ?? 1280,
        child: _cameraController!.buildPreview(),
      ),
    );
  }

  //  DYNAMIC APPLE STATUS CAPSULE

  Widget _buildAppleStatusCapsule() {
    final percent = (_actionProgress * 100).toInt();
    final isAligned = _livenessState == LivenessState.faceAligned;
    final isComplete = percent >= 95;

    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF1C1C1E).withOpacity(0.92),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: isComplete
                  ? const Color(0xFF30D158).withOpacity(0.70)
                  : isAligned
                      ? const Color(0xFF007AFF).withOpacity(0.60)
                      : Colors.white.withOpacity(0.18),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.40),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Dynamic Glowing Dot
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isComplete
                      ? const Color(0xFF30D158)
                      : isAligned
                          ? const Color(0xFF007AFF)
                          : const Color(0xFFFFCC00),
                  boxShadow: [
                    BoxShadow(
                      color: (isComplete
                              ? const Color(0xFF30D158)
                              : isAligned
                                  ? const Color(0xFF007AFF)
                                  : const Color(0xFFFFCC00))
                          .withOpacity(0.70),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),

              // Prompt text
              Text(
                _livenessPrompt,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: 0.1,
                ),
              ),

              if (isAligned) ...[
                const SizedBox(width: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: isComplete
                        ? const Color(0xFF34C759).withOpacity(0.25)
                        : const Color(0xFF007AFF).withOpacity(0.25),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$percent%',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: isComplete
                          ? const Color(0xFF30D158)
                          : const Color(0xFF007AFF),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  //  FACE ID HUD MODAL

  Widget _buildAppleFaceIdModal({
    required String title,
    required String subtitle,
    bool isProcessing = false,
    bool isSuccess = false,
  }) {
    return Container(
      color: Colors.black.withOpacity(0.75),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Center(
          child: ScaleTransition(
            scale: isSuccess
                ? _hudMorphAnimation
                : const AlwaysStoppedAnimation(1.0),
            child: Container(
              width: 270,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
              decoration: BoxDecoration(
                color: const Color(0xFF1C1C1E).withOpacity(0.94),
                borderRadius: BorderRadius.circular(34),
                border: Border.all(
                  color: isSuccess
                      ? const Color(0xFF30D158).withOpacity(0.50)
                      : Colors.white.withOpacity(0.18),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: (isSuccess
                            ? const Color(0xFF34C759)
                            : const Color(0xFF007AFF))
                        .withOpacity(0.35),
                    blurRadius: 36,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Vector Biometric Glyph (RepaintBoundary 60fps isolated)
                  RepaintBoundary(
                    child: SizedBox(
                      width: 76,
                      height: 76,
                      child: AnimatedBuilder(
                        animation: _scanBeamAnimation,
                        builder: (context, _) {
                          return CustomPaint(
                            painter: _AppleFaceIdGlyphPainter(
                              isProcessing: isProcessing,
                              isSuccess: isSuccess,
                              beamProgress: _scanBeamAnimation.value,
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Title
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.3,
                    ),
                  ),

                  const SizedBox(height: 6),

                  // Subtitle
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: isSuccess
                          ? const Color(0xFFCDEFD8)
                          : const Color(0xFFAEAEB2),
                    ),
                  ),

                  if (isProcessing) ...[
                    const SizedBox(height: 18),
                    const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(Color(0xFF007AFF)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAppleFailedModal() {
    final msgLower = _scanErrorMessage.toLowerCase();
    final isDark =
        msgLower.contains('gelap') || msgLower.contains('pencahayaan');
    final isOverexposed =
        msgLower.contains('terang') || msgLower.contains('silau');
    final isPartial = msgLower.contains('utuh') ||
        msgLower.contains('terpotong') ||
        msgLower.contains('masker') ||
        msgLower.contains('mulut') ||
        msgLower.contains('dagu') ||
        msgLower.contains('dahi');
    final isNoFace = msgLower.contains('tidak ada wajah') ||
        msgLower.contains('tidak terdeteksi');
    final isPermError = msgLower.contains('izin') ||
        msgLower.contains('permission') ||
        msgLower.contains('diblokir');

    String modalTitle = 'Wajah Tidak Cocok';
    IconData modalIcon = Icons.close_rounded;
    Color modalAccent = const Color(0xFFFF6961);
    Color modalBgGlow = const Color(0xFFFF3B30);

    if (isPermError) {
      modalTitle = 'Izin Kamera Diperlukan';
      modalIcon = Icons.videocam_off_rounded;
      modalAccent = const Color(0xFFFFCC00);
      modalBgGlow = const Color(0xFFFF9500);
    } else if (isDark) {
      modalTitle = 'Pencahayaan Kurang';
      modalIcon = Icons.nightlight_round;
      modalAccent = const Color(0xFFFFCC00);
      modalBgGlow = const Color(0xFFFF9500);
    } else if (isOverexposed) {
      modalTitle = 'Pencahayaan Terlalu Silau';
      modalIcon = Icons.wb_sunny_rounded;
      modalAccent = const Color(0xFFFFCC00);
      modalBgGlow = const Color(0xFFFF9500);
    } else if (isPartial) {
      modalTitle = 'Wajah Tidak Utuh';
      modalIcon = Icons.face_retouching_off_rounded;
      modalAccent = const Color(0xFFFF9500);
      modalBgGlow = const Color(0xFFFF9500);
    } else if (isNoFace) {
      modalTitle = 'Wajah Tidak Terdeteksi';
      modalIcon = Icons.person_search_rounded;
      modalAccent = const Color(0xFFFF6961);
      modalBgGlow = const Color(0xFFFF3B30);
    }

    return Container(
      color: Colors.black.withOpacity(0.80),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Center(
          child: Container(
            width: 290,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
            decoration: BoxDecoration(
              color: const Color(0xFF1C1C1E).withOpacity(0.95),
              borderRadius: BorderRadius.circular(34),
              border: Border.all(
                color: modalAccent.withOpacity(0.40),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: modalBgGlow.withOpacity(0.30),
                  blurRadius: 36,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: modalAccent.withOpacity(0.18),
                    border: Border.all(
                      color: modalAccent,
                      width: 2.2,
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      modalIcon,
                      color: modalAccent,
                      size: 34,
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                Text(
                  modalTitle,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  _scanErrorMessage.isNotEmpty
                      ? _scanErrorMessage
                      : 'Wajah tidak cocok dengan profil biometrik Anda. Pastikan pencahayaan cukup dan wajah terlihat jelas.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    height: 1.4,
                    color: const Color(0xFFFFEBEB),
                  ),
                ),

                const SizedBox(height: 22),

                // Apple Capsule Button(s)
                if (isPermError && !kIsWeb) ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => openAppSettings(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF007AFF),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        'Buka Pengaturan',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _retryScan,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'Coba Lagi',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

//  APPLE FACE ID 3D RADIAL TICK DIAL PAINTER (60 SENSORY RAYS)

class _AppleFaceIdRadialTickPainter extends CustomPainter {
  final double progress; // 0.0 to 1.0
  final LivenessState livenessState;
  final double pulseScale;

  _AppleFaceIdRadialTickPainter({
    required this.progress,
    required this.livenessState,
    required this.pulseScale,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final radius = (size.width - 50) / 2 * pulseScale;

    const int totalTicks = 60;
    final int activeTicks = (progress * totalTicks).round();

    final inactivePaint = Paint()
      ..color = Colors.white.withOpacity(0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    final activePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;

    const double tickLen = 13.0;
    const double startAngle = -math.pi / 2; // Top 12 o'clock

    for (int i = 0; i < totalTicks; i++) {
      final angle = startAngle + (i * (2 * math.pi / totalTicks));
      final cosA = math.cos(angle);
      final sinA = math.sin(angle);

      final p1 = Offset(cx + (radius * cosA), cy + (radius * sinA));
      final p2 = Offset(
        cx + ((radius + tickLen) * cosA),
        cy + ((radius + tickLen) * sinA),
      );

      if (i < activeTicks) {
        // Gradient from Apple Blue to Apple Emerald
        final t = i / totalTicks;
        final tickColor = Color.lerp(
          const Color(0xFF007AFF),
          const Color(0xFF30D158),
          t,
        )!;

        activePaint.color = tickColor;
        canvas.drawLine(p1, p2, activePaint);

        // Bright spark on leading active tick
        if (i == activeTicks - 1) {
          final glowPaint = Paint()
            ..color = const Color(0xFF30D158).withOpacity(0.80)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
          canvas.drawCircle(p2, 4.0, glowPaint);
        }
      } else {
        canvas.drawLine(p1, p2, inactivePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AppleFaceIdRadialTickPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.livenessState != livenessState ||
        oldDelegate.pulseScale != pulseScale;
  }
}

//  TRUEDEPTH HOLOGRAPHIC BIOMETRIC DEPTH MESH PAINTER

class _BiometricMeshPainter extends CustomPainter {
  final double beamProgress; // 0.0 to 1.0 (moving up/down)
  final double progress;
  final bool isAligned;

  _BiometricMeshPainter({
    required this.beamProgress,
    required this.progress,
    required this.isAligned,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Subtle Holographic Laser Scanning Beam
    final beamY = h * (0.15 + (beamProgress * 0.70));
    final beamRect = Rect.fromLTWH(w * 0.10, beamY - 1.5, w * 0.80, 3.0);

    final beamPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          isAligned
              ? const Color(0xFF30D158).withOpacity(0.70)
              : const Color(0xFF5AC8FA).withOpacity(0.55),
          Colors.transparent,
        ],
      ).createShader(beamRect)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);

    canvas.drawRRect(
      RRect.fromRectAndRadius(beamRect, const Radius.circular(2)),
      beamPaint,
    );

    // 2. Subtle TrueDepth Facial Landmark Feature Points
    if (isAligned) {
      final pointColor = const Color(0xFF30D158).withOpacity(0.65);
      final dotPaint = Paint()..color = pointColor;

      // Symmetric facial feature points (forehead, eyes, nose, cheeks, mouth, chin)
      final points = [
        Offset(w * 0.50, h * 0.28), // Forehead center
        Offset(w * 0.36, h * 0.40), // Left Eye
        Offset(w * 0.64, h * 0.40), // Right Eye
        Offset(w * 0.50, h * 0.52), // Nose Tip
        Offset(w * 0.30, h * 0.58), // Left Cheek
        Offset(w * 0.70, h * 0.58), // Right Cheek
        Offset(w * 0.42, h * 0.68), // Left Mouth Corner
        Offset(w * 0.58, h * 0.68), // Right Mouth Corner
        Offset(w * 0.50, h * 0.78), // Chin
      ];

      for (final p in points) {
        canvas.drawCircle(p, 2.2, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BiometricMeshPainter oldDelegate) {
    return oldDelegate.beamProgress != beamProgress ||
        oldDelegate.progress != progress ||
        oldDelegate.isAligned != isAligned;
  }
}

//  OFFICIAL APPLE FACE ID VECTOR GLYPH PAINTER

class _AppleFaceIdGlyphPainter extends CustomPainter {
  final bool isProcessing;
  final bool isSuccess;
  final double beamProgress;

  _AppleFaceIdGlyphPainter({
    required this.isProcessing,
    required this.isSuccess,
    required this.beamProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bracketColor = isSuccess ? const Color(0xFF30D158) : Colors.white;
    final bracketPaint = Paint()
      ..color = bracketColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6
      ..strokeCap = StrokeCap.round;

    const double cornerLen = 16.0;
    const double radius = 8.0;

    //  1. Apple Face ID 4 Corner Brackets
    // Top-Left
    final tlPath = Path()
      ..moveTo(0, cornerLen)
      ..lineTo(0, radius)
      ..arcToPoint(const Offset(radius, 0),
          radius: const Radius.circular(radius))
      ..lineTo(cornerLen, 0);
    canvas.drawPath(tlPath, bracketPaint);

    // Top-Right
    final trPath = Path()
      ..moveTo(w - cornerLen, 0)
      ..lineTo(w - radius, 0)
      ..arcToPoint(Offset(w, radius), radius: const Radius.circular(radius))
      ..lineTo(w, cornerLen);
    canvas.drawPath(trPath, bracketPaint);

    // Bottom-Left
    final blPath = Path()
      ..moveTo(0, h - cornerLen)
      ..lineTo(0, h - radius)
      ..arcToPoint(Offset(radius, h), radius: const Radius.circular(radius))
      ..lineTo(cornerLen, h);
    canvas.drawPath(blPath, bracketPaint);

    // Bottom-Right
    final brPath = Path()
      ..moveTo(w - cornerLen, h)
      ..lineTo(w - radius, h)
      ..arcToPoint(Offset(w, h - radius), radius: const Radius.circular(radius))
      ..lineTo(w, h - cornerLen);
    canvas.drawPath(brPath, bracketPaint);

    //  2. Interior: Face Glyph OR Apple Checkmark
    if (isSuccess) {
      // Bold Apple Emerald Checkmark
      final checkPaint = Paint()
        ..color = const Color(0xFF30D158)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final checkPath = Path()
        ..moveTo(w * 0.28, h * 0.52)
        ..lineTo(w * 0.44, h * 0.68)
        ..lineTo(w * 0.74, h * 0.34);

      canvas.drawPath(checkPath, checkPaint);
    } else {
      // Face Features (Eyes, Nose, Smile)
      final featurePaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round;

      // Left Eye
      canvas.drawLine(
        Offset(w * 0.34, h * 0.35),
        Offset(w * 0.34, h * 0.46),
        featurePaint,
      );

      // Right Eye
      canvas.drawLine(
        Offset(w * 0.66, h * 0.35),
        Offset(w * 0.66, h * 0.46),
        featurePaint,
      );

      // Nose ('L' curve)
      final nosePath = Path()
        ..moveTo(w * 0.50, h * 0.36)
        ..lineTo(w * 0.50, h * 0.53)
        ..lineTo(w * 0.56, h * 0.53);
      canvas.drawPath(nosePath, featurePaint);

      // Smile Arc
      final smileRect = Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.62),
        width: w * 0.38,
        height: h * 0.22,
      );
      canvas.drawArc(smileRect, 0.2, math.pi - 0.4, false, featurePaint);

      // Scanning Beam
      if (isProcessing) {
        final beamY = h * (0.20 + (beamProgress * 0.60));
        final beamPaint = Paint()
          ..shader = LinearGradient(
            colors: [
              Colors.transparent,
              const Color(0xFF007AFF).withOpacity(0.80),
              Colors.transparent,
            ],
          ).createShader(Rect.fromLTWH(0, beamY - 1, w, 2));

        canvas.drawLine(
          Offset(w * 0.15, beamY),
          Offset(w * 0.85, beamY),
          beamPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AppleFaceIdGlyphPainter oldDelegate) {
    return oldDelegate.isProcessing != isProcessing ||
        oldDelegate.isSuccess != isSuccess ||
        oldDelegate.beamProgress != beamProgress;
  }
}
