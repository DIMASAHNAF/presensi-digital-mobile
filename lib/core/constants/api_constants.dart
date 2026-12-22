import 'package:flutter/foundation.dart' show kIsWeb;

class ApiConstants {
  // Canonical school coordinates (matches school_settings in MySQL)
  static const double defaultSchoolLat = 3.5864763;
  static const double defaultSchoolLng = 98.8810577;

  static const String _defaultOrigin =
      'https://presensi.smknegeri1beringin.sch.id';

  static String get _origin {
    if (kIsWeb) {
      final base = Uri.base;
      if ((base.scheme == 'http' || base.scheme == 'https') &&
          base.host.isNotEmpty &&
          base.host != 'localhost' &&
          base.host != '127.0.0.1') {
        return base.origin;
      }
    }
    return _defaultOrigin;
  }

  // Base URL pointing directly to the proxied Rust Microservice (presensi-rust-api v2)
  static String get baseUrl => '$_origin/api/v1';
  static String get storageBaseUrl => '$_origin/storage';

  // Auth Endpoints
  static String get login => '$baseUrl/auth/login';
  static String get appConfig => '$baseUrl/app/config';
  static String get register => '$baseUrl/auth/register';

  // Master Data
  static String get kelas => '$baseUrl/kelas';

  // Siswa Endpoints
  static String get me => '$baseUrl/siswa/me';
  static String get updatePassword => '$baseUrl/siswa/update-password';
  static String get dashboardFull => '$baseUrl/siswa/dashboard-full';
  static String get sesiAktif => '$baseUrl/siswa/sesi-aktif';
  static String get scanWajah => '$baseUrl/siswa/scan-wajah';
  static String get enrollWajah => '$baseUrl/siswa/enroll-wajah';
  static String get riwayat => '$baseUrl/siswa/riwayat';
  static String get notifications => '$baseUrl/siswa/notifications';
  static String get device => '$baseUrl/siswa/device';
  static String get deviceReset => '$baseUrl/siswa/device/reset';

  static const String webStorageCacheTag = 'cb=3';

  /// Resolves a stored avatar/banner relative path or full URL into a clean, loadable URL.
  /// Returns an empty string for null, empty, or Laravel sentinel `'0'` / `'null'`.
  static String resolveStorageUrl(String? path) {
    if (path == null) return '';
    final trimmed = path.trim();
    if (trimmed.isEmpty ||
        trimmed == '0' ||
        trimmed.toLowerCase() == 'null') {
      return '';
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      final encoded = Uri.encodeFull(trimmed);
      if (kIsWeb &&
          encoded.startsWith(storageBaseUrl) &&
          !encoded.contains('cb=')) {
        return encoded.contains('?')
            ? '$encoded&$webStorageCacheTag'
            : '$encoded?$webStorageCacheTag';
      }
      return encoded;
    }
    var clean = trimmed;
    while (clean.startsWith('/')) {
      clean = clean.substring(1);
    }
    if (clean.startsWith('storage/')) {
      clean = clean.substring('storage/'.length);
    }
    if (clean.isEmpty || clean == '0') return '';
    final resolved = Uri.encodeFull('$storageBaseUrl/$clean');
    if (kIsWeb) {
      return resolved.contains('?')
          ? '$resolved&$webStorageCacheTag'
          : '$resolved?$webStorageCacheTag';
    }
    return resolved;
  }
}
