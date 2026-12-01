import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:presensi_smkn1_beringin/core/constants/app_version.dart';
import 'package:presensi_smkn1_beringin/core/models/dashboard_full_model.dart';
import 'package:presensi_smkn1_beringin/core/models/session_model.dart';
import 'package:presensi_smkn1_beringin/core/models/user_model.dart';
import 'package:presensi_smkn1_beringin/core/services/location_service.dart';
import 'package:presensi_smkn1_beringin/core/services/storage_service.dart';
import 'package:presensi_smkn1_beringin/core/services/theme_service.dart';
import 'package:presensi_smkn1_beringin/core/theme/app_theme.dart';
import 'package:presensi_smkn1_beringin/core/widgets/ios_primitives.dart';
import 'package:presensi_smkn1_beringin/features/auth/login_screen.dart';
import 'package:presensi_smkn1_beringin/features/dashboard/dialogs/classmate_detail_dialog.dart';
import 'package:presensi_smkn1_beringin/features/dashboard/dialogs/edit_profile_dialog.dart';
import 'package:presensi_smkn1_beringin/features/dashboard/dialogs/panduan_sheet.dart';
import 'package:presensi_smkn1_beringin/features/dashboard/tabs/beranda_tab.dart';
import 'package:presensi_smkn1_beringin/features/dashboard/tabs/kehadiran_tab.dart';
import 'package:presensi_smkn1_beringin/features/dashboard/tabs/profil_tab.dart';
import 'package:presensi_smkn1_beringin/features/dashboard/widgets/campus_map_widget.dart';
import 'package:presensi_smkn1_beringin/features/splash/splash_screen.dart';

