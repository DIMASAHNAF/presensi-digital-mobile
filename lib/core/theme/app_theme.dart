import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

//  APPLE iOS 18 ENTERPRISE DESIGN SYSTEM — SMK NEGERI 1 BERINGIN
//  Diselaraskan dengan Figcraft Semantic Tokens (Light & Dark OLED)
//  Kontras WCAG AA untuk seluruh teks, badge status, dan permukaan.

class _Palette {
  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color surfaceElevated;
  final Color surfaceSecondary;
  final Color tabBar;
  final Color primaryBlue;
  final Color brandTint;
  final Color primaryNavy;
  final Color primaryIndigo;
  final Color success;
  final Color successBg;
  final Color successBorder;
  final Color warning;
  final Color warningText;
  final Color warningBg;
  final Color warningBorder;
  final Color danger;
  final Color dangerBg;
  final Color dangerBorder;
  final Color info;
  final Color infoBg;
  final Color indigoBg;
  final Color textMain;
  final Color textSecondary;
  final Color textMuted;
  final Color textQuaternary;
  final Color border;
  final Color borderLight;
  final Color borderSubtle;
  final Color separator;
  final Color primaryDark;
  final Color primaryDeep;
  final Color shadow;
  final Color infoBorder;
  final Color amberDeep;
  final Color waGreen;
  final Color coverMaroon;
  final Color coverMaroonSubtle;

  const _Palette({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.surfaceElevated,
    required this.surfaceSecondary,
    required this.tabBar,
    required this.primaryBlue,
    required this.brandTint,
    required this.primaryNavy,
    required this.primaryIndigo,
    required this.success,
    required this.successBg,
    required this.successBorder,
    required this.warning,
    required this.warningText,
    required this.warningBg,
    required this.warningBorder,
    required this.danger,
    required this.dangerBg,
    required this.dangerBorder,
    required this.info,
    required this.infoBg,
    required this.indigoBg,
    required this.textMain,
    required this.textSecondary,
    required this.textMuted,
    required this.textQuaternary,
    required this.border,
    required this.borderLight,
    required this.borderSubtle,
    required this.separator,
    required this.primaryDark,
    required this.primaryDeep,
    required this.shadow,
    required this.infoBorder,
    required this.amberDeep,
    required this.waGreen,
    required this.coverMaroon,
    required this.coverMaroonSubtle,
  });
}

// Figcraft Semantic Mode 1: Light (Enterprise iOS High-Contrast)
const _light = _Palette(
  background: Color(0xFFF4F6F9), // color/bg/grouped
  surface: Color(0xFFFFFFFF), // color/bg/surface
  surfaceMuted: Color(0xFFE2E8F0), // color/bg/subtle
  surfaceElevated: Color(0xFFF8FAFC), // color/bg/elevated
  surfaceSecondary: Color(0xFFF8FAFC),
  tabBar: Color(0xFAFFFFFF), // color/bg/tabbar 98%
  primaryBlue: Color(0xFF0066EE), // color/brand/primary
  brandTint: Color(0xFF0066EE),
  primaryNavy: Color(0xFF0F172A),
  primaryIndigo: Color(0xFF7E22CE), // color/tint/purple
  success: Color(0xFF15803D), // color/status/success
  successBg: Color(0xFFEAF8EF), // color/status/success-bg
  successBorder: Color(0xFFBBF7D0),
  warning: Color(0xFFEA580C), // color/status/warning-icon
  warningText: Color(0xFFC2410C), // color/status/warning-text
  warningBg: Color(0xFFFFF7ED), // color/status/warning-bg
  warningBorder: Color(0xFFFED7AA),
  danger: Color(0xFFB91C1C), // color/status/danger
  dangerBg: Color(0xFFFEF2F2), // color/status/danger-bg
  dangerBorder: Color(0xFFFECACA),
  info: Color(0xFF0066EE), // color/status/info
  infoBg: Color(0xFFEFF6FF), // color/status/info-bg
  indigoBg: Color(0xFFFAF5FF), // color/tint/purple-bg
  textMain: Color(0xFF0F172A), // color/label/primary
  textSecondary: Color(0xFF475569), // color/label/secondary
  textMuted: Color(0xFF5A6A80), // color/label/tertiary
  textQuaternary: Color(0xFF94A3B8),
  border: Color(0xFFE2E8F0),
  borderLight: Color(0xFFE2E8F0),
  borderSubtle: Color(0xFFF1F5F9),
  separator: Color(0x14000000), // color/separator/default (8%)
  primaryDark: Color(0xFF0F172A),
  primaryDeep: Color(0xFF0F172A),
  shadow: Color(0xFF0F172A),
  infoBorder: Color(0xFFBFDBFE),
  amberDeep: Color(0xFFC2410C),
  waGreen: Color(0xFF16A34A),
  coverMaroon: Color(0xFF881337), // color/cover/maroon
  coverMaroonSubtle: Color(0xFF9F1239), // color/cover/maroon-subtle
);

