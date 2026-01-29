# Dokumentasi Fitur Login dengan Role

## Ringkasan
Fitur login dengan role telah diimplementasikan dengan tiga peran:
- **Ketua Tim**: Pemimpin tim dengan akses penuh
- **Admin**: Administrator sistem
- **Pegawai**: Karyawan reguler

## Struktur Implementasi

### 1. **User Model** (`lib/models/user_model.dart`)
Menyimpan informasi pengguna dengan role:
```dart
class UserModel {
  final String uid;
  final String nama;
  final String email;
  final UserRole role;
  final String? fotoProfil;
  final DateTime createdAt;
  final bool isActive;
}

enum UserRole {
  pimpinan,
  admin,
  pegawai,
}
```

**Fitur:**
- Konversi ke/dari Firestore Map
- Extension untuk display name dan value
- Method copyWith untuk update data

### 2. **Auth Service** (`lib/services/auth_service.dart`)
Service untuk mengelola autentikasi dengan Firebase:

#### Method Utama:
- **`loginWithEmailPassword()`**: Login manual dengan email & password
- **`loginWithGoogle()`**: Login dengan Google
- **`registerUser()`**: Registrasi user baru
- **`getUserWithRole()`**: Ambil user beserta rolenya dari Firestore
- **`updateUserRole()`**: Update role user
- **`resetPassword()`**: Reset password
- **`logout()`**: Logout user

#### Fitur Keamanan:
- Verifikasi role dari Firestore saat login
- Penanganan error spesifik (email tidak terdaftar, password salah, dll)
- Update/create dokumen user di Firestore otomatis

### 3. **Login Screen** (`lib/screens/login_screen.dart`)
UI untuk login dengan fitur lengkap:

#### Fitur:
- ✅ Pemilihan role (Ketua Tim, Admin, Pegawai)
- ✅ Login manual dengan email & password
- ✅ Login dengan Google
- ✅ Registrasi user baru
- ✅ Toggle antara mode login dan registrasi
- ✅ Error handling dengan snackbar
- ✅ Loading indicator
- ✅ UI responsif dengan Material Design

## Firestore Collection Structure

```
firestore
└── users/
    └── {uid}
        ├── uid: string
        ├── nama: string
        ├── email: string
        ├── role: string (ketua_tim, admin, pegawai)
        ├── foto_profil: string (optional)
        ├── created_at: timestamp
        └── is_active: boolean
```

## Cara Penggunaan

### 1. Login dengan Email & Password
```dart
final authService = AuthService();
final user = await authService.loginWithEmailPassword(
  'user@example.com',
  'password123',
  UserRole.pegawai,
);
```

### 2. Login dengan Google
```dart
final user = await authService.loginWithGoogle(UserRole.admin);
```

### 3. Registrasi User Baru
```dart
final user = await authService.registerUser(
  'newemail@example.com',
  'password123',
  'Nama Lengkap',
  UserRole.pimpinan,
);
```

### 4. Mendapatkan User dengan Role
```dart
final userModel = await authService.getUserWithRole(uid);
if (userModel?.role == UserRole.admin) {
  // Akses admin
}
```

### 5. Logout
```dart
await authService.logout();
```

## Integrasi dengan App

Untuk mengintegrasikan dengan routing utama aplikasi, update `main.dart`:

```dart
import 'package:firebase_core/firebase_core.dart';
import 'services/auth_service.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Presensi Digital',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: StreamBuilder(
        stream: AuthService().authStateChanges,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.active) {
            if (snapshot.data == null) {
              return const LoginScreen();
            } else {
              return const DashboardScreen();
            }
          }
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        },
      ),
    );
  }
}
```

## Role-Based Access Control

Membuat widget yang hanya accessible oleh role tertentu:

```dart
class AdminOnlyWidget extends StatefulWidget {
  const AdminOnlyWidget({super.key});

  @override
  State<AdminOnlyWidget> createState() => _AdminOnlyWidgetState();
}

class _AdminOnlyWidgetState extends State<AdminOnlyWidget> {
  final _authService = AuthService();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserModel?>(
      future: _authService.getUserWithRole(_authService.currentUser!.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final user = snapshot.data;
        if (user?.role != UserRole.admin) {
          return const Center(
            child: Text('Akses Ditolak. Hanya Admin yang bisa mengakses.'),
          );
        }

        return const Scaffold(
          body: Center(
            child: Text('Halaman Admin'),
          ),
        );
      },
    );
  }
}
```

## Error Handling

Aplikasi menangani error berikut:
- `user-not-found`: Email tidak terdaftar
- `wrong-password`: Password salah
- `invalid-email`: Format email tidak valid
- `email-already-in-use`: Email sudah terdaftar
- `weak-password`: Password terlalu lemah
- Role mismatch: User terdaftar dengan role berbeda

## Dependencies Required

```yaml
dependencies:
  firebase_core: ^4.3.0
  firebase_auth: ^6.1.3
  cloud_firestore: ^6.1.1
  google_sign_in: ^6.2.1
```

## Fitur yang Dapat Dikembangkan

1. ✨ Two-Factor Authentication (2FA)
2. ✨ Social login tambahan (GitHub, Facebook)
3. ✨ Biometric authentication (fingerprint, face recognition)
4. ✨ Email verification
5. ✨ Role-based dashboard yang berbeda untuk setiap role
6. ✨ Permission management yang lebih granular
7. ✨ Activity logging untuk setiap user action

## Testing

Untuk testing:
```dart
// Test data
final testUser = UserModel(
  uid: 'test-uid',
  nama: 'Test User',
  email: 'test@example.com',
  role: UserRole.pegawai,
  createdAt: DateTime.now(),
);

// Convert to map
print(testUser.toMap());

// Parse from map
final userModel = UserModel.fromMap(testUser.toMap(), 'test-uid');
```

---
**Updated**: 24 Januari 2026
