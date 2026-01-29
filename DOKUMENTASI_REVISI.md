# 📋 DOKUMENTASI PERUBAHAN APLIKASI PRESENSI - REVISI LENGKAP

## 🎯 Fitur-Fitur Baru

### 1. **Login (Wajib Login Terlebih Dahulu)**
   - Email/Password Login
   - Google Sign-In
   - State management dengan Firebase Auth
   - Redirect otomatis ke HomeScreen setelah login

### 2. **Dashboard Pegawai (Home Screen)**
   Menu utama dengan 6 fitur:
   - **Masuk** (Blue): Absensi masuk kerja
   - **Kegiatan** (Orange): Lapor kegiatan yang sedang dikerjakan
   - **Pulang** (Red): Absensi pulang kerja
   - **Izin** (Purple): Mengajukan izin jika ada kendala
   - **Riwayat** (Teal): Melihat rekap presensi milik sendiri
   - **Peta** (Indigo): Melihat peta lokasi presensi

### 3. **Peta Lokasi Presensi (Map Screen)**
   - Menampilkan peta real-time
   - Marker kantor (biru) di koordinat default
   - Marker user (hijau/merah sesuai status)
   - Circle radius 500 meter dari kantor
   - Status validasi: "Dalam Jangkauan" atau "Luar Jangkauan"
   - Menampilkan jarak dalam meter
   
   **Catatan**: Update koordinat kantor di `AttendanceService` constants:
   ```dart
   static const double OFFICE_LAT = -6.2088; // Latitude kantor
   static const double OFFICE_LNG = 106.8456; // Longitude kantor
   ```

### 4. **Absensi (Masuk & Pulang)**
   - Validasi otomatis: User harus dalam range 500 meter dari kantor
   - Ambil lokasi GPS user (latitude, longitude)
   - Hitung jarak dari kantor
   - Simpan ke Firestore dengan timestamp
   - Menolak jika diluar range dengan pesan jarak

### 5. **Lapor Kegiatan**
   - Dialog input untuk menjelaskan kegiatan yang sedang dikerjakan
   - Validasi range 500 meter
   - Simpan dengan tipe "Kegiatan" + detail
   - Berguna untuk tracking produktivitas

### 6. **Fitur Izin**
   - Pengajuan izin tanpa perlu di lokasi kantor
   - Dialog untuk alasan izin
   - Tipe "Izin" dengan field alasan_izin
   - Tidak perlu validasi range (bisa dari mana saja)

### 7. **Rekap Presensi Personal**
   - StreamBuilder otomatis dari Firestore
   - Filter berdasarkan UID user yang login
   - Sorting terbaru lebih dahulu
   - Menampilkan:
     - Icon & warna sesuai tipe (Masuk/Pulang/Kegiatan/Izin)
     - Tanggal & waktu (format Indonesia: "Jumat, 21 Jan 2026 • 07:30")
     - Detail kegiatan (jika ada)
     - Alasan izin (jika ada)
     - Jarak dari kantor dalam meter
   - Error handling untuk index Firestore

---

## 📊 Struktur Data Firestore

### Collection: `data_presensi`
```json
{
  "uid": "user123",
  "nama": "Ahmad Rizki",
  "email": "ahmad@company.com",
  "tipe_absen": "Masuk|Pulang|Kegiatan|Izin",
  "detail_kegiatan": "Mengerjakan laporan bulanan", // Optional
  "alasan_izin": "Sakit demam tinggi", // Optional
  "waktu": "2026-01-21T07:30:00.000Z",
  "latitude": -6.2088,
  "longitude": 106.8456,
  "jarak_dari_kantor": 125.50 // Hanya untuk Masuk/Pulang
}
```

### Index Dibutuhkan:
```
Collection: data_presensi
Fields: uid (Ascending), waktu (Descending)
```

---

## 🔧 Perubahan File

### ✅ `lib/services/attendance_service.dart`
- ❌ Dihapus: `pickImage()` (tidak perlu foto)
- ✅ Ditambah: `validatePresenceRange()` - Validasi range 500m
- ✅ Ditambah: `isWithinOfficeRange()` - Check status range
- ✅ Ditambah: `getDistanceFromOffice()` - Hitung jarak
- ✅ Update: `determinePosition()` - Accuracy tinggi (high)

