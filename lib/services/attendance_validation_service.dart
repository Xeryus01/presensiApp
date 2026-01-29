import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'database_service.dart';
import 'office_assignment_service.dart';

class AttendanceValidationService {
  final DatabaseService _databaseService = DatabaseService();
  final OfficeAssignmentService _officeAssignmentService =
      OfficeAssignmentService();

  /// Validasi lokasi sebelum pegawai bisa melakukan check-in/check-out
  /// Returns map dengan detail validasi
  Future<Map<String, dynamic>> validateAttendanceLocation({
    required Position? currentPosition,
    required String pegawaiUid,
  }) async {
    try {
      // Jika tidak bisa dapat lokasi
      if (currentPosition == null) {
        return {
          'isValid': false,
          'message': 'Tidak dapat mengakses lokasi perangkat',
          'errorType': 'LOCATION_ERROR',
        };
      }

      // Validasi dengan assigned office
      final validationResult =
          await _officeAssignmentService.validateAttendanceLocation(
        pegawaiUid: pegawaiUid,
        userLatitude: currentPosition.latitude,
        userLongitude: currentPosition.longitude,
      );

      return validationResult;
    } catch (e) {
      print('Error in validateAttendanceLocation: $e');
      return {
        'isValid': false,
        'message': 'Error: $e',
        'errorType': 'VALIDATION_ERROR',
      };
    }
  }

  /// Cek apakah dapat permission lokasi
  Future<bool> checkLocationPermission() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        await Geolocator.openLocationSettings();
        return false;
      }

      return permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always;
    } catch (e) {
      print('Error checking location permission: $e');
      return false;
    }
  }

  /// Ambil lokasi current user
  Future<Position?> getCurrentLocation() async {
    try {
      final hasPermission = await checkLocationPermission();
      if (!hasPermission) {
        print('Location permission denied');
        return null;
      }

      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
    } catch (e) {
      print('Error getting current location: $e');
      return null;
    }
  }

  /// Proses check-in dengan validasi lokasi
  Future<Map<String, dynamic>> processCheckIn({
    required String pegawaiUid,
  }) async {
    try {
      // Ambil lokasi current
      final currentLocation = await getCurrentLocation();

      // Validasi lokasi
      final validationResult = await validateAttendanceLocation(
        currentPosition: currentLocation,
        pegawaiUid: pegawaiUid,
      );

      // Jika tidak valid, return error
      if (!validationResult['isValid']) {
        return {
          'success': false,
          'message': validationResult['message'],
          'validation': validationResult,
        };
      }

      // Jika valid, catat attendance
      final now = DateTime.now();
      final customUID = await _databaseService.getCustomUID();

      final attendanceData = {
        'uid': customUID,
        'type': 'masuk',
        'timestamp': now.toIso8601String(),
        'latitude': currentLocation!.latitude,
        'longitude': currentLocation.longitude,
        'accuracy': currentLocation.accuracy,
        'office_id': validationResult['assignedOffice']?.id,
        'date': DateTime(now.year, now.month, now.day).toIso8601String(),
      };

      // Catat ke database
      await _databaseService.recordAttendance(attendanceData);

      return {
        'success': true,
        'message': 'Check-in berhasil',
        'data': attendanceData,
        'validation': validationResult,
      };
    } catch (e) {
      print('Error processing check-in: $e');
      return {
        'success': false,
        'message': 'Error: $e',
        'validation': null,
      };
    }
  }

  /// Proses check-out dengan validasi lokasi
  Future<Map<String, dynamic>> processCheckOut({
    required String pegawaiUid,
  }) async {
    try {
      // Ambil lokasi current
      final currentLocation = await getCurrentLocation();

      // Validasi lokasi (bisa lebih relaxed untuk check-out, optional)
      final validationResult = await validateAttendanceLocation(
        currentPosition: currentLocation,
        pegawaiUid: pegawaiUid,
      );

      // Jika tidak valid untuk check-out, bisa beri warning tapi tetap process
      if (!validationResult['isValid']) {
        print('Warning: ${validationResult['message']}');
      }

      // Catat attendance checkout
      final now = DateTime.now();
      final customUID = await _databaseService.getCustomUID();

      final attendanceData = {
        'uid': customUID,
        'type': 'pulang',
        'timestamp': now.toIso8601String(),
        'latitude': currentLocation?.latitude,
        'longitude': currentLocation?.longitude,
        'accuracy': currentLocation?.accuracy,
        'office_id': validationResult['assignedOffice']?.id,
        'date': DateTime(now.year, now.month, now.day).toIso8601String(),
      };

      // Catat ke database
      await _databaseService.recordAttendance(attendanceData);

      return {
        'success': true,
        'message': 'Check-out berhasil',
        'data': attendanceData,
        'validation': validationResult,
      };
    } catch (e) {
      print('Error processing check-out: $e');
      return {
        'success': false,
        'message': 'Error: $e',
        'validation': null,
      };
    }
  }

  /// Format message untuk ditampilkan ke user
  String formatValidationMessage(Map<String, dynamic> validationResult) {
    if (validationResult['isValid'] == true) {
      return validationResult['message'] ?? 'Lokasi valid, silahkan absen';
    } else {
      final distance = validationResult['distance'];
      if (distance != null) {
        final distanceStr = (distance * 1000).toStringAsFixed(0);
        return '${validationResult['message']}\nAnda berada $distanceStr meter dari kantor.';
      }
      return validationResult['message'] ?? 'Lokasi tidak valid untuk absen';
    }
  }
}
