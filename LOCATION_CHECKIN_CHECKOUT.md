# 📍 Dokumentasi Location Check-In & Check-Out

## Ringkasan
Aplikasi presensi sekarang menyimpan lokasi GPS untuk kedua event absensi:
- ✅ **Location Check-In** - Lokasi saat pegawai masuk kantor
- ✅ **Location Check-Out** - Lokasi saat pegawai pulang kantor

Kedua lokasi disimpan terpisah di database untuk audit trail dan verifikasi lokasi.

---

## 📊 Struktur Data Firestore

### Collection: `attendance`

Setiap dokumen attendance sekarang memiliki struktur:

```
attendance/{custom_uid}_{YYYY-MM-DD}/
├── uid: string                      (Custom UID pegawai)
├── date: string                     (YYYY-MM-DD)
├── status: string                   ('Hadir', 'Terlambat', etc)
├── office_id: string                (ID kantor yang di-assign)
│
├── check_in: string                 (HH:mm - Jam masuk)
├── location_in: object              (Lokasi saat check-in)
│   ├── latitude: number             (Latitude dalam decimal)
│   ├── longitude: number            (Longitude dalam decimal)
│   └── accuracy: number             (Accuracy dalam meter)
│
├── check_out: string                (HH:mm - Jam pulang)
├── location_out: object             (Lokasi saat check-out)
│   ├── latitude: number             (Latitude dalam decimal)
│   ├── longitude: number            (Longitude dalam decimal)
│   └── accuracy: number             (Accuracy dalam meter)
│
└── created_at: timestamp            (Timestamp pembuatan record)
```

### Contoh Data Real

```json
{
  "uid": "PEG001",
  "date": "2025-01-24",
  "status": "Hadir",
  "office_id": "kantor_pusat_jakarta",
  "check_in": "08:15",
  "location_in": {
    "latitude": -6.2088,
    "longitude": 106.8456,
    "accuracy": 8.5
  },
  "check_out": "17:30",
  "location_out": {
    "latitude": -6.2089,
    "longitude": 106.8457,
    "accuracy": 9.2
  },
  "created_at": "2025-01-24T08:15:30.000Z"
}
```

---

## 🔄 Proses Penyimpanan Location

### Saat Check-In

```
User Tap "MASUK SEKARANG"
    ↓
Ambil GPS Location (Position)
    ├── latitude
    ├── longitude
    └── accuracy
    ↓
Validasi Location (Mock Location Check)
    ↓
Simpan ke Firestore:
{
  "check_in": "08:15",
  "location_in": {
    "latitude": -6.2088,
    "longitude": 106.8456,
    "accuracy": 8.5
  },
  "status": "Hadir"
}
```

### Saat Check-Out

```
User Tap "PULANG SEKARANG"
    ↓
Ambil GPS Location (Position)
    ├── latitude
    ├── longitude
    └── accuracy
    ↓
Simpan ke Firestore (MERGE):
{
  "check_out": "17:30",
  "location_out": {
    "latitude": -6.2089,
    "longitude": 106.8457,
    "accuracy": 9.2
  }
}
```

---

## 📱 Model & Usage

### AttendanceRecord Model
File: `lib/models/attendance_record_model.dart`

```dart
class AttendanceRecord {
  final String? id;
  final String uid;
  final String date;
  final String? checkIn;
  final String? checkOut;
  final String status;
  final String? officeId;
  final Map<String, dynamic>? locationIn;
  final Map<String, dynamic>? locationOut;
  final DateTime? createdAt;
  
  // Helpers untuk akses location data
  double? get checkInLatitude
  double? get checkInLongitude
  double? get checkInAccuracy
  double? get checkOutLatitude
  double? get checkOutLongitude
  double? get checkOutAccuracy
  
  // Helpers untuk status
  bool get hasCheckedIn
  bool get hasCheckedOut
  bool get isComplete
  
  // Helpers untuk info text
  String get checkInLocationInfo
  String get checkOutLocationInfo
}
```

### Penggunaan di Code

```dart
// Parse dari Firestore
final doc = await firestore.collection('attendance').doc(docId).get();
final attendance = AttendanceRecord.fromMap(doc.data()!, doc.id);

// Akses data lokasi
print('Check-in: ${attendance.checkIn}');
print('Latitude: ${attendance.checkInLatitude}');
print('Accuracy: ${attendance.checkInAccuracy}m');

// Cek status
if (attendance.hasCheckedIn) {
  print('Sudah check-in');
}

if (attendance.isComplete) {
  print('Lengkap (check-in dan check-out)');
}

// Info text
print(attendance.checkInLocationInfo);
// Output: -6.208800, 106.845600 (Accuracy: 8.5 m)
```

---

## 🔐 Data Integrity

### Validasi Saat Penyimpanan

1. **Accuracy Check**
   - Akurasi < 1 meter → Flag sebagai suspicious
   - Akurasi > 1000 meter → Flag sebagai suspicious
   - Normal range: 5-20 meter

2. **Mock Location Detection**
   - Cek sebelum menyimpan location
   - Jika terdeteksi mock → Block absensi

3. **Location Verification**
   - Cek lokasi dalam radius kantor (check-in)
   - Check-out lebih relaxed (warning only)

