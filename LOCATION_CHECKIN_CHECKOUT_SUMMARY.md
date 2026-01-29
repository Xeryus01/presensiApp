# 📍 Ringkasan Cepat: Location Check-In & Check-Out

## ✅ Selesai Diimplementasikan

Lokasi GPS sekarang disimpan terpisah untuk dua event:

### 1️⃣ Location Check-In (Lokasi Masuk)
```
Saat User Tap "MASUK SEKARANG"
    ↓
Ambil GPS: latitude, longitude, accuracy
    ↓
Simpan di: location_in {
  "latitude": -6.2088,
  "longitude": 106.8456,
  "accuracy": 8.5
}
```

### 2️⃣ Location Check-Out (Lokasi Pulang)
```
Saat User Tap "PULANG SEKARANG"
    ↓
Ambil GPS: latitude, longitude, accuracy
    ↓
Simpan di: location_out {
  "latitude": -6.2089,
  "longitude": 106.8457,
  "accuracy": 9.2
}
```

---

## 🗄️ Database Schema Baru

**Sebelum:**
```
attendance/{uid}_{date}/
├── check_in: "08:15"
├── check_out: "17:30"
├── latitude: -6.2088        ← Bingung: untuk check-in atau check-out?
├── longitude: 106.8456
└── accuracy: 8.5
```

**Sesudah:**
```
attendance/{uid}_{date}/
├── check_in: "08:15"
├── location_in: {           ← Jelas: lokasi saat check-in
│   ├── latitude: -6.2088
│   ├── longitude: 106.8456
│   └── accuracy: 8.5
├── check_out: "17:30"
└── location_out: {          ← Jelas: lokasi saat check-out
    ├── latitude: -6.2089
    ├── longitude: 106.8457
    └── accuracy: 9.2
```

---

## 📝 File yang Diubah

| File | Perubahan |
|------|-----------|
| `lib/services/database_service.dart` | Method `recordAttendance()` - Pisahkan location_in & location_out |
| `lib/models/attendance_record_model.dart` | **BARU** - Model lengkap dengan helpers |
| `lib/services/attendance_validation_service.dart` | Sudah send location data ✓ |

---

## 🚀 Fitur Baru Dengan Model

```dart
// Parse data dari Firestore
final record = AttendanceRecord.fromMap(data, docId);

// Akses location data dengan mudah
print(record.checkInLatitude);        // -6.2088
print(record.checkInLongitude);       // 106.8456
print(record.checkInAccuracy);        // 8.5

// Helper methods
if (record.hasCheckedIn) { }          // Sudah check-in?
if (record.isComplete) { }            // Lengkap (masuk + pulang)?

// Info text siap pakai
print(record.checkInLocationInfo);
// Output: -6.208800, 106.845600 (Accuracy: 8.5 m)
```

---

## 🎯 Manfaat

✅ **Audit Trail yang Lebih Baik**
- Tahu lokasi saat masuk dan pulang

✅ **Verifikasi Lokasi**
- Admin bisa cek: apakah pegawai masuk dari kantor?
- Admin bisa cek: apakah pegawai pulang dari kantor?

✅ **Deteksi Anomali**
- Jika lokasi masuk ≠ lokasi pulang → potential fraud
- Jika accuracy buruk → potential mock location

✅ **Better Analytics**
- Hitung jarak antara lokasi masuk dan pulang
- Report kehadiran dengan detail GPS

---

## 📊 Data Flow

```
┌─────────────────────────────────────────┐
│ absen_map_screen.dart (UI)              │
│ - Get GPS Position                      │
│ - Validate Mock Location                │
│ - Call _submitAttendance()              │
└────────────────┬────────────────────────┘
                 │
                 ↓
┌─────────────────────────────────────────┐
│ attendance_validation_service.dart      │
│ - processCheckIn()                      │
│ - processCheckOut()                     │
│ - Prepare attendanceData dengan lat/lon │
└────────────────┬────────────────────────┘
                 │
                 ↓
┌─────────────────────────────────────────┐
│ database_service.dart                   │
│ - recordAttendance(attendanceData)      │
│ - BARU: Pisahkan ke location_in/out     │
└────────────────┬────────────────────────┘
                 │
                 ↓
┌─────────────────────────────────────────┐
│ Firestore Collection: attendance        │
│ Document: {uid}_{date}                  │
│ ├── location_in { lat, lon, acc }       │
│ └── location_out { lat, lon, acc }      │
└─────────────────────────────────────────┘
```

---

## 💾 Firestore Structure

Setiap dokumen attendance sekarang berisi:

```json
{
  "uid": "PEG001",
  "date": "2025-01-24",
  "status": "Hadir",
  "office_id": "kantor_pusat",
  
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
  
  "created_at": "2025-01-24T08:15:30Z"
}
```

---

## 🔍 Contoh Query

### Ambil attendance dengan lokasi:
```dart
final doc = await firestore
  .collection('attendance')
  .doc('PEG001_2025-01-24')
  .get();

final record = AttendanceRecord.fromMap(doc.data()!, doc.id);

// Akses lokasi
double? latMasuk = record.checkInLatitude;
double? lonPulang = record.checkOutLongitude;
double? accuracyMasuk = record.checkInAccuracy;
```

### Cari anomali (lokasi masuk ≠ pulang):
```dart
final docs = await firestore
  .collection('attendance')
  .where('date', isEqualTo: '2025-01-24')
  .get();

for (var doc in docs.docs) {
  final record = AttendanceRecord.fromMap(doc.data(), doc.id);
  
  final distance = Geolocator.distanceBetween(
    record.checkInLatitude!,
    record.checkInLongitude!,
    record.checkOutLatitude!,
    record.checkOutLongitude!,
  );
  
  if (distance > 500) {
    print('⚠️ ${record.uid}: lokasi berbeda - ${distance.toStringAsFixed(0)}m');
  }
}
```

---

## 📌 Penting

✨ **Semuanya sudah otomatis disimpan!**
- Tidak perlu setting tambahan
- Tidak perlu konfigurasi di Firebase
- Location disimpan setiap kali user absen

🔐 **Location sudah di-validate**
- Deteksi mock location sebelum simpan
- Cek accuracy GPS
- Cek radius kantor

📱 **Model `AttendanceRecord` tersedia**
- Import: `import '../models/attendance_record_model.dart';`
- Helper methods untuk akses data
- Siap untuk history & analytics

---

## 🎉 Result

Sekarang admin dapat:
1. ✅ Lihat lokasi check-in pegawai
2. ✅ Lihat lokasi check-out pegawai  
3. ✅ Verifikasi: apakah dari kantor?
4. ✅ Deteksi: lokasi masuk & pulang sama atau beda?
5. ✅ Audit: track semua GPS coordinates untuk security

---

Dokumentasi lengkap: [LOCATION_CHECKIN_CHECKOUT.md](LOCATION_CHECKIN_CHECKOUT.md)
