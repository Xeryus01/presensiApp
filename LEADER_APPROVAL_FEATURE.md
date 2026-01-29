# Fitur Approval Izin untuk Pimpinan

## Ringkasan Perubahan

Telah diimplementasikan fitur approval izin (cuti, sakit, dinas luar) dan recap pegawai untuk user dengan role **Pimpinan**.

## 1. Error yang Diperbaiki

### history_screen.dart
- **Error**: Method `build()` hilang - widget hanya memiliki `initState()` diikuti langsung `return` statement
- **Perbaikan**: 
  - Menambahkan method `build()` yang seharusnya
  - Menata ulang struktur widget dengan benar
  - Menambahkan inisialisasi user role dan stream untuk approval

## 2. Fitur Baru untuk Pimpinan

### A. Tab Approval Izin (Menggantikan Tab Izin untuk Pimpinan)
Ketika user login dengan role **Pimpinan**, tab "Izin" akan menampilkan:
- **Izin Menunggu Persetujuan** dari semua pegawai yang berada di kantor yang sama
- Setiap card menampilkan:
  - Nama pegawai yang mengajukan
  - Tipe izin (Cuti, Sakit, Dinas Luar)
  - Tanggal izin
  - Alasan izin
  - **Tombol Setujui dan Tolak**

### B. Tab Recap (Tab Keempat untuk Pimpinan)
Tab baru khusus pimpinan yang menampilkan ringkasan real-time:

#### Summary Statistics
- Total pegawai di kantor
- Jumlah pegawai yang sudah absen hari ini

#### Detail Pegawai
Untuk setiap pegawai di kantor yang sama, menampilkan:
- Nama dan email
- Status absensi hari ini (Hadir/Belum Absen)
- Jam masuk dan jam keluar
- Badge jumlah izin yang menunggu persetujuan

## 3. Database Methods Baru

### DatabaseService - Methods Approval
```dart
// Menyetujui izin
Future<void> approvePermission(String permissionDocId, String approvalNotes)

// Menolak izin
Future<void> rejectPermission(String permissionDocId, String rejectionReason)

// Stream izin yang menunggu persetujuan untuk pimpinan di office yang sama
Stream<List<QueryDocumentSnapshot>> getPendingPermissionsForApproval()
```

### DatabaseService - Methods Recap
```dart
// Get snapshot recap pegawai di office
Future<Map<String, dynamic>> getEmployeeRecapByOffice()

// Stream real-time recap pegawai
Stream<Map<String, dynamic>> getEmployeeRecapStreamByOffice()
```

## 4. Perubahan UI

### history_screen.dart Additions

#### Widget Baru
- `_buildPermissionItemWithApproval()` - Card izin dengan tombol approve/reject untuk pimpinan
- `_showApprovalDialog()` - Dialog untuk menyetujui izin dengan catatan opsional
- `_showRejectionDialog()` - Dialog untuk menolak izin dengan alasan wajib
- `_buildEmployeeRecap()` - Widget tab recap untuk menampilkan summary pegawai

#### Logika Role-Based
- Deteksi role user saat `initState`
- Jumlah tab dinamis: 3 untuk pegawai, 4 untuk pimpinan
- Tab "Izin" menampilkan approval untuk pimpinan, history untuk pegawai

## 5. Flow Approval

### Proses Approve Izin
1. Pimpinan membuka History Screen → Tab "Izin"
2. Melihat daftar izin menunggu persetujuan dari pegawainya
3. Klik tombol "Setujui"
4. Dialog muncul, pimpinan bisa menambahkan catatan (opsional)
5. Izin diupdate dengan status "Disetujui", waktu approval, dan nama pimpinan

### Proses Reject Izin
1. Pimpinan membuka History Screen → Tab "Izin"
2. Melihat daftar izin menunggu persetujuan dari pegawainya
3. Klik tombol "Tolak"
4. Dialog muncul, pimpinan wajib mengisi alasan penolakan
5. Izin diupdate dengan status "Ditolak", waktu rejection, dan alasan

### Proses Lihat Recap Pegawai
1. Pimpinan membuka History Screen → Tab "Recap"
2. Melihat summary: total pegawai dan yang sudah absen
3. Melihat detail setiap pegawai:
   - Status absensi hari ini
   - Jam masuk/keluar
   - Jumlah izin menunggu persetujuan (jika ada)

## 6. Firestore Collection Structure

### Permissions Collection - Update Fields
Ketika izin disetujui atau ditolak, ditambahkan:
```
{
  "uid": "pegawai_001",
  "type": "Cuti",
  "status": "Disetujui" | "Ditolak",
  "approved_by": "pimpinan_001",  // Added on approval
  "approved_at": Timestamp,        // Added on approval
  "approval_notes": "...",         // Added on approval
  "rejected_by": "pimpinan_001",  // Added on rejection
  "rejected_at": Timestamp,        // Added on rejection
  "rejection_reason": "...",       // Added on rejection
  "nama_pegawai": "Nama Pegawai"  // Added for display
}
```

## 7. Prerequisites

### User Role Setup
- User harus login sebagai **Pimpinan** untuk mengakses fitur approval dan recap
- User **Pimpinan** harus memiliki `office_id` yang sama dengan pegawainya

### Office Assignment
- Pegawai harus di-assign ke `office_id` yang sama dengan pimpinannnya
- Hanya pegawai dengan role "pegawai" yang ditampilkan dalam recap

## 8. Testing Checklist

- [ ] Login sebagai Pimpinan
- [ ] Tab "Izin" menampilkan izin menunggu dari pegawai kantor yang sama
- [ ] Klik "Setujui" → dialog muncul → approval berhasil
- [ ] Klik "Tolak" → dialog muncul → rejection berhasil
- [ ] Tab "Recap" menampilkan summary pegawai
- [ ] Summary menampilkan total pegawai dan yang sudah absen
- [ ] Detail pegawai menampilkan status dan jam absensi
- [ ] Badge izin menunggu tampil jika ada pending permissions
- [ ] Real-time update saat pegawai melakukan absensi

## 9. Future Enhancements

- [ ] Export recap data ke PDF
- [ ] Notifikasi ke pegawai saat izin disetujui/ditolak
- [ ] Filter tanggal untuk recap
- [ ] Dashboard dengan charts attendance
- [ ] Bulk approval untuk multiple izin
