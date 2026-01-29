# Perubahan Database Service - UID Dynamic

## 📝 Summary Perubahan

Database Service sekarang menggunakan **UID dinamis dari user yang sedang login** (bukan hardcoded).

## ❌ Sebelumnya (Hardcoded)

```dart
class DatabaseService {
  final String uid = "pegawai_001"; // Hardcoded - sama untuk semua user
  
  Stream<List<QueryDocumentSnapshot>> getAttendanceHistory() {
    return attendanceCollection
        .where('uid', isEqualTo: uid) // Selalu filter "pegawai_001"
        .snapshots()
        ...
  }
}
```

**Masalah:**
- ❌ Semua user akan melihat data user "pegawai_001"
- ❌ History tidak ter-filter per user yang login
- ❌ Data tidak aman (cross-user visibility)

---

## ✅ Sekarang (Dynamic dari Firebase Auth)

```dart
import 'package:firebase_auth/firebase_auth.dart';

class DatabaseService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  // Getter untuk UID dari user yang sedang login
  String get uid {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User tidak login. UID tidak tersedia.');
    }
    return user.uid;
  }
  
  Stream<List<QueryDocumentSnapshot>> getAttendanceHistory() {
    return attendanceCollection
        .where('uid', isEqualTo: uid) // Filter dengan UID user yang login
        .snapshots()
        ...
  }
}
```

**Keuntungan:**
- ✅ Setiap user hanya bisa lihat data mereka sendiri
- ✅ Automatic filtering berdasarkan UID yang login
- ✅ Data aman & terisolasi per user
- ✅ Tidak perlu hardcode ulang untuk user baru

---

## 🔄 Cara Kerja

### **Flow Login**
```
1. User login dengan email & password
   ↓
2. Firebase Auth generate token & store currentUser
   ↓
3. DatabaseService.uid → mengambil UID dari _auth.currentUser
   ↓
4. Semua query (history, attendance, activity) auto-filter dengan UID user login
```

### **Contoh**
```dart
// User A login dengan UID: "user_A_123"
// getAttendanceHistory() → filter: uid == "user_A_123" ✅

// User B login dengan UID: "user_B_456"
// getAttendanceHistory() → filter: uid == "user_B_456" ✅
// User B tidak bisa lihat data User A ✅
```

---

## 📊 Query History yang Terfilter

Semua method di DatabaseService sekarang auto-filter dengan UID user login:

```dart
// 1. Attendance History
Stream<List<QueryDocumentSnapshot>> getAttendanceHistory() {
  return attendanceCollection
      .where('uid', isEqualTo: uid) // Auto-filter dengan login user
      .snapshots()
      ...
}

// 2. Activity History
Stream<List<QueryDocumentSnapshot>> getActivityHistory() {
  return activitiesCollection
      .where('uid', isEqualTo: uid) // Auto-filter dengan login user
      .snapshots()
      ...
}

// 3. Permission History
Stream<List<QueryDocumentSnapshot>> getPermissionHistory() {
  return permissionsCollection
      .where('uid', isEqualTo: uid) // Auto-filter dengan login user
      .snapshots()
      ...
}
```

---

## 🧪 Testing

### **Scenario 1: Cek History User A**
```
1. Login sebagai User A
2. Buka History Screen
3. Lihat Attendance, Activity, Permission
   → Hanya data User A yang muncul ✅

4. Logout
5. Login sebagai User B
6. Buka History Screen
   → Hanya data User B yang muncul ✅
   → Data User A tidak terlihat ✅
```

---

## ⚙️ Technical Details

### **Error Handling**
```dart
String get uid {
  final user = _auth.currentUser;
  if (user == null) {
    throw Exception('User tidak login. UID tidak tersedia.');
  }
  return user.uid;
}
```

Jika user mencoba akses database tanpa login → akan throw exception.

### **Dependency**
```dart
import 'package:firebase_auth/firebase_auth.dart';

final FirebaseAuth _auth = FirebaseAuth.instance;
```

Firebase Auth sudah tersedia di pubspec.yaml, jadi tidak perlu install tambahan.

---

## 📱 Impact pada Screens

### **History Screen** ✅
- Attendance Tab → hanya data user login
- Activity Tab → hanya data user login  
- Permission Tab → hanya data user login

### **Dashboard Screen** ✅
- Today attendance info → hanya user login
- Submit attendance → ke koleksi user login

### **Profile Screen** ✅
- Data sudah dari UserModel (sudah ter-filter)

---

## 🔐 Security

**Firestore Rules harus juga di-set untuk extra security:**

```json
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /attendance/{document=**} {
      allow read, write: if request.auth.uid == resource.data.uid;
    }
    match /activities/{document=**} {
      allow read, write: if request.auth.uid == resource.data.uid;
    }
    match /permissions/{document=**} {
      allow read, write: if request.auth.uid == resource.data.uid;
    }
  }
}
```

---

## ✅ Checklist

- [x] DatabaseService updated dengan Firebase Auth
- [x] UID sekarang dynamic dari currentUser
- [x] History auto-filter per user login
- [x] Semua methods sudah menggunakan getter uid
- [x] Error handling jika user tidak login

---

**Updated**: 24 Januari 2026
