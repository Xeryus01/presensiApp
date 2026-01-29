# Custom UID System - Role_Number Format

## 📝 Overview

Sistem UID baru menggunakan format **`role_number`** dengan increment otomatis:
- `pegawai_001`, `pegawai_002`, `pegawai_003`, ...
- `admin_001`, `admin_002`, `admin_003`, ...
- `ketua_tim_001`, `ketua_tim_002`, `ketua_tim_003`, ...

---

## 🔄 Cara Kerja

### **1. Generate Custom UID**

```dart
Future<String> generateCustomUID(UserRole role) async {
  // 1. Akses counter di Firestore
  // 2. Increment counter per role
  // 3. Format: role_value + number dengan padding 3 digit
  // Return: "pegawai_001", "admin_002", dst
}
```

**Firestore Structure:**
```
firestore
└── counters/
    ├── pegawai_counter → {value: 42}
    ├── admin_counter → {value: 15}
    └── ketua_tim_counter → {value: 8}
```

### **2. Registrasi User Baru**

```
1. User input email, password, nama, role
   ↓
2. Firebase Auth create user (generate Firebase UID: abc123xyz)
   ↓
3. AuthService.generateCustomUID(role)
   → Ambil counter pegawai = 42
   → Increment ke 43
   → Generate UID: "pegawai_043"
   ↓
4. Simpan ke Firestore:
   - users/{pegawai_043} → User data
   - auth_mapping/{abc123xyz} → {custom_uid: "pegawai_043"}
   ↓
5. Return UserModel dengan uid="pegawai_043"
```

### **3. Login User**

```
1. User login dengan email & password
   ↓
2. Firebase Auth authenticate (dapat Firebase UID: abc123xyz)
   ↓
3. Cek auth_mapping/{abc123xyz}
   ↓
4. Dapat custom_uid dari mapping
   ↓
5. Load user dari users/{custom_uid}
   ↓
6. Verifikasi role match dengan selectedRole
   ↓
7. Return UserModel dengan uid="pegawai_043"
```

---

## 📊 Firestore Collections

### **1. users/** (User Data)
```json
{
  "pegawai_001": {
    "uid": "pegawai_001",
    "nama": "Budi Santoso",
    "email": "budi@example.com",
    "role": "pegawai",
    "foto_profil": "https://...",
    "created_at": "2026-01-24T10:30:00Z",
    "is_active": true
  },
  "admin_001": {
    "uid": "admin_001",
    "nama": "Rini Wijaya",
    "email": "rini@example.com",
    "role": "admin",
    ...
  }
}
```

### **2. auth_mapping/** (Firebase UID to Custom UID)
```json
{
  "firebase_uid_abc123xyz": {
    "custom_uid": "pegawai_001",
    "email": "budi@example.com",
    "created_at": "2026-01-24T10:30:00Z"
  },
  "firebase_uid_def456uvw": {
    "custom_uid": "admin_001",
    "email": "rini@example.com",
    "created_at": "2026-01-24T10:35:00Z"
  }
}
```

### **3. counters/** (Role Counters)
```json
{
  "pegawai_counter": {
    "value": 42
  },
  "admin_counter": {
    "value": 15
  },
  "ketua_tim_counter": {
    "value": 8
  }
}
```

---

## 🔐 Security Rules

```json
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users collection
    match /users/{document=**} {
      allow read, write: if request.auth.uid == resource.data.uid;
    }
    
    // Auth mapping (Firebase UID to Custom UID)
    match /auth_mapping/{firebaseUid} {
      allow read: if request.auth.uid == firebaseUid;
      allow write: if request.auth.uid == firebaseUid;
    }
    
    // Counters (admin only)
    match /counters/{document=**} {
      allow read: if request.auth != null;
      allow write: if false; // Hanya backend/Cloud Functions yang bisa update
    }
  }
}
```

---

## 🧪 Testing Scenarios

### **Scenario 1: Registrasi Pegawai Pertama**
```
Email: budi@example.com
Password: password123
Nama: Budi Santoso
Role: Pegawai

Expected:
- Counter pegawai_counter: 1
- Custom UID: pegawai_001
- Firestore users/pegawai_001 ✅
- Firestore auth_mapping/{firebase_uid} ✅
```