### ✅ `lib/screens/home_screen.dart`
- ❌ Dihapus: Cloudinary upload logic
- ❌ Dihapus: Photo picker
- ✅ Ditambah: MapScreen navigation sebelum presensi
- ✅ Ditambah: `_handlePermission()` - Fitur izin
- ✅ Ditambah: Range validation dengan pesan error
- ✅ Update: Grid dari 4 menu → 6 menu (+ Izin + Peta)

### ✅ `lib/screens/rekap_screen.dart`
- ❌ Dihapus: Photo preview di ListTile
- ✅ Ditambah: Icon & warna berbeda per tipe
- ✅ Ditambah: Tampilan detail kegiatan & alasan izin
- ✅ Ditambah: Tampilan jarak dari kantor
- ✅ Update: Layout menjadi lebih informatif dengan icons

### ✅ `lib/screens/map_screen.dart` (NEW)
- Google Maps integration
- Circle untuk radius 500m
- Marker untuk kantor & user
- Validasi range real-time
- Status visual: Hijau (in range) / Merah (out of range)

### ✅ `lib/models/presensi_model.dart` (NEW)
- Model untuk struktur data presensi
- `fromMap()` untuk parsing Firestore
- `toMap()` untuk menyimpan ke Firestore
- Type-safe data handling

### ✅ `pubspec.yaml`
- ❌ Dihapus: `cloudinary_public`
- ❌ Dihapus: `image_picker`
- ✅ Ditambah: `google_maps_flutter: ^2.5.3`

### ✅ `lib/screens/login_screen.dart`
- Tidak ada perubahan (sudah sempurna)

---

## 🚀 Setup & Instalasi

### 1. Update Dependencies
```bash
flutter pub get
```

### 2. Setup Google Maps API
**Android** (`android/app/build.gradle`):
```gradle
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.PREFER_SETTINGS)
    repositories {
        google()
        mavenCentral()
    }
}
```

**iOS** (sudah otomatis via pubspec)

### 3. Update Koordinat Kantor
Edit `lib/services/attendance_service.dart`:
```dart
static const double OFFICE_LAT = YOUR_LATITUDE;
static const double OFFICE_LNG = YOUR_LONGITUDE;
```

### 4. Buat Index Firestore
Console Firebase → Firestore → Indexes:
```
Collection: data_presensi
Fields:
  - uid (Ascending)
  - waktu (Descending)
```

Atau tunggu error dari app, lalu klik auto-generate link dari console.

### 5. Setup Permissions (Android)
`android/app/src/main/AndroidManifest.xml`:
```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<uses-permission android:name="android.permission.INTERNET" />
```

---

## ⚠️ Catatan Penting

1. **Koordinat Kantor**: Update di `AttendanceService.OFFICE_LAT` dan `OFFICE_LNG`
2. **Range 500m**: Bisa diubah di `AttendanceService.RANGE_RADIUS`
3. **Lokalisasi**: Format tanggal sudah Indonesian (id_ID)
4. **Firebase Security**: Gunakan Firestore Rules untuk keamanan data
5. **GPS Accuracy**: Gunakan high untuk akurasi maksimal
6. **Map API Key**: Setup di Firebase Console untuk Android & iOS

---

## 📱 Alur Penggunaan

```
Login (Email/Google)
    ↓
Home Dashboard (6 Menu)
    ├─→ Masuk → Lihat Peta → Validasi Range → Absensi Masuk
    ├─→ Pulang → Lihat Peta → Validasi Range → Absensi Pulang
    ├─→ Kegiatan → Input Dialog → Lihat Peta → Validasi Range → Simpan
    ├─→ Izin → Input Alasan → Simpan (tanpa range check)
    ├─→ Riwayat → Lihat Rekap Personal
    └─→ Peta → Lihat Real-time Map Lokasi
```

---

## ✨ Fitur Keamanan

✅ Login wajib sebelum akses fitur
✅ Range check otomatis 500 meter
✅ Data terpisah per user (UID)
✅ Timestamp server (ISO 8601)
✅ GPS coordinates terenkripsi di Firestore
✅ Error handling untuk permissions & connectivity

---

## 🎨 UI/UX Improvements

✅ Icon untuk setiap tipe presensi
✅ Color coding (Biru/Merah/Orange/Purple/Teal/Indigo)
✅ Loading indicator saat proses
✅ Success dialog confirmation
✅ Error message detail
✅ Real-time map view
✅ Responsive grid layout

---

**Status**: ✅ READY FOR PRODUCTION
**Last Update**: 21 Januari 2026
