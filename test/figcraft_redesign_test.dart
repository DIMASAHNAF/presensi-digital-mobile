import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:presensi_smkn1_beringin/core/models/session_model.dart';
import 'package:presensi_smkn1_beringin/core/theme/app_theme.dart';
import 'package:presensi_smkn1_beringin/core/widgets/ios_primitives.dart';
import 'package:presensi_smkn1_beringin/features/auth/login_screen.dart';
import 'package:presensi_smkn1_beringin/features/dashboard/dialogs/info_teknis_dialog.dart';
import 'package:presensi_smkn1_beringin/features/scanner/scanner_screen.dart';
import 'package:presensi_smkn1_beringin/features/splash/force_update_screen.dart';

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('id_ID', null);
  });

  group('Figcraft Enterprise iOS 18 Design System', () {
    test('exposes exact WCAG AA Light and True OLED Dark tokens', () {
      AppColors.configure(Brightness.light);
      expect(AppColors.background, const Color(0xFFF4F6F9));
      expect(AppColors.primaryBlue, const Color(0xFF0066EE));
      expect(AppColors.textMain, const Color(0xFF0F172A));
      expect(AppColors.success, const Color(0xFF15803D));
      expect(AppColors.danger, const Color(0xFFB91C1C));
      expect(AppColors.coverMaroon, const Color(0xFF881337));

      AppColors.configure(Brightness.dark);
      expect(AppColors.background, const Color(0xFF000000));
      expect(AppColors.surface, const Color(0xFF1C1C1E));
      expect(AppColors.surfaceElevated, const Color(0xFF2C2C2E));
      expect(AppColors.success, const Color(0xFF4ADE80));
      expect(AppColors.danger, const Color(0xFFF87171));
      expect(AppColors.coverMaroon, const Color(0xFF4C0519));
      AppColors.configure(Brightness.light);
    });

    testWidgets(
        'SchoolBrandHeader renders crest + Kolaborasi Sumut Berkah without overflow on 360dp Light & Dark',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      for (final brightness in [Brightness.light, Brightness.dark]) {
        AppColors.configure(brightness);
        await tester.pumpWidget(
          MaterialApp(
            theme: brightness == Brightness.dark
                ? AppTheme.darkTheme
                : AppTheme.lightTheme,
            home: const Scaffold(
              body: Column(
                children: [
                  SchoolBrandHeader(subtitle: 'Portal Siswa'),
                ],
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.text('Portal Siswa'), findsOneWidget);
        expect(find.byType(KolaborasiSumutLogo), findsOneWidget);
      }
      AppColors.configure(Brightness.light);
    });

    testWidgets(
        'LoginScreen, ForceUpdateScreen, InfoTeknisDialog, and ScannerScreen render cleanly on 360dp',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      AppColors.configure(Brightness.light);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      expect(find.text('Masuk Portal Siswa'), findsOneWidget);
      expect(find.text('Aktivasi akun pertama kali'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ForceUpdateScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      expect(find.text('Perbarui Aplikasi'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: InfoTeknisDialog(),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.text('Keamanan & Info Teknis'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: ScannerScreen(
            geofenceConfig: GeofenceConfig(
              active: false,
              schoolName: 'SMK Negeri 1 Beringin',
              mode: 'radius',
              latitude: 3.586138,
              longitude: 98.881361,
              radiusMeters: 110,
              polygonPoints: const [],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Presensi Wajah'), findsOneWidget);
      expect(find.text('Konfirmasi Presensi'), findsOneWidget);
      expect(find.text('Face ID'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