### **Scenario 2: Registrasi Admin**
```
Email: rini@example.com
Password: password123
Nama: Rini Wijaya
Role: Admin

Expected:
- Counter admin_counter: 1
- Custom UID: admin_001
- Firestore users/admin_001 ✅
- Firestore auth_mapping/{firebase_uid} ✅
```

### **Scenario 3: Registrasi Pegawai Kedua**
```
Email: ani@example.com
Password: password123
Nama: Ani Suryati
Role: Pegawai

Expected:
- Counter pegawai_counter: 2 (increment dari 1)
- Custom UID: pegawai_002
- Firestore users/pegawai_002 ✅
```

### **Scenario 4: Login dengan Pegawai**
```
Email: budi@example.com
Password: password123
Role: Pegawai

Flow:
1. Firebase Auth authenticate → Firebase UID: abc123xyz
2. Cek auth_mapping/abc123xyz → custom_uid: "pegawai_001"
3. Load users/pegawai_001 ✅
4. Verifikasi role: pegawai == pegawai ✅
5. Login success, UID: "pegawai_001" ✅
```

---

## 📱 Impact pada Code

### **Dashboard & History**
```dart
// Sebelum: hardcoded uid = "pegawai_001"
// Sekarang: uid = dari custom_uid mapping

final uid = "pegawai_001"; // atau login user lain

// Query auto-filter dengan UID user yang login
.where('uid', isEqualTo: uid)
```

### **Profile Screen**
```dart
// Tampil uid dari UserModel
Text("UID: pegawai_001") // dari custom UID
```

### **Database Service**
```dart
// Tetap sama, menggunakan uid dari currentUser
String get uid {
  final user = _auth.currentUser;
  // Ambil dari users/{custom_uid}
  return customUID;
}
```

---

## ⚡ Keuntungan

✅ **User-Friendly** - UID mudah dibaca dan dikenali  
✅ **Terorganisir** - Grouped by role  
✅ **Sequential** - Mudah tracking jumlah user per role  
✅ **Scalable** - Increment otomatis, tidak ada duplicate  
✅ **Secure** - Firebase UID tersimpan di auth_mapping, custom UID public-readable  

---

## 🐛 Edge Cases

### **Jika Counter Kosong**
```dart
if (counterSnap.exists) {
  nextNumber = (counterSnap.data()?['value'] ?? 0) + 1;
} else {
  nextNumber = 1; // Start dari 1
}
```

### **Jika Transaction Gagal**
```dart
try {
  // transaction
} catch (e) {
  throw Exception('Gagal generate UID: $e');
}
```

### **Jika User Login Ulang**
```dart
// Cek auth_mapping dulu
if (mappingDoc.exists) {
  customUID = mappingDoc['custom_uid'];
} else {
  // Generate baru jika tidak ada mapping
  customUID = await generateCustomUID(role);
}
```

---

## 📝 Firestore Query Examples

### **1. Ambil semua pegawai**
```dart
_firestore
    .collection('users')
    .where('role', isEqualTo: 'pegawai')
    .get()
```

### **2. Ambil user berdasarkan custom UID**
```dart
_firestore
    .collection('users')
    .doc('pegawai_001')
    .get()
```

### **3. Cek mapping Firebase UID ke Custom UID**
```dart
_firestore
    .collection('auth_mapping')
    .doc(firebaseUid)
    .get()
```

---

## ✅ Checklist Implementation

- [x] Generate custom UID dengan format role_number
- [x] Counter system per role di Firestore
- [x] Transaction untuk atomic increment counter
- [x] Auth mapping dari Firebase UID ke custom UID
- [x] Update registerUser() untuk generate custom UID
- [x] Update loginWithEmailPassword() untuk handle custom UID
- [x] Update loginWithGoogle() untuk handle custom UID (jika diperlukan)
- [x] Format padding 3 digit (001, 002, ..., 999)
- [x] Error handling jika generate UID gagal
- [x] Firestore collections created automatically

---

## 🚀 Testing di App

```powershell
# 1. Clean & rebuild
flutter clean
flutter pub get

# 2. Run
flutter run

# 3. Test steps:
# - Register sebagai pegawai_001
# - Cek Firestore: users/pegawai_001
# - Login
# - Lihat UID di profile screen
# - Register pegawai lain → pegawai_002
# - Register admin → admin_001
```

---

**Updated**: 24 Januari 2026