DashboardFullModel _buildSampleDashboard() {
  return DashboardFullModel(
    user: UserModel(
      id: 42,
      nisn: '0092506720',
      name: 'DIMAS AHNAF FATHURRAHMAN',
      username: 'dimas_ahnaf',
      kelasId: 3,
      kelasNama: 'XI PPLG 3',
      avatar: null,
      banner: null,
      isFaceEnrolled: true,
      hasChangedPassword: true,
      namaOrtu: 'Ahmad Fathurrahman',
      noHpOrtu: '081234567890',
      bio: 'Pelajar SMKN 1 Beringin',
      website: null,
    ),
    stats: StatsModel(
      persentase: 65,
      hadir: 11,
      izin: 1,
      sakit: 0,
      alpa: 5,
      total: 17,
    ),
    hasSesi: true,
    sudahHadir: false,
    sesi: SessionDetail(
      id: 101,
      kelasId: 3,
      kelasNama: 'XI PPLG 3',
      jamPelajaran: 'Presensi Pagi',
      guruNama: 'Guru Piket',
      tanggal: '2026-12-01',
      tipe: 'kelas',
    ),
    geofencing: GeofenceConfig(
      active: true,
      schoolName: 'SMK Negeri 1 Beringin',
      latitude: 3.5864763,
      longitude: 98.8810577,
      radiusMeters: 120,
      mode: 'polygon',
      polygonPoints: [
        LatLngPoint(lat: 3.5869, lng: 98.8807),
        LatLngPoint(lat: 3.5869, lng: 98.8815),
        LatLngPoint(lat: 3.5860, lng: 98.8815),
        LatLngPoint(lat: 3.5860, lng: 98.8807),
      ],
    ),
    temanSekelas: [
      ClassmateModel(
        id: 2,
        name: 'SITI AISYAH RAHMADANI',
        username: '0091112233',
        statusHariIni: 'hadir',
        jamAbsen: '07:12',
      ),
      ClassmateModel(
        id: 3,
        name: 'MUHAMMAD RIZKY PRATAMA',
        username: '0092223344',
        statusHariIni: 'belum',
      ),
    ],
    totalTeman: 2,
    riwayat: const [],
    jadwal: [
      JadwalItem(
        hari: 'selasa',
        jamKe: 1,
        jamMulai: '07:30',
        jamSelesai: '09:00',
        mapel: 'Pemrograman Perangkat Bergerak',
        guru: 'Ibu Sari Rahayu, S.Kom',
        ruangan: 'Lab PPLG 1',
        isBreak: false,
      ),
    ],
    calendar: CalendarData(
      monthName: 'Desember 2026',
      month: 12,
      year: 2026,
      daysInMonth: 31,
      todayDay: 1,
      days: List.generate(
        31,
        (i) => CalendarDay(
          day: i + 1,
          status: i == 0 ? 'hadir' : null,
          isToday: i == 0,
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    await StorageService.init();
    await ThemeService.init();
    await initializeDateFormatting('id_ID', null);
  });

  group('Mobile v2.2 Redesign Audit Verification', () {
    testWidgets(
      'ProfilTab Pengaturan trailing values right-align and chevrons line up cleanly on 360dp',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        AppColors.configure(Brightness.light);
        await ThemeService.set(ThemeMode.light);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: ProfilTab(
                data: _buildSampleDashboard(),
                onLogout: () {},
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));

        expect(tester.takeException(), isNull);
        expect(find.text('PENGATURAN'), findsOneWidget);
        expect(find.text('Terang'), findsOneWidget);
        expect(find.text('v$kAppVersionName'), findsOneWidget);

        // Ensure trailing text sits cleanly on the right half (no mid-row floating blank gap)
        final terangRight = tester.getTopRight(find.text('Terang')).dx;
        final versionRight =
            tester.getTopRight(find.text('v$kAppVersionName')).dx;
        expect(terangRight, greaterThan(200));
        expect(versionRight, greaterThan(200));

        // Verify Pengaturan chevrons (Tampilan, Info Teknis & Keamanan, Edit Profil Siswa, Keluar dari Akun)
        // share the same trailing column x-alignment within 6px.
        final chevronPositions = <double>[];
        for (final rowLabel in [
          'Tampilan',
          'Info Teknis & Keamanan',
          'Edit Profil Siswa',
          'Keluar dari Akun',
        ]) {
          final rowFinder = find.ancestor(
            of: find.text(rowLabel),
            matching: find.byType(Row),
          );
          final chevronInRow = find.descendant(
            of: rowFinder.first,
            matching: find.byIcon(LucideIcons.chevronRight),
          );
          expect(chevronInRow, findsOneWidget);
          chevronPositions.add(tester.getCenter(chevronInRow).dx);
        }

        final minDx = chevronPositions.reduce((a, b) => a < b ? a : b);
        final maxDx = chevronPositions.reduce((a, b) => a > b ? a : b);
        expect(maxDx - minDx, lessThanOrEqualTo(6.0));
      },
    );

    test('ProfilTab.resolveJurusan maps all 7 authentic SMKN 1 Beringin majors',
        () {
      expect(
        ProfilTab.resolveJurusan('XI PPLG 3'),
        'Pengembangan Perangkat Lunak & Gim',
      );
      expect(
        ProfilTab.resolveJurusan('XI TJKT 1'),
        'Teknik Jaringan Komputer & Telekomunikasi',
      );
      expect(
        ProfilTab.resolveJurusan('XII Kuliner 2'),
        'Kuliner & Tata Boga',
      );
      expect(
        ProfilTab.resolveJurusan('X Busana 1'),
        'Desain & Produksi Busana',
      );
      expect(
        ProfilTab.resolveJurusan('X Kecantikan 1'),
        'Tata Kecantikan Kulit & Rambut',
      );
      expect(
        ProfilTab.resolveJurusan('XI Perhotelan 2'),
        'Perhotelan',
      );
      expect(
        ProfilTab.resolveJurusan('XII ULW 1'),
        'Usaha Layanan Wisata',
      );
      expect(
        ProfilTab.resolveJurusan('Umum'),
        'SMK Negeri 1 Beringin',
      );
    });

    testWidgets(
      'BerandaTab renders Anti-AI-Slop Asymmetric Bento without overflow on 360dp Light & Dark OLED',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final sample = _buildSampleDashboard();

        for (final brightness in [Brightness.light, Brightness.dark]) {
          AppColors.configure(brightness);
          await tester.pumpWidget(
            MaterialApp(
              theme: brightness == Brightness.dark
                  ? AppTheme.darkTheme
                  : AppTheme.lightTheme,
              home: Scaffold(
                body: BerandaTab(
                  data: sample,
                  geofenceResult: null,
                  currentTimeWIB: '11:21:13 WIB',
                  onOpenScanner: () {},
                  onOpenRekap: () {},
                  onOpenKehadiran: () {},
                  onOpenTeman: () {},
                  onOpenPanduan: () {},
                  onProfileUpdated: (_) {},
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 350));

          expect(tester.takeException(), isNull);
          expect(find.text('KEHADIRAN SEMESTER'), findsOneWidget);
          expect(find.text('65%'), findsOneWidget);
          expect(find.text('Rekap'), findsOneWidget);
          expect(find.text('Panduan'), findsOneWidget);
          expect(find.text('Izin'), findsNothing);
          expect(find.text('API KEY REQUIRED'), findsNothing);
        }

        AppColors.configure(Brightness.light);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'CampusMapWidget renders real SMKN 1 Beringin map & bouncing GPS pin and disposes tickers cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        AppColors.configure(Brightness.light);
        final sample = _buildSampleDashboard();
        final geoResult = GeofenceResult(
          isInside: true,
          distanceMeters: 0,
          isMocked: false,
          position: Position(
            latitude: 3.5864763,
            longitude: 98.8810577,
            timestamp: DateTime.utc(2026, 12, 1, 11, 21),
            accuracy: 10.0,
            altitude: 0,
            altitudeAccuracy: 0,
            heading: 0,
            headingAccuracy: 0,
            speed: 0,
            speedAccuracy: 0,
            isMocked: false,
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: CampusMapWidget(
                  geofencing: sample.geofencing,
                  geofenceResult: geoResult,
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(tester.takeException(), isNull);
        expect(find.text('API KEY REQUIRED'), findsNothing);
        expect(find.text('Area Valid • 0m'), findsOneWidget);
        expect(find.text('SMKN 1 Beringin • Zona Area'), findsOneWidget);
        expect(find.byIcon(LucideIcons.layers), findsOneWidget);
        expect(find.byIcon(LucideIcons.maximize2), findsOneWidget);

        // Advance bounce ticker halfway and unmount to verify bounce + pulse AnimationControllers dispose cleanly
        await tester.pump(const Duration(milliseconds: 475));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'SplashScreen transitions with zero artificial wait to LoginScreen when logged out',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        AppColors.configure(Brightness.light);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SplashScreen(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));

        expect(tester.takeException(), isNull);
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.text('Masuk Portal Siswa'), findsOneWidget);

        // Drain LoginScreen staggered flutter_animate entrance timers cleanly
        await tester.pump(const Duration(milliseconds: 800));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'PanduanSheet exposes iOS Theme switcher, live readiness diagnostics & rules cleanly on 360dp Light & Dark',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() async {
          await ThemeService.set(ThemeMode.light);
          AppColors.configure(Brightness.light);
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final sample = _buildSampleDashboard();
        final geo = GeofenceResult(
          isInside: true,
          distanceMeters: 4,
          isMocked: false,
        );

        for (final brightness in [Brightness.light, Brightness.dark]) {
          AppColors.configure(brightness);
          await ThemeService.set(
            brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
          );
          await tester.pumpWidget(
            MaterialApp(
              theme: brightness == Brightness.dark
                  ? AppTheme.darkTheme
                  : AppTheme.lightTheme,
              home: Scaffold(
                body: Align(
                  alignment: Alignment.bottomCenter,
                  child: PanduanSheet(
                    data: sample,
                    geofenceResult: geo,
                  ),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 250));

          expect(tester.takeException(), isNull);
          expect(find.text('Panduan & Tampilan'), findsOneWidget);
          expect(find.text('TAMPILAN & TEMA iOS'), findsOneWidget);
          expect(find.text('KESIAPAN PRESENSI SAAT INI'), findsOneWidget);
          expect(find.text('ATURAN RESMI PRESENSI'), findsOneWidget);
          expect(find.text('Sistem'), findsOneWidget);
          expect(find.text('Terang'), findsOneWidget);
          expect(find.text('Gelap OLED'), findsOneWidget);
          expect(find.text('Area Valid • 4m'), findsOneWidget);
        }

        // Verify tapping 'Gelap OLED' segmented switch updates ThemeService cleanly
        await ThemeService.set(ThemeMode.light);
        await tester.pump(const Duration(milliseconds: 200));
        expect(ThemeService.mode.value, ThemeMode.light);
        await tester.tap(find.text('Gelap OLED'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(ThemeService.mode.value, ThemeMode.dark);
      },
    );

    testWidgets(
      'BerandaTab quick theme toggle switches Light <-> Dark cleanly on tap',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() async {
          await ThemeService.set(ThemeMode.light);
          AppColors.configure(Brightness.light);
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        AppColors.configure(Brightness.light);
        await ThemeService.set(ThemeMode.light);
        final sample = _buildSampleDashboard();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: BerandaTab(
                data: sample,
                geofenceResult: null,
                currentTimeWIB: '13:15:00 WIB',
                onOpenScanner: () {},
                onOpenRekap: () {},
                onOpenKehadiran: () {},
                onOpenTeman: () {},
                onOpenPanduan: () {},
                onProfileUpdated: (_) {},
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.byKey(const ValueKey('quick_theme_toggle')), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('quick_theme_toggle')));
        await tester.pump(const Duration(milliseconds: 200));
        expect(ThemeService.mode.value, ThemeMode.dark);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'KehadiranTab renders IosCircularProgressRing, Dapodik strip & IosInsetGroupedList cleanly on 360dp Light & Dark',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          AppColors.configure(Brightness.light);
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final base = _buildSampleDashboard();
        final sampleWithRiwayat = DashboardFullModel(
          user: base.user,
          stats: base.stats,
          hasSesi: base.hasSesi,
          sudahHadir: base.sudahHadir,
          sesi: base.sesi,
          geofencing: base.geofencing,
          temanSekelas: base.temanSekelas,
          totalTeman: base.totalTeman,
          riwayat: const [
            {
              'id': 1,
              'status': 'hadir',
              'tanggal': '01 Des 2026',
              'jam': '07:14',
              'mapel': 'Pemrograman Perangkat Bergerak',
              'guru': 'Ibu Sari Rahayu',
              'distance': 12.0,
            },
          ],
          jadwal: base.jadwal,
          calendar: base.calendar,
        );

        for (final brightness in [Brightness.light, Brightness.dark]) {
          AppColors.configure(brightness);
          await tester.pumpWidget(
            MaterialApp(
              theme: brightness == Brightness.dark
                  ? AppTheme.darkTheme
                  : AppTheme.lightTheme,
              home: Scaffold(
                body: KehadiranTab(
                  data: sampleWithRiwayat,
                  onOpenRekap: () {},
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 350));

          expect(tester.takeException(), isNull);
          expect(find.byType(IosCircularProgressRing), findsOneWidget);
          expect(find.byType(IosInsetGroupedList), findsOneWidget);
          expect(find.text('Standar Dapodik 75%'), findsOneWidget);
          expect(find.text('Perlu Perhatian'), findsOneWidget);
        }
      },
    );

    testWidgets(
      'ClassmateDetailDialog uses StudentAvatar with initials fallback and omits empty bio slop box',
      (tester) async {
        AppColors.configure(Brightness.light);
        final classmate = ClassmateModel(
          id: 282,
          name: 'Aurellia Navita Sari',
          username: '3102062091',
          avatar: 'accounts/3102062091_3102062091/avatar/photo.jpg',
          banner: null,
          bio: null,
          website: 'https://aurellia.id',
          statusHariIni: 'hadir',
          jamAbsen: '00:11',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: ClassmateDetailDialog(
                  classmate: classmate,
                  kelasNama: 'XI PPLG 3',
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));

        expect(tester.takeException(), isNull);
        expect(find.byType(StudentAvatar), findsOneWidget);
        expect(find.byType(IosInsetGroupedList), findsOneWidget);
        expect(find.text('Aurellia Navita Sari'), findsOneWidget);
        expect(find.text('Hadir 00:11 WIB'), findsNWidgets(2));
        expect(find.text('AN'), findsOneWidget);
        expect(
          find.text('Teman ini belum menulis biografi profil.'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'EditProfileDialog renders StudentAvatar, WhatsAppBrandIcon & clean placeholder without personal URL slop',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        AppColors.configure(Brightness.light);
        final user = _buildSampleDashboard().user;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: EditProfileDialog(
                user: user,
                onProfileUpdated: (_) {},
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));

        expect(tester.takeException(), isNull);
        expect(find.text('Edit Profil Siswa'), findsOneWidget);
        expect(find.byType(StudentAvatar), findsOneWidget);
        expect(find.byType(WhatsAppBrandIcon), findsOneWidget);
        expect(find.text('dimas.tiksmkn1beringin.my.id'), findsNothing);
        expect(find.text('portofolio-kamu.id'), findsOneWidget);
      },
    );
  });
}