// Figcraft Semantic Mode 2: True OLED Dark
const _dark = _Palette(
  background: Color(0xFF000000), // color/bg/grouped
  surface: Color(0xFF1C1C1E), // color/bg/surface
  surfaceMuted: Color(0xFF3A3A3C), // color/bg/subtle
  surfaceElevated: Color(0xFF2C2C2E), // color/bg/elevated
  surfaceSecondary: Color(0xFF2C2C2E),
  tabBar: Color(0xE61C1C1E), // color/bg/tabbar 90%
  primaryBlue: Color(0xFF0A84FF), // crisp white-on-blue button contrast
  brandTint: Color(0xFF60A5FA), // color/brand/primary dark accent for text/icons
  primaryNavy: Color(0xFFF8FAFC),
  primaryIndigo: Color(0xFFC084FC), // color/tint/purple
  success: Color(0xFF4ADE80), // color/status/success
  successBg: Color(0xFF0D2E16), // color/status/success-bg
  successBorder: Color(0xFF166534),
  warning: Color(0xFFFB923C), // color/status/warning-icon
  warningText: Color(0xFFFB923C), // color/status/warning-text
  warningBg: Color(0xFF361806), // color/status/warning-bg
  warningBorder: Color(0xFF7C2D12),
  danger: Color(0xFFF87171), // color/status/danger
  dangerBg: Color(0xFF331214), // color/status/danger-bg
  dangerBorder: Color(0xFF7F1D1D),
  info: Color(0xFF38BDF8), // color/status/info
  infoBg: Color(0xFF0C2540), // color/status/info-bg
  indigoBg: Color(0xFF25143A), // color/tint/purple-bg
  textMain: Color(0xFFFFFFFF), // color/label/primary
  textSecondary: Color(0xA6EBEBF5), // color/label/secondary (65%)
  textMuted: Color(0x99EBEBF5), // color/label/tertiary (60%)
  textQuaternary: Color(0xFF636366),
  border: Color(0xFF2C2C2E),
  borderLight: Color(0xFF38383A),
  borderSubtle: Color(0xFF2C2C2E),
  separator: Color(0x14FFFFFF), // color/separator/default (8%)
  primaryDark: Color(0xFFFFFFFF),
  primaryDeep: Color(0xFF2C2C2E),
  shadow: Color(0xFF000000),
  infoBorder: Color(0xFF1E3A5F),
  amberDeep: Color(0xFFFB923C),
  waGreen: Color(0xFF25D366),
  coverMaroon: Color(0xFF4C0519), // color/cover/maroon dark
  coverMaroonSubtle: Color(0xFF370617), // color/cover/maroon-subtle dark
);

class AppColors {
  static Brightness _brightness = Brightness.light;

  /// Dipanggil sekali dari MaterialApp.builder.
  static void configure(Brightness brightness) {
    _brightness = brightness;
  }

  static bool get isDark => _brightness == Brightness.dark;

  static _Palette get _p => isDark ? _dark : _light;

  static Color get background => _p.background;
  static Color get surface => _p.surface;
  static Color get surfaceMuted => _p.surfaceMuted;
  static Color get surfaceElevated => _p.surfaceElevated;
  static Color get surfaceSecondary => _p.surfaceSecondary;
  static Color get tabBar => _p.tabBar;

  static Color get primaryBlue => _p.primaryBlue;
  static Color get brandTint => _p.brandTint;
  static Color get primaryNavy => _p.primaryNavy;
  static Color get primaryIndigo => _p.primaryIndigo;
  static Color get success => _p.success;
  static Color get successBg => _p.successBg;
  static Color get successBorder => _p.successBorder;
  static Color get warning => _p.warning;
  static Color get warningText => _p.warningText;
  static Color get warningBg => _p.warningBg;
  static Color get warningBorder => _p.warningBorder;
  static Color get danger => _p.danger;
  static Color get dangerBg => _p.dangerBg;
  static Color get dangerBorder => _p.dangerBorder;
  static Color get info => _p.info;
  static Color get infoBg => _p.infoBg;
  static Color get indigoBg => _p.indigoBg;

