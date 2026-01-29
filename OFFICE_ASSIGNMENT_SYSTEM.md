# Office Assignment System - Dokumentasi

## Overview

Sistem assignment kantor memungkinkan pegawai di-assign ke kantor tertentu dan hanya dapat melakukan absen (check-in/check-out) dalam radius kantor yang di-assign. Pegawai juga dapat dipindahkan ke kantor lain sesuai kebutuhan.

## Architecture

### 1. Data Model

#### UserModel (Updated)
```dart
class UserModel {
  final String uid;           // Custom UID (pegawai_001, admin_001, etc)
  final String nama;          // Nama pegawai
  final String email;         // Email
  final UserRole role;        // Role (pegawai, admin, ketua_tim)
  final String? fotoProfil;   // Foto profil (optional)
  final String? officeId;     // ID kantor yang di-assign (NEW)
  final DateTime createdAt;   // Tanggal dibuat
  final bool isActive;        // Status aktif
}
```

**Field Baru:**
- `office_id`: Referensi ke kantor di collection `offices`. Jika `null`, pegawai tidak di-assign ke kantor manapun.

#### Firestore Structure
```
users/{uid}
├── uid: "pegawai_001"
├── nama: "Budi Santoso"
├── email: "budi@company.com"
├── role: "pegawai"
├── office_id: "pusat_jakarta"  ← NEW: Kantor yang di-assign
├── foto_profil: "url..."
├── created_at: "2026-01-24T..."
└── is_active: true
```

### 2. Services

#### OfficeAssignmentService
File: `lib/services/office_assignment_service.dart`

**Method Utama:**

1. **assignPegawaiToOffice()**
   - Assign pegawai ke kantor
   - Hanya admin/ketua_tim yang bisa
   - Auto-create audit log
   ```dart
   bool success = await officeAssignmentService.assignPegawaiToOffice(
     pegawaiUid: 'pegawai_001',
     officeId: 'pusat_jakarta',
     currentUserRole: UserRole.admin,
   );
   ```

2. **transferPegawaiToOffice()**
   - Pindahkan pegawai ke kantor lain
   - Sama dengan assign tapi dengan context "transfer"
   ```dart
   bool success = await officeAssignmentService.transferPegawaiToOffice(
     pegawaiUid: 'pegawai_001',
     newOfficeId: 'cabang_bandung',
     currentUserRole: UserRole.admin,
   );
   ```

3. **removePegawaiFromOffice()**
   - Hapus assignment kantor (pegawai bebas kantor)
   - Office_id menjadi null
   ```dart
   bool success = await officeAssignmentService.removePegawaiFromOffice(
     pegawaiUid: 'pegawai_001',
     currentUserRole: UserRole.admin,
   );
   ```

4. **getPegawaiAssignedOffice()**
   - Ambil kantor yang di-assign ke pegawai
   ```dart
   OfficeModel? office = await officeAssignmentService
     .getPegawaiAssignedOffice('pegawai_001');
   ```

5. **getPegawaiByOffice()**
   - Ambil semua pegawai yang di-assign ke kantor tertentu
   ```dart
   List<UserModel> pegawai = await officeAssignmentService
     .getPegawaiByOffice('pusat_jakarta');
   ```

6. **getPegawaiByOfficeStream()**
   - Real-time stream pegawai per kantor
   ```dart
   Stream<List<UserModel>> pegawaiStream = officeAssignmentService
     .getPegawaiByOfficeStream('pusat_jakarta');
   ```

7. **getUnassignedPegawai()**
   - Ambil pegawai yang belum di-assign ke kantor manapun
   ```dart
   List<UserModel> unassigned = 
     await officeAssignmentService.getUnassignedPegawai();
   ```

8. **getUnassignedPegawaiStream()**
   - Real-time stream pegawai yang belum di-assign
   ```dart
   Stream<List<UserModel>> unassignedStream = 
     officeAssignmentService.getUnassignedPegawaiStream();
   ```

9. **validateAttendanceLocation()**
   - Validasi apakah pegawai bisa absen di lokasi ini
   - Returns detail lokasi, jarak, dll
   ```dart
   final result = await officeAssignmentService
     .validateAttendanceLocation(
       pegawaiUid: 'pegawai_001',
       userLatitude: -6.2087,
       userLongitude: 106.8270,
     );
   
   // Result structure:
   // {
   //   'isValid': true,
   //   'message': 'Pegawai berada di dalam radius kantor Pusat Jakarta',
   //   'assignedOffice': OfficeModel(...),
   //   'distance': 0.045  // dalam km
   // }
   ```

10. **getAssignmentHistory()**
    - Ambil history assignment pegawai (audit trail)
    ```dart
    List<Map> history = await officeAssignmentService
      .getAssignmentHistory('pegawai_001');
    ```

