/// Model untuk data attendance (absensi) yang disimpan di Firestore
class AttendanceRecord {
  final String? id; // Document ID
  final String uid; // Custom UID pegawai
  final String date; // Tanggal dalam format YYYY-MM-DD
  final String? checkIn; // Jam masuk dalam format HH:mm
  final String? checkOut; // Jam pulang dalam format HH:mm
  final String status; // 'Hadir', 'Terlambat', 'Sakit', etc
  final String? officeId; // ID kantor tempat pegawai di-assign
  
  // Lokasi saat check-in
  final Map<String, dynamic>? locationIn;
  
  // Lokasi saat check-out
  final Map<String, dynamic>? locationOut;
  
  // Metadata
  final DateTime? createdAt; // Timestamp pembuatan record

  AttendanceRecord({
    this.id,
    required this.uid,
    required this.date,
    this.checkIn,
    this.checkOut,
    required this.status,
    this.officeId,
    this.locationIn,
    this.locationOut,
    this.createdAt,
  });

  /// Konversi dari Firestore Map ke Model
  factory AttendanceRecord.fromMap(Map<String, dynamic> map, String id) {
    return AttendanceRecord(
      id: id,
      uid: map['uid'] ?? '',
      date: map['date'] ?? '',
      checkIn: map['check_in'],
      checkOut: map['check_out'],
      status: map['status'] ?? 'Hadir',
      officeId: map['office_id'],
      locationIn: map['location_in'] as Map<String, dynamic>?,
      locationOut: map['location_out'] as Map<String, dynamic>?,
      createdAt: map['created_at'] != null
          ? (map['created_at'] as dynamic).toDate()
          : null,
    );
  }

  /// Konversi dari Model ke Firestore Map
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'date': date,
      'check_in': checkIn,
      'check_out': checkOut,
      'status': status,
      'office_id': officeId,
      'location_in': locationIn,
      'location_out': locationOut,
      'created_at': createdAt,
    };
  }

  /// Helper: Dapatkan latitude lokasi masuk
  double? get checkInLatitude =>
      locationIn != null ? (locationIn!['latitude'] as num?)?.toDouble() : null;

  /// Helper: Dapatkan longitude lokasi masuk
  double? get checkInLongitude =>
      locationIn != null ? (locationIn!['longitude'] as num?)?.toDouble() : null;

  /// Helper: Dapatkan accuracy lokasi masuk (meter)
  double? get checkInAccuracy =>
      locationIn != null ? (locationIn!['accuracy'] as num?)?.toDouble() : null;

  /// Helper: Dapatkan latitude lokasi pulang
  double? get checkOutLatitude =>
      locationOut != null ? (locationOut!['latitude'] as num?)?.toDouble() : null;

  /// Helper: Dapatkan longitude lokasi pulang
  double? get checkOutLongitude =>
      locationOut != null ? (locationOut!['longitude'] as num?)?.toDouble() : null;

  /// Helper: Dapatkan accuracy lokasi pulang (meter)
  double? get checkOutAccuracy =>
      locationOut != null ? (locationOut!['accuracy'] as num?)?.toDouble() : null;

  /// Helper: Cek apakah sudah check-in
  bool get hasCheckedIn => checkIn != null && checkIn!.isNotEmpty;

  /// Helper: Cek apakah sudah check-out
  bool get hasCheckedOut => checkOut != null && checkOut!.isNotEmpty;

  /// Helper: Cek apakah record lengkap (check-in dan check-out)
  bool get isComplete => hasCheckedIn && hasCheckedOut;

  /// Helper: Dapatkan informasi lokasi masuk sebagai string
  String get checkInLocationInfo {
    if (locationIn == null) return 'Lokasi tidak tersimpan';
    final lat = checkInLatitude?.toStringAsFixed(6) ?? 'N/A';
    final lon = checkInLongitude?.toStringAsFixed(6) ?? 'N/A';
    final acc = checkInAccuracy?.toStringAsFixed(1) ?? 'N/A';
    return '$lat, $lon (Accuracy: $acc m)';
  }

  /// Helper: Dapatkan informasi lokasi pulang sebagai string
  String get checkOutLocationInfo {
    if (locationOut == null) return 'Lokasi tidak tersimpan';
    final lat = checkOutLatitude?.toStringAsFixed(6) ?? 'N/A';
    final lon = checkOutLongitude?.toStringAsFixed(6) ?? 'N/A';
    final acc = checkOutAccuracy?.toStringAsFixed(1) ?? 'N/A';
    return '$lat, $lon (Accuracy: $acc m)';
  }
}
