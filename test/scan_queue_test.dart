import 'package:flutter_test/flutter_test.dart';
import 'package:presensi_smkn1_beringin/core/services/scan_queue_service.dart';
import 'package:presensi_smkn1_beringin/features/scanner/scanner_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('label sukses memakai status dari server', () {
    expect(scanSuccessLabel({'waktu_scan': '07:12:33', 'late_minutes': 0}),
        'Pukul 07:12 WIB • Tepat Waktu');
    expect(scanSuccessLabel({'waktu_scan': '07:45:00', 'late_minutes': 15}),
        'Pukul 07:45 WIB • Terlambat 15 menit');
    expect(scanSuccessLabel(null), '');
  });

  test('antrian menerima scan via WiFi tanpa GPS dan bertahan saat belum login',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await ScanQueueService.enqueue(imageBase64: 'x', isMocked: false);
    expect(await ScanQueueService.syncPending(), 0);
    expect(await ScanQueueService.pendingCount(), 1);
    expect(ScanQueueService.takeRejection(), isNull);
  });
}