#### AttendanceValidationService
File: `lib/services/attendance_validation_service.dart`

**Method Utama:**

1. **validateAttendanceLocation()**
   - Validasi lokasi + cek GPS permission
   ```dart
   final result = await attendanceValidationService
     .validateAttendanceLocation(
       currentPosition: position,
       pegawaiUid: 'pegawai_001',
     );
   ```

2. **checkLocationPermission()**
   - Cek dan request GPS permission
   ```dart
   bool hasPermission = await attendanceValidationService
     .checkLocationPermission();
   ```

3. **getCurrentLocation()**
   - Ambil lokasi current dari GPS
   ```dart
   Position? location = await attendanceValidationService
     .getCurrentLocation();
   ```

4. **processCheckIn()**
   - Proses check-in dengan validasi lokasi otomatis
   - Tolak jika diluar radius kantor
   ```dart
   final result = await attendanceValidationService.processCheckIn(
     pegawaiUid: 'pegawai_001',
   );
   
   if (result['success']) {
     // Check-in berhasil
     print(result['message']);
   } else {
     // Check-in ditolak
     print(result['message']);
     print(result['validation']['message']);
   }
   ```

5. **processCheckOut()**
   - Proses check-out (validasi lebih relaxed)
   ```dart
   final result = await attendanceValidationService.processCheckOut(
     pegawaiUid: 'pegawai_001',
   );
   ```

6. **formatValidationMessage()**
   - Format pesan validasi untuk ditampilkan ke user
   ```dart
   String message = attendanceValidationService
     .formatValidationMessage(validationResult);
   ```

## Attendance Flow

### Sebelum (Tanpa Assignment)
```
User Open App
    ↓
Tap "Masuk" (Check-in)
    ↓
Record Attendance
    ↓
Show Success
```

### Sesudah (Dengan Assignment)
```
User Open App
    ↓
Tap "Masuk" (Check-in)
    ↓
Get Current Location (GPS)
    ↓
Get Assigned Office
    ↓
Calculate Distance
    ↓
Distance ≤ 100m? ──→ NO → Show Error "Anda diluar radius kantor (250m)"
    │
    YES
    ↓
Record Attendance with location + office_id
    ↓
Show Success
```

## Validation Rules

### Check-in Validation
- Pegawai HARUS dalam radius 100 meter (0.1 km) dari kantor yang di-assign
- Jika tidak di-assign kantor, bisa absen dimana saja
- Jika diluar radius, tampilkan jarak actual dan reject check-in

### Check-out Validation
- Lebih relaxed: pegawai bisa check-out dimana saja (warning only)
- Berguna untuk pegawai yang pergi lebih awal

## Use Cases

### Use Case 1: Admin Assign Pegawai ke Kantor
```dart
// Admin membuka management screen
// Pilih pegawai: "Budi Santoso" (pegawai_001)
// Pilih kantor: "Pusat Jakarta"
// Tap "Assign"

final success = await officeAssignmentService.assignPegawaiToOffice(
  pegawaiUid: 'pegawai_001',
  officeId: 'pusat_jakarta',
  currentUserRole: UserRole.admin,
);

if (success) {
  print('Budi Santoso berhasil di-assign ke Kantor Pusat Jakarta');
  // Refresh UI
}
```

### Use Case 2: Admin Transfer Pegawai ke Kantor Lain
```dart
// Admin melihat Budi masih di-assign Pusat Jakarta
// Ingin pindahkan ke Bandung karena transfer

final success = await officeAssignmentService.transferPegawaiToOffice(
  pegawaiUid: 'pegawai_001',
  newOfficeId: 'cabang_bandung',
  currentUserRole: UserRole.admin,
);

if (success) {
  print('Budi Santoso dipindahkan ke Kantor Bandung');
  // Auto-trigger notifikasi ke Budi
}
```

### Use Case 3: Pegawai Check-in di Kantor
```dart
// Pegawai buka app, tap "Masuk"
// App otomatis validasi

final result = await attendanceValidationService.processCheckIn(
  pegawaiUid: 'pegawai_001', // dari login session
);

if (result['success']) {
  // Tampilkan check-in success
  showDialog('Check-in Berhasil', result['message']);
} else {
  // Tampilkan error
  final validation = result['validation'];
  showDialog(
    'Check-in Gagal',
    '${validation['message']}\n\nAnda berada ${(validation['distance']*1000).toStringAsFixed(0)}m dari kantor',
  );
}
```