### Audit Trail

Dengan menyimpan dua lokasi terpisah, admin dapat:
- ✅ Verifikasi pegawai masuk dari kantor
- ✅ Verifikasi pegawai keluar dari kantor
- ✅ Deteksi anomali (lokasi masuk ≠ lokasi pulang)
- ✅ Generate report kehadiran dengan detail lokasi

---

## 📈 Analytics & Reporting

### Query Examples

**1. Ambil attendance dengan location info**
```dart
final attendance = await FirebaseFirestore.instance
  .collection('attendance')
  .where('uid', isEqualTo: 'PEG001')
  .where('date', isGreaterThanOrEqualTo: '2025-01-01')
  .orderBy('date', descending: true)
  .get();

for (var doc in attendance.docs) {
  final record = AttendanceRecord.fromMap(doc.data(), doc.id);
  print('${record.date}: ${record.checkIn} at ${record.checkInLocationInfo}');
}
```

**2. Deteksi pegawai yang check-in dan check-out di lokasi berbeda**
```dart
final docs = await FirebaseFirestore.instance
  .collection('attendance')
  .where('date', isEqualTo: '2025-01-24')
  .get();

for (var doc in docs.docs) {
  final record = AttendanceRecord.fromMap(doc.data(), doc.id);
  
  // Hitung jarak antara lokasi masuk dan pulang
  final distance = Geolocator.distanceBetween(
    record.checkInLatitude!,
    record.checkInLongitude!,
    record.checkOutLatitude!,
    record.checkOutLongitude!,
  );
  
  if (distance > 500) {
    print('${record.uid}: Lokasi berbeda - Jarak ${distance.toStringAsFixed(0)}m');
  }
}
```

**3. Report akurasi GPS**
```dart
final docs = await FirebaseFirestore.instance
  .collection('attendance')
  .where('date', isEqualTo: '2025-01-24')
  .get();

for (var doc in docs.docs) {
  final record = AttendanceRecord.fromMap(doc.data(), doc.id);
  print('${record.uid}');
  print('  Check-in accuracy: ${record.checkInAccuracy}m');
  print('  Check-out accuracy: ${record.checkOutAccuracy}m');
}
```

---

## 📋 Perubahan Technical

### File yang Diubah

1. **`lib/services/database_service.dart`**
   - Method `recordAttendance()` di-update
   - Memisahkan `location_in` dan `location_out`
   - Struktur data lebih clean

2. **File Baru: `lib/models/attendance_record_model.dart`**
   - Model lengkap untuk attendance record
   - Helper methods untuk akses location data
   - Conversion from/to Firestore

### Backward Compatibility

⚠️ **PENTING**: Data lama yang menggunakan field `latitude`, `longitude`, `accuracy` harus di-migrate ke struktur baru.

**Migration Script** (Optional):
```dart
// Jalankan sekali untuk migrate data lama
Future<void> migrateOldAttendanceData() async {
  final batch = FirebaseFirestore.instance.batch();
  
  final docs = await FirebaseFirestore.instance
    .collection('attendance')
    .get();
  
  for (var doc in docs.docs) {
    final data = doc.data();
    if (data['latitude'] != null && data['location_in'] == null) {
      // Data lama - migrate
      batch.update(doc.reference, {
        'location_in': {
          'latitude': data['latitude'],
          'longitude': data['longitude'],
          'accuracy': data['accuracy'],
        },
        'latitude': FieldValue.delete(),
        'longitude': FieldValue.delete(),
        'accuracy': FieldValue.delete(),
      });
    }
  }
  
  await batch.commit();
}
```

---

## ✅ Checklist Implementasi

- [x] Ubah `recordAttendance()` di `database_service.dart`
- [x] Buat `AttendanceRecord` model
- [x] Terima location dari `attendance_validation_service.dart`
- [x] Simpan `location_in` untuk check-in
- [x] Simpan `location_out` untuk check-out
- [ ] Update UI untuk tampilkan location di history (future)
- [ ] Buat analytics page untuk lihat location data (future)
- [ ] Implement migration untuk data lama (if needed)

---

## 🎯 Contoh Use Case

### Admin Ingin Verifikasi Kehadiran Pegawai

```
Admin buka: History → Attendance Detail
    ↓
Lihat:
  - Jam Masuk: 08:15 at -6.2088, 106.8456 (Accuracy: 8.5m)
  - Jam Pulang: 17:30 at -6.2089, 106.8457 (Accuracy: 9.2m)
    ↓
Admin bisa:
  1. Verifikasi: Pegawai masuk dari kantor ✓
  2. Verifikasi: Pegawai pulang dari kantor ✓
  3. Deteksi: Tidak ada anomali lokasi ✓
```

---

## 🔗 Related Documentation

- [ANTI_MOCK_LOCATION.md](ANTI_MOCK_LOCATION.md) - Deteksi lokasi palsu
- [OFFICE_ASSIGNMENT_SYSTEM.md](OFFICE_ASSIGNMENT_SYSTEM.md) - Sistem assignment kantor
- [DOKUMENTASI_REVISI.md](DOKUMENTASI_REVISI.md) - Perubahan umum aplikasi
