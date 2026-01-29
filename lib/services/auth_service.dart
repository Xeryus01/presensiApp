import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  // Stream untuk user yang login
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Mendapatkan user saat ini
  User? get currentUser => _auth.currentUser;

  // Generate Custom UID dengan format: role_number (e.g., pegawai_001, admin_002)
  Future<String> generateCustomUID(UserRole role) async {
    try {
      final counterDocRef = _firestore.collection('counters').doc('${role.value}_counter');
      
      // Increment counter menggunakan transaction untuk atomic operation
      String customUID = '';
      await _firestore.runTransaction((transaction) async {
        final counterSnap = await transaction.get(counterDocRef);
        
        int nextNumber = 1;
        if (counterSnap.exists) {
          nextNumber = (counterSnap.data()?['value'] ?? 0) + 1;
        }
        
        transaction.set(
          counterDocRef,
          {'value': nextNumber},
          SetOptions(merge: true),
        );
        
        // Format: role_001, role_002, dst
        customUID = '${role.value}_${nextNumber.toString().padLeft(3, '0')}';
      });
      
      return customUID;
    } catch (e) {
      print('Error generating custom UID: $e');
      throw Exception('Gagal generate UID: $e');
    }
  }

  // Mendapatkan User Model dengan role
  Future<UserModel?> getUserWithRole(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        return UserModel.fromMap(doc.data() as Map<String, dynamic>, uid);
      }
      return null;
    } catch (e) {
      print('Error mendapatkan user: $e');
      return null;
    }
  }

  // Login Manual dengan Email & Password
  Future<UserModel?> loginWithEmailPassword(
    String email,
    String password,
    UserRole selectedRole,
  ) async {
    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      if (userCredential.user != null) {
        // Cek mapping dari Firebase UID ke custom UID
        final mappingDoc = await _firestore
            .collection('auth_mapping')
            .doc(userCredential.user!.uid)
            .get();

        String customUID;
        if (mappingDoc.exists) {
          customUID = mappingDoc.data()?['custom_uid'] ?? userCredential.user!.uid;
        } else {
          customUID = userCredential.user!.uid;
        }

        // Verifikasi role dari Firestore
        final userModel = await getUserWithRole(customUID);

        if (userModel != null && userModel.role == selectedRole) {
          return userModel;
        } else if (userModel == null) {
          // User belum terdaftar, generate custom UID
          final newCustomUID = await generateCustomUID(selectedRole);
          
          final newUser = UserModel(
            uid: newCustomUID,
            nama: userCredential.user!.displayName ?? 'User',
            email: userCredential.user!.email ?? '',
            role: selectedRole,
            fotoProfil: userCredential.user!.photoURL,
            createdAt: DateTime.now(),
            isActive: true,
          );

          await _firestore
              .collection('users')
              .doc(newCustomUID)
              .set(newUser.toMap());

          // Create mapping
          await _firestore
              .collection('auth_mapping')
              .doc(userCredential.user!.uid)
              .set({
                'custom_uid': newCustomUID,
                'email': email,
                'created_at': FieldValue.serverTimestamp(),
              });

          return newUser;
        } else {
          throw Exception(
            'Role tidak sesuai. User terdaftar sebagai ${userModel.role.displayName}',
          );
        }
      }
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        throw Exception('Email tidak terdaftar');
      } else if (e.code == 'wrong-password') {
        throw Exception('Password salah');
      } else if (e.code == 'invalid-email') {
        throw Exception('Format email tidak valid');
      }
      throw Exception('Login gagal: ${e.message}');
    } catch (e) {
      throw Exception('Terjadi kesalahan: $e');
    }
  }

  // Login dengan Google
  Future<UserModel?> loginWithGoogle(UserRole selectedRole) async {
    try {
      // Reset Google Sign In untuk menghindari cache issues
      await _googleSignIn.signOut();
      
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw Exception('Google Sign-In dibatalkan oleh user');
      }

      print('✓ Google User: ${googleUser.email}');

      final googleAuth = await googleUser.authentication;
      
      if (googleAuth.accessToken == null || googleAuth.idToken == null) {
        throw Exception('Gagal mendapatkan token dari Google. Pastikan SHA1 sudah terdaftar di Firebase Console');
      }

      print('✓ Google Auth Token obtained');

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      print('✓ Firebase Sign-In berhasil');

      if (userCredential.user != null) {
        // Cek apakah user sudah terdaftar
        final existingUser = await getUserWithRole(userCredential.user!.uid);

        if (existingUser != null && existingUser.role == selectedRole) {
          return existingUser;
        } else if (existingUser == null) {
          // User baru, buat dokumen
          final newUser = UserModel(
            uid: userCredential.user!.uid,
            nama: userCredential.user!.displayName ?? 'Google User',
            email: userCredential.user!.email ?? '',
            role: selectedRole,
            fotoProfil: userCredential.user!.photoURL,
            createdAt: DateTime.now(),
            isActive: true,
          );

          await _firestore
              .collection('users')
              .doc(userCredential.user!.uid)
              .set(newUser.toMap());

          return newUser;
        } else {
          throw Exception(
            'Role tidak sesuai. User terdaftar sebagai ${existingUser.role.displayName}',
          );
        }
      }
      return null;
    } on FirebaseAuthException catch (e) {
      print('❌ FirebaseAuthException: ${e.code} - ${e.message}');
      if (e.code == 'DEVELOPER_ERROR') {
        throw Exception('Error Firebase: SHA1 belum terdaftar. Cek Firebase Console -> Project Settings -> Your apps');
      }
      throw Exception('Firebase Auth Error: ${e.message}');
    } catch (e) {
      print('❌ Google Sign-In Error: $e');
      throw Exception('Login Google gagal: $e');
    }
  }

  // Registrasi User Baru dengan Role
  Future<UserModel?> registerUser(
    String email,
    String password,
    String nama,
    UserRole role,
  ) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      if (userCredential.user != null) {
        await userCredential.user!.updateDisplayName(nama);

        // Generate custom UID dengan format role_number
        final customUID = await generateCustomUID(role);
        print('✓ Custom UID generated: $customUID');

        final newUser = UserModel(
          uid: customUID,
          nama: nama,
          email: email,
          role: role,
          createdAt: DateTime.now(),
          isActive: true,
        );

        // Simpan ke Firestore dengan custom UID
        await _firestore
            .collection('users')
            .doc(customUID)
            .set(newUser.toMap());

        // Create mapping dari Firebase UID ke custom UID
        await _firestore
            .collection('auth_mapping')
            .doc(userCredential.user!.uid)
            .set({
              'custom_uid': customUID,
              'email': email,
              'created_at': FieldValue.serverTimestamp(),
            });

        return newUser;
      }
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        throw Exception('Email sudah terdaftar');
      } else if (e.code == 'weak-password') {
        throw Exception('Password terlalu lemah (minimal 6 karakter)');
      } else if (e.code == 'invalid-email') {
        throw Exception('Format email tidak valid');
      }
      throw Exception('Registrasi gagal: ${e.message}');
    } catch (e) {
      throw Exception('Terjadi kesalahan: $e');
    }
  }

  // Logout
  Future<void> logout() async {
    try {
      await _googleSignIn.signOut();
      await _auth.signOut();
    } catch (e) {
      throw Exception('Logout gagal: $e');
    }
  }

  // Update Role User
  Future<void> updateUserRole(String uid, UserRole newRole) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'role': newRole.value,
      });
    } catch (e) {
      throw Exception('Update role gagal: $e');
    }
  }

  // Reset Password
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } catch (e) {
      throw Exception('Reset password gagal: $e');
    }
  }
}