  static Color get textMain => _p.textMain;
  static Color get textSecondary => _p.textSecondary;
  static Color get textMuted => _p.textMuted;
  static Color get textQuaternary => _p.textQuaternary;

  static Color get border => _p.border;
  static Color get borderLight => _p.borderLight;
  static Color get borderSubtle => _p.borderSubtle;
  static Color get separator => _p.separator;
  static Color get primaryDark => _p.primaryDark;
  static Color get primaryDeep => _p.primaryDeep;
  static Color get shadow => _p.shadow;
  static Color get infoBorder => _p.infoBorder;
  static Color get amberDeep => _p.amberDeep;
  static Color get waGreen => _p.waGreen;
  static Color get coverMaroon => _p.coverMaroon;
  static Color get coverMaroonSubtle => _p.coverMaroonSubtle;

  /// Figcraft Radius Tokens
  static const double radiusBadge = 8.0;
  static const double radiusControl = 12.0;
  static const double radiusCard = 16.0;
  static const double radiusSheet = 24.0;
  static const double radiusPill = 999.0;

  /// Minimalist iOS grouped decoration: flat crisp surface + whisper hairline by default;
  /// soft 2-layer Apple elevation shadow only when `elevated: true`.
  static BoxDecoration cardDecoration({
    double radius = radiusCard,
    Color? color,
    Color? borderColor,
    bool elevated = false,
  }) {
    return BoxDecoration(
      color: color ?? surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ??
            (isDark
                ? border.withOpacity(0.75)
                : separator.withOpacity(0.55)),
        width: 0.6,
      ),
      boxShadow: (isDark || !elevated)
          ? null
          : [
              BoxShadow(
                color: shadow.withOpacity(0.045),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
              BoxShadow(
                color: shadow.withOpacity(0.02),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
    );
  }

  /// Semantic standing color for attendance percentage (never green when < 75%).
  static Color attendanceStatusColor(int percentage) {
    if (percentage >= 75) return success;
    if (percentage >= 60) return warning;
    return danger;
  }

  static Color attendanceStatusBg(int percentage) {
    if (percentage >= 75) return successBg;
    if (percentage >= 60) return warningBg;
    return dangerBg;
  }

  static Color attendanceStatusBorder(int percentage) {
    if (percentage >= 75) return successBorder;
    if (percentage >= 60) return warningBorder;
    return dangerBorder;
  }

  static LinearGradient get maroonBannerGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [coverMaroon, coverMaroonSubtle],
      );

  static LinearGradient get appleCardGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? const [Color(0xFF1C1C1E), Color(0xFF2C2C2E)]
            : const [Color(0xFFFFFFFF), Color(0xFFF8FAFC)],
      );

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF0066EE), Color(0xFF0052CC)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class AppTheme {
  static ThemeData get lightTheme => _theme(Brightness.light);
  static ThemeData get darkTheme => _theme(Brightness.dark);

  static ThemeData _theme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final p = isDark ? _dark : _light;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      primaryColor: p.primaryBlue,
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      cardColor: p.surface,
      dividerColor: p.separator,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: p.primaryBlue,
        secondary: p.primaryIndigo,
        surface: p.surface,
        error: p.danger,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: p.textMain,
        onError: Colors.white,
      ),
      textTheme: GoogleFonts.interTextTheme(
        isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme,
      ).copyWith(
        // Figcraft Type/Large Title (34/Bold, -0.6)
        headlineLarge: GoogleFonts.plusJakartaSans(
          fontSize: 32,
          fontWeight: FontWeight.w800,
          color: p.textMain,
          letterSpacing: -0.6,
          height: 1.18,
        ),
        // Figcraft Type/Title (22/SemiBold, -0.4)
        headlineMedium: GoogleFonts.plusJakartaSans(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: p.textMain,
          letterSpacing: -0.4,
          height: 1.25,
        ),
        // Figcraft Type/Headline (17/SemiBold, -0.2)
        headlineSmall: GoogleFonts.plusJakartaSans(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: p.textMain,
          letterSpacing: -0.2,
          height: 1.28,
        ),
        titleLarge: GoogleFonts.plusJakartaSans(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: p.textMain,
          letterSpacing: -0.2,
        ),
        titleMedium: GoogleFonts.inter(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: p.textMain,
        ),
        bodyLarge: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          color: p.textSecondary,
          height: 1.38,
        ),
        bodyMedium: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: p.textSecondary,
          height: 1.4,
        ),
        bodySmall: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: p.textMuted,
          height: 1.35,
        ),
      ),
    );
  }
}