### Use Case 4: Pegawai Check-in Diluar Radius
```
Pegawai: "Saya di luar kantor, tapi mau check-in dari rumah"
Result: Check-in DITOLAK dengan pesan:
  "Pegawai berada di luar radius kantor. 
   Jarak: 15.32 km dari Kantor Pusat Jakarta"

KECUALI pegawai tidak di-assign kantor, maka bisa absen dimana saja.
```

### Use Case 5: Lihat Pegawai per Kantor
```dart
// Admin melihat daftar pegawai Pusat Jakarta
final pegawaiList = await officeAssignmentService
  .getPegawaiByOffice('pusat_jakarta');

// Output:
// [
//   UserModel(uid: 'pegawai_001', nama: 'Budi Santoso', officeId: 'pusat_jakarta'),
//   UserModel(uid: 'pegawai_003', nama: 'Siti Nurhaliza', officeId: 'pusat_jakarta'),
//   UserModel(uid: 'pegawai_005', nama: 'Ahmad Wijaya', officeId: 'pusat_jakarta'),
// ]
```

## Database Schema

### Collection: `users` (Updated)
```
users/{custom_uid}/
├── uid: string
├── nama: string
├── email: string
├── role: string
├── office_id: string (NEW) ← Reference ke offices collection
├── foto_profil: string (optional)
├── created_at: timestamp
└── is_active: boolean
```

### Collection: `offices` (Existing)
```
offices/{office_id}/
├── id: string
├── nama: string
├── alamat: string
├── latitude: number
├── longitude: number
├── no_telepon: string (optional)
├── email: string (optional)
└── is_active: boolean
```

### Collection: `office_assignment_logs` (NEW - Audit Trail)
```
office_assignment_logs/{auto_id}/
├── pegawai_uid: string
├── office_id: string (nullable jika action=REMOVE)
├── action: string ('ASSIGN', 'TRANSFER', 'REMOVE')
├── performed_by: string (role yang melakukan)
└── timestamp: string (ISO8601)
```

### Collection: `attendance` (Updated)
```
attendance/{custom_uid}_{date}/
├── uid: string
├── type: string ('masuk' | 'pulang')
├── timestamp: string
├── latitude: number
├── longitude: number
├── accuracy: number (meter)
├── office_id: string (NEW) ← Kantor di-assign saat attendance
└── date: string
```

## Security Rules (Firestore)

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Offices - semua authenticated user bisa baca
    match /offices/{office_id} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && 
                     (request.auth.token.admin == true || 
                      request.auth.token.role == 'ketua_tim');
    }

    // Office Assignment Logs - admin/ketua_tim bisa baca/tulis
    match /office_assignment_logs/{log_id} {
      allow read: if request.auth != null && 
                     (request.auth.token.admin == true || 
                      request.auth.token.role == 'ketua_tim');
      allow create: if request.auth != null && 
                       (request.auth.token.admin == true || 
                        request.auth.token.role == 'ketua_tim');
    }

    // Users - update office_id only for admin/ketua_tim
    match /users/{user_uid} {
      allow read: if request.auth != null;
      allow update: if request.auth.uid == user_uid ||
                       (request.auth.token.admin == true || 
                        request.auth.token.role == 'ketua_tim') &&
                       request.resource.data.diff(resource.data)
                         .affectedKeys()
                         .hasOnly(['office_id', 'nama', 'foto_profil']);
    }
  }
}
```

## Migration Untuk Existing Users

Untuk users yang sudah ada, tambahkan field `office_id: null` di dokumen mereka:

```dart
// Run once untuk migration
Future<void> migrateExistingUsers() {
  final batch = _firestore.batch();
  final users = await _firestore.collection('users').get();
  
  for (final doc in users.docs) {
    if (!doc.data().containsKey('office_id')) {
      batch.update(doc.reference, {'office_id': null});
    }
  }
  
  await batch.commit();
}
```

## Integrasi ke AbsenMapScreen

Update check-in logic di AbsenMapScreen untuk menggunakan AttendanceValidationService:

```dart
// Sebelum
await databaseService.recordAttendance({...});

// Sesudah
final result = await attendanceValidationService.processCheckIn(
  pegawaiUid: customUID,
);

if (result['success']) {
  showSnackBar('Check-in Berhasil');
} else {
  showSnackBar(result['message']);
}
```

## Testing Checklist

- [ ] Assign pegawai ke kantor
- [ ] Pegawai check-in dalam radius → Success
- [ ] Pegawai check-in diluar radius → Reject dengan pesan jarak
- [ ] Pegawai tidak di-assign → Check-in dimana saja
- [ ] Transfer pegawai ke kantor lain
- [ ] Remove assignment (pegawai bebas kantor)
- [ ] Lihat pegawai per kantor
- [ ] Audit trail recording
- [ ] Radius calculation akurat
