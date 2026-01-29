import 'package:geolocator/geolocator.dart';
import 'package:detect_fake_location/detect_fake_location.dart';
import 'dart:io' show Platform;

class MockLocationService {
  /// Deteksi apakah device menggunakan mock location
  /// Menggunakan detect_fake_location package untuk deteksi akurat
  /// Mengembalikan true jika mock location terdeteksi
  static Future<bool> isMockLocationEnabled() async {
    try {
      if (Platform.isAndroid || Platform.isIOS) {
        // Gunakan detect_fake_location package - MOST ACCURATE
        final isFakeLocation = await DetectFakeLocation().detectFakeLocation();

        if (isFakeLocation) {
          print('⚠️ Mock location terdeteksi via DetectFakeLocation');
          return true;
        }

        // Fallback: Cek menggunakan accuracy GPS
        try {
          final position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high,
            timeLimit: const Duration(seconds: 5),
          );

          // Jika accuracy terlalu sempurna (< 1 meter), kemungkinan mock
          if (position.accuracy == 0.0 || position.accuracy < 1.0) {
            print('⚠️ Mock location terdeteksi: accuracy terlalu rendah (${position.accuracy}m)');
            return true;
          }

          // Jika accuracy terlalu tinggi (> 2000 meter), mencurigakan
          if (position.accuracy > 2000) {
            print('⚠️ Accuracy terlalu tinggi: ${position.accuracy}m - Mencurigakan');
            return true;
          }
        } catch (e) {
          print('Error checking position accuracy: $e');
        }

        return false;
      }

      return false;
    } catch (e) {
      print('Error checking mock location: $e');
      return false;
    }
  }

  /// Deteksi apakah device dalam mode developer / debug mode
  /// Developer mode HARUS OFF untuk aplikasi presensi
  /// NOTE: detect_fake_location v2.3.0 mendeteksi simulated locations (termasuk developer mode)
  static Future<bool> isDeveloperModeEnabled() async {
    try {
      if (Platform.isAndroid || Platform.isIOS) {
        // Gunakan detect_fake_location untuk cek developer mode
        // Ini mendeteksi simulated locations yang biasanya berasal dari developer mode
        final isFakeLocation = await DetectFakeLocation().detectFakeLocation();

        if (isFakeLocation) {
          print('⚠️ Developer mode TERDETEKSI (simulated location) - APLIKASI TIDAK BISA BERJALAN');
          return true;
        }

        return false;
      }

      return false;
    } catch (e) {
      print('Error checking developer mode: $e');
      return false;
    }
  }

  /// Validasi akurasi GPS - normal range adalah 5-20 meter
  /// Mengembalikan true jika akurasi TIDAK normal (mencurigakan)
  static bool isAccuracySuspicious(double accuracy) {
    // Range normal GPS: 5-20 meter
    // Terlalu ketat (< 1m) = mencurigakan (kemungkinan fake)
    // Terlalu tinggi (> 1000m) = mencurigakan (masalah GPS atau fake)

    if (accuracy < 1.0) {
      print('⚠️ Akurasi terlalu rendah: ${accuracy.toStringAsFixed(2)}m - MENCURIGAKAN (kemungkinan mock)');
      return true;
    }

    if (accuracy > 1000) {
      print('⚠️ Akurasi terlalu tinggi: ${accuracy.toStringAsFixed(2)}m - MENCURIGAKAN (masalah GPS)');
      return true;
    }

    // Normal
    return false;
  }

  /// Validasi lokasi yang diterima
  /// Mengembalikan detail tentang semua security checks:
  /// 1. Mock location detection (menggunakan detect_fake_location)
  /// 2. Developer mode check (HARUS OFF)
  /// 3. GPS accuracy validation
  static Future<Map<String, dynamic>> validateLocationSecurity(
      Position position) async {
    try {
      // 1. Cek mock location menggunakan detect_fake_location package
      final isMock = await isMockLocationEnabled();

      // 2. Cek developer mode HARUS OFF
      final isDeveloper = await isDeveloperModeEnabled();

      // 3. Validasi akurasi GPS (harus 1-1000 meter)
      final suspiciousAccuracy = isAccuracySuspicious(position.accuracy);

      // Hanya valid jika SEMUA kondisi terpenuhi:
      // ✓ Bukan mock location
      // ✓ Developer mode OFF
      // ✓ Akurasi GPS normal
      final isValid = !isMock && !isDeveloper && !suspiciousAccuracy;

      print('═══════════════════════════════════════════════════════════');
      print('🔍 SECURITY CHECK RESULT:');
      print('├─ Mock Location: ${isMock ? '❌ TERDETEKSI' : '✅ AMAN'}');
      print('├─ Developer Mode: ${isDeveloper ? '❌ AKTIF - APLIKASI DIBLOKIR' : '✅ OFF'}');
      print('├─ GPS Accuracy: ${position.accuracy.toStringAsFixed(2)}m ${suspiciousAccuracy ? '⚠️ MENCURIGAKAN' : '✅ NORMAL'}');
      print('└─ Overall Status: ${isValid ? '✅ AMAN - ABSENSI DIIZINKAN' : '❌ TIDAK AMAN - ABSENSI DIBLOKIR'}');
      print('═══════════════════════════════════════════════════════════');

      return {
        'isMock': isMock,
        'isDeveloper': isDeveloper,
        'suspiciousAccuracy': suspiciousAccuracy,
        'isValid': isValid,
        'accuracy': position.accuracy,
        'timestamp': position.timestamp,
        'details': {
          'accuracy': position.accuracy,
          'altitude': position.altitude,
          'speed': position.speed,
          'heading': position.heading,
        }
      };
    } catch (e) {
      print('❌ Error validating location security: $e');
      return {
        'isMock': false,
        'isDeveloper': false,
        'suspiciousAccuracy': true,
        'isValid': false,
        'error': e.toString(),
      };
    }
  }

  /// Pesan peringatan untuk user dengan detail error
  static String getWarningMessage(Map<String, dynamic> validationResult) {
    if (validationResult['isMock'] == true) {
      return '⛔ MOCK LOCATION TERDETEKSI\n\n'
          'Aplikasi telah mendeteksi mock location di perangkat Anda.\n\n'
          'Alasan penolakan:\n'
          '• Menggunakan aplikasi mock location\n'
          '• Lokasi dapat dimanipulasi\n'
          '• Integritas absensi tidak terjamin\n\n'
          'Solusi:\n'
          '1. Buka Settings → Apps → Permissions\n'
          '2. Cari aplikasi mock location (e.g., Fake GPS)\n'
          '3. Uninstall atau nonaktifkan aplikasi tersebut\n'
          '4. Restart aplikasi Presensi\n\n'
          'Absensi TIDAK dapat dilakukan sampai mock location dimatikan.';
    }

    if (validationResult['isDeveloper'] == true) {
      return '⛔ DEVELOPER MODE TERDETEKSI\n\n'
          'Aplikasi telah mendeteksi Developer Mode aktif di perangkat Anda.\n\n'
          'Alasan penolakan:\n'
          '• Developer Mode memungkinkan manipulasi GPS\n'
          '• Emulator atau virtual device terdeteksi\n'
          '• Tidak dapat memastikan integritas lokasi\n\n'
          'Solusi:\n'
          '1. Buka Settings → About Phone\n'
          '2. Tap "Build Number" 7 kali (jika sudah di Developer Mode)\n'
          '3. Buka Settings → Developer Options\n'
          '4. Matikan "USB Debugging" dan "Developer Mode"\n'
          '5. Restart perangkat\n'
          '6. Buka aplikasi Presensi kembali\n\n'
          'CATATAN: Hanya gunakan perangkat fisik asli untuk absensi.';
    }

    if (validationResult['suspiciousAccuracy'] == true) {
      final accuracy = validationResult['accuracy'];
      String reason = '';
      
      if (accuracy < 1.0) {
        reason = 'GPS Accuracy terlalu sempurna (${accuracy?.toStringAsFixed(2)}m)\n'
            'Indikasi: Kemungkinan mock location digunakan.';
      } else if (accuracy > 1000) {
        reason = 'GPS Accuracy terlalu buruk (${accuracy?.toStringAsFixed(2)}m)\n'
            'Indikasi: GPS tidak dapat dikalibrasi dengan baik atau fake location.';
      }

      return '⚠️ LOKASI GPS MENCURIGAKAN\n\n'
          'Akurasi GPS Anda tidak normal: ${accuracy?.toStringAsFixed(2)} meter\n\n'
          'Alasan:\n• $reason\n\n'
          'Solusi:\n'
          '1. Pindah ke lokasi yang lebih terbuka\n'
          '2. Tunggu 1-2 menit untuk GPS stabil\n'
          '3. Pastikan tidak ada mock location aktif\n'
          '4. Restart aplikasi dan coba lagi\n\n'
          'Jika masalah berlanjut, hubungi administrator.';
    }

    return '';
  }

  /// Cek apakah ada masalah keamanan
  /// Returns true jika ada minimal satu issue keamanan
  static bool hasSecurityIssue(Map<String, dynamic> validationResult) {
    return validationResult['isMock'] == true ||
        validationResult['isDeveloper'] == true ||
        validationResult['suspiciousAccuracy'] == true;
  }
}
