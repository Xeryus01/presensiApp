# Struktur Office Management System

## Firestore Collection: `offices`

### Document ID Format
Gunakan ID unik berupa string, contoh: `pusat_jakarta`, `cabang_bandung`, dll

### Field Structure

```
offices/
├── pusat_jakarta/
│   ├── id: string (required)
│   ├── nama: string (required) - Nama kantor
│   ├── alamat: string (required) - Alamat lengkap kantor
│   ├── latitude: number (required) - Koordinat latitude
│   ├── longitude: number (required) - Koordinat longitude
│   ├── no_telepon: string (optional) - Nomor telepon kantor
│   ├── email: string (optional) - Email kantor
│   └── is_active: boolean (required, default: true) - Status aktif kantor
│
├── cabang_bandung/
│   └── ... (struktur sama)
│
├── cabang_surabaya/
│   └── ... (struktur sama)
│
├── cabang_medan/
│   └── ... (struktur sama)
│
├── cabang_bali/
│   └── ... (struktur sama)
│
└── lokasi_saya/
    └── ... (struktur sama)
```

## Dummy Data (6 Lokasi)

### 1. Kantor Pusat Jakarta
```json
{
  "id": "pusat_jakarta",
  "nama": "Kantor Pusat Jakarta",
  "alamat": "Jl. Sudirman No. 1, Jakarta Selatan, DKI Jakarta 12190",
  "latitude": -6.2087,
  "longitude": 106.8270,
  "no_telepon": "(021) 2500-0000",
  "email": "pusat@company.com",
  "is_active": true
}
```

### 2. Kantor Cabang Bandung
```json
{
  "id": "cabang_bandung",
  "nama": "Kantor Cabang Bandung",
  "alamat": "Jl. Ahmad Yani No. 50, Bandung, Jawa Barat 40173",
  "latitude": -6.9271,
  "longitude": 107.6411,
  "no_telepon": "(022) 7203-001",
  "email": "bandung@company.com",
  "is_active": true
}
```

### 3. Kantor Cabang Surabaya
```json
{
  "id": "cabang_surabaya",
  "nama": "Kantor Cabang Surabaya",
  "alamat": "Jl. Pemuda No. 27, Surabaya, Jawa Timur 60271",
  "latitude": -7.2506,
  "longitude": 112.7508,
  "no_telepon": "(031) 5345-001",
  "email": "surabaya@company.com",
  "is_active": true
}
```

### 4. Kantor Cabang Medan
```json
{
  "id": "cabang_medan",
  "nama": "Kantor Cabang Medan",
  "alamat": "Jl. Gatot Subroto No. 100, Medan, Sumatera Utara 20122",
  "latitude": 3.1955,
  "longitude": 101.6964,
  "no_telepon": "(061) 4515-001",
  "email": "medan@company.com",
  "is_active": true
}
```

### 5. Kantor Cabang Bali
```json
{
  "id": "cabang_bali",
  "nama": "Kantor Cabang Bali",
  "alamat": "Jl. Raya Ubud No. 10, Ubud, Bali 80571",
  "latitude": -8.5069,
  "longitude": 115.2625,
  "no_telepon": "(0361) 973-001",
  "email": "bali@company.com",
  "is_active": true
}
```

### 6. Kantor Makassar (LOKASI SAYA)
```json
{
  "id": "lokasi_saya",
  "nama": "Kantor Makassar (Lokasi Saya)",
  "alamat": "Jl. Penghibur No. 45, Makassar, Sulawesi Selatan 90111",
  "latitude": -8.6705,
  "longitude": 115.2126,
  "no_telepon": "(0411) 856-001",
  "email": "makassar@company.com",
  "is_active": true
}
```

## Fitur OfficeService

### 1. **getAllOffices()** - Ambil semua kantor
```dart
List<OfficeModel> offices = await officeService.getAllOffices();
```

### 2. **getAllOfficesStream()** - Real-time streaming
```dart
Stream<List<OfficeModel>> officesStream = officeService.getAllOfficesStream();
```

### 3. **getOfficeById(id)** - Ambil kantor spesifik
```dart
OfficeModel? office = await officeService.getOfficeById('pusat_jakarta');
```

### 4. **addOffice(office)** - Tambah kantor baru
```dart
bool success = await officeService.addOffice(officeModel);
```

### 5. **updateOffice(id, office)** - Update kantor
```dart
bool success = await officeService.updateOffice('pusat_jakarta', updatedOffice);
```

### 6. **deleteOffice(id)** - Hapus kantor (soft delete)
```dart
bool success = await officeService.deleteOffice('pusat_jakarta');
```

### 7. **calculateDistance(lat1, lon1, lat2, lon2)** - Hitung jarak
```dart
double distance = officeService.calculateDistance(
  userLat, userLon, 
  officeLat, officeLon
); // hasil dalam km
```

### 8. **findNearestOffice(userLat, userLon)** - Cari kantor terdekat
```dart
OfficeModel? nearest = await officeService.findNearestOffice(
  userLat, userLon
);
```

### 9. **findOfficesInRadius(userLat, userLon, radiusKm)** - Cari kantor dalam radius
```dart
List<OfficeModel> officesInRadius = 
  await officeService.findOfficesInRadius(
    userLat, userLon, 
    100  // radius 100 km
  );
```

### 10. **initializeDummyOffices()** - Initialize dummy data
```dart
await officeService.initializeDummyOffices();
```

## Firestore Security Rules

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Offices collection - Semua pengguna bisa baca, hanya admin bisa tulis
    match /offices/{document=**} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && request.auth.token.admin == true;
    }
  }
}
```

## Integrasi dengan Attendance

Untuk check-in/check-out, sebelum menerima attendance:
1. Ambil lokasi pengguna (latitude, longitude)
2. Cari kantor dalam radius 100 meter (0.1 km)
3. Jika dalam radius kantor, terima check-in
4. Simpan office_id atau office_name di attendance record

```dart
// Contoh di attendance service
List<OfficeModel> validOffices = await officeService.findOfficesInRadius(
  userLat, 
  userLon, 
  0.1  // 100 meter
);

if (validOffices.isNotEmpty) {
  // Terima check-in
  // Simpan office_id: validOffices.first.id
}
```

## Notes

- Koordinat menggunakan format decimal degrees
- Longitude positif = Barat, negatif = Timur (Indonesia)
- Latitude positif = Utara, negatif = Selatan (Indonesia)
- Jarak dihitung menggunakan Haversine formula (akurat untuk jarak geografis)
- Soft delete menggunakan is_active flag (data tetap tersimpan untuk audit trail)
