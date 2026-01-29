import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class DatabaseService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final CollectionReference attendanceCollection = FirebaseFirestore.instance.collection('attendance');
  final CollectionReference activitiesCollection = FirebaseFirestore.instance.collection('activities');
  final CollectionReference permissionsCollection = FirebaseFirestore.instance.collection('permissions');

  // Getter untuk Custom UID dari user yang sedang login
  Future<String> getCustomUID() async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) {
      throw Exception('User tidak login. UID tidak tersedia.');
    }

    try {
      // Cek auth_mapping untuk dapat custom UID
      final mappingDoc = await _firestore
          .collection('auth_mapping')
          .doc(firebaseUser.uid)
          .get();

      if (mappingDoc.exists) {
        return mappingDoc.data()?['custom_uid'] ?? firebaseUser.uid;
      }

      // Fallback: cari berdasarkan email
      final usersQuery = await _firestore
          .collection('users')
          .where('email', isEqualTo: firebaseUser.email)
          .limit(1)
          .get();

      if (usersQuery.docs.isNotEmpty) {
        return usersQuery.docs.first.data()['uid'] ?? firebaseUser.uid;
      }

      return firebaseUser.uid;
    } catch (e) {
      print('Error getting custom UID: $e');
      return firebaseUser.uid;
    }
  }

  // Helper untuk mendapatkan ID dokumen hari ini (Format: customUID_YYYY-MM-DD)
  Future<String> get todayDocId async {
    String customUID = await getCustomUID();
    String date = DateFormat('yyyy-MM-dd').format(DateTime.now());
    return "${customUID}_$date";
  }

  // 1. STREAM UNTUK DASHBOARD (Jam Masuk & Pulang Realtime)
  Stream<DocumentSnapshot> getTodayAttendanceStream() async* {
    try {
      String customUID = await getCustomUID();
      String date = DateFormat('yyyy-MM-dd').format(DateTime.now());
      String todayDocId = "${customUID}_$date";
      
      yield* attendanceCollection.doc(todayDocId).snapshots().asBroadcastStream();
    } catch (e) {
      print('Error in getTodayAttendanceStream: $e');
    }
  }

  // 2. FUNGSI ABSEN (Masuk/Pulang) - Legacy
  Future<void> submitAttendance(bool isCheckIn, Map<String, dynamic> locationData) async {
    String customUID = await getCustomUID();
    String date = DateFormat('yyyy-MM-dd').format(DateTime.now());
    String todayDocId = "${customUID}_$date";
    String now = DateFormat('HH:mm').format(DateTime.now());
    
    if (isCheckIn) {
      // Absen Masuk: Buat dokumen baru / update field masuk
      await attendanceCollection.doc(todayDocId).set({
        'uid': customUID,
        'date': date,
        'check_in': now,
        'location_in': locationData,
        'status': 'Hadir',
        'created_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } else {
      // Absen Pulang: Update field pulang
      await attendanceCollection.doc(todayDocId).update({
        'check_out': now,
        'location_out': locationData,
      });
    }
  }

  // 2b. FUNGSI RECORD ATTENDANCE - Dengan office location validation
  /// Catat attendance dengan informasi lengkap (GPS + office location)
  Future<void> recordAttendance(Map<String, dynamic> attendanceData) async {
    try {
      final String uid = attendanceData['uid'];
      final String type = attendanceData['type']; // 'masuk' atau 'pulang'
      final String date = attendanceData['date'];
      final String docId = "${uid}_${date.substring(0, 10)}";

      // Extract timestamp untuk waktu check-in/out
      final DateTime timestamp = DateTime.parse(attendanceData['timestamp']);
      final String timeStr = DateFormat('HH:mm').format(timestamp);

      // Persiapkan data lokasi
      final Map<String, dynamic> locationData = {
        'latitude': attendanceData['latitude'],
        'longitude': attendanceData['longitude'],
        'accuracy': attendanceData['accuracy'],
      };

      // Prepare data untuk disimpan
      final Map<String, dynamic> dataToSave = {
        'uid': uid,
        'date': date,
        'office_id': attendanceData['office_id'],
      };

      if (type == 'masuk') {
        // Check-in: Simpan waktu dan lokasi masuk
        dataToSave['check_in'] = timeStr;
        dataToSave['location_in'] = locationData;
        dataToSave['status'] = 'Hadir';
        dataToSave['created_at'] = FieldValue.serverTimestamp();
      } else if (type == 'pulang') {
        // Check-out: Simpan waktu dan lokasi pulang
        dataToSave['check_out'] = timeStr;
        dataToSave['location_out'] = locationData;
      }

      // Merge dengan data yang sudah ada
      await attendanceCollection.doc(docId).set(
        dataToSave,
        SetOptions(merge: true),
      );

      print('Attendance recorded: $type at $timeStr');
    } catch (e) {
      print('Error recording attendance: $e');
      rethrow;
    }
  }

  // 3. FUNGSI LAPOR KEGIATAN
  Future<void> submitActivity(String title, String description) async {
    String customUID = await getCustomUID();
    String now = DateFormat('HH:mm').format(DateTime.now());
    String today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    
    await activitiesCollection.add({
      'uid': customUID,
      'date': today,  // Tambahan untuk consistency
      'time': now,
      'title': title,
      'description': description,
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  // 4. FUNGSI LAPOR IZIN
  Future<void> submitPermission(String type, String reason, String startDate, String endDate) async {
    String customUID = await getCustomUID();
    await permissionsCollection.add({
      'uid': customUID,
      'type': type, // Sakit/Cuti/Izin
      'reason': reason,
      'start_date': startDate,
      'end_date': endDate,
      'status': 'Menunggu Persetujuan',
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  // 5. AMBIL RIWAYAT ABSENSI - Filter by custom UID
  Stream<List<QueryDocumentSnapshot>> getAttendanceHistory() async* {
    try {
      String customUID = await getCustomUID();
      yield* attendanceCollection
          .where('uid', isEqualTo: customUID)
          .orderBy('date', descending: true)
          .snapshots()
          .map((snapshot) {
            final docs = snapshot.docs.toList();
            return docs;
          });
    } catch (e) {
      print('Error in getAttendanceHistory: $e');
    }
  }

  // 6. Stream Riwayat Kegiatan - Filter by custom UID
  Stream<List<QueryDocumentSnapshot>> getActivityHistory() async* {
    try {
      String customUID = await getCustomUID();
      yield* activitiesCollection
          .where('uid', isEqualTo: customUID)
          .orderBy('created_at', descending: true)
          .snapshots()
          .map((snapshot) {
            final docs = snapshot.docs.toList();
            return docs;
          });
    } catch (e) {
      print('Error in getActivityHistory: $e');
    }
  }

  // 7. Stream Riwayat Izin - Filter by custom UID
  Stream<List<QueryDocumentSnapshot>> getPermissionHistory() async* {
    try {
      String customUID = await getCustomUID();
      yield* permissionsCollection
          .where('uid', isEqualTo: customUID)
          .orderBy('created_at', descending: true)
          .snapshots()
          .map((snapshot) {
            final docs = snapshot.docs.toList();
            return docs;
          });
    } catch (e) {
      print('Error in getPermissionHistory: $e');
    }
  }

  // 8. STREAM IZIN YANG MENUNGGU PERSETUJUAN (untuk pimpinan)
  Stream<List<QueryDocumentSnapshot>> getPendingPermissionsForApproval() async* {
    try {
      String customUID = await getCustomUID();
      
      // Dapatkan office_id dari user yang login (pimpinan)
      final userDoc = await _firestore.collection('users').doc(customUID).get();
      String? officeId = userDoc.data()?['office_id'];
      
      if (officeId == null) {
        yield [];
        return;
      }

      // Ambil semua pegawai di kantor yang sama
      final employeesSnapshot = await _firestore
          .collection('users')
          .where('office_id', isEqualTo: officeId)
          .where('role', isEqualTo: 'pegawai')
          .get();

      final employeeUIDs = employeesSnapshot.docs
          .map((doc) => doc.data()['uid'] as String)
          .toList();

      if (employeeUIDs.isEmpty) {
        yield [];
        return;
      }

      // Buat map nama pegawai berdasarkan UID
      final employeeNames = <String, String>{};
      for (var doc in employeesSnapshot.docs) {
        employeeNames[doc.data()['uid']] = doc.data()['nama'] ?? 'Pegawai';
      }

      // Stream izin yang menunggu dari pegawai-pegawai tersebut
      yield* permissionsCollection
          .where('uid', whereIn: employeeUIDs)
          .where('status', isEqualTo: 'Menunggu Persetujuan')
          .orderBy('created_at', descending: true)
          .snapshots()
          .asyncMap((snapshot) async {
            final docs = snapshot.docs.toList();
            // Tambahkan nama pegawai ke setiap dokumen dengan cara yang aman
            for (var i = 0; i < docs.length; i++) {
              final data = docs[i].data() as Map<String, dynamic>;
              if (!data.containsKey('nama_pegawai')) {
                data['nama_pegawai'] = employeeNames[data['uid']] ?? 'Pegawai';
              }
            }
            return docs;
          });
    } catch (e) {
      print('Error in getPendingPermissionsForApproval: $e');
      yield [];
    }
  }

  // 8B. STREAM SEMUA IZIN (PENDING, DISETUJUI, DITOLAK) UNTUK PIMPINAN
  Stream<List<QueryDocumentSnapshot>> getAllPermissionsForApproval() async* {
    try {
      String customUID = await getCustomUID();
      
      // Dapatkan office_id dari user yang login (pimpinan)
      final userDoc = await _firestore.collection('users').doc(customUID).get();
      String? officeId = userDoc.data()?['office_id'];
      
      if (officeId == null) {
        yield [];
        return;
      }

      // Ambil semua pegawai di kantor yang sama
      final employeesSnapshot = await _firestore
          .collection('users')
          .where('office_id', isEqualTo: officeId)
          .where('role', isEqualTo: 'pegawai')
          .get();

      final employeeUIDs = employeesSnapshot.docs
          .map((doc) => doc.data()['uid'] as String)
          .toList();

      if (employeeUIDs.isEmpty) {
        yield [];
        return;
      }

      // Buat map nama pegawai berdasarkan UID
      final employeeNames = <String, String>{};
      for (var doc in employeesSnapshot.docs) {
        employeeNames[doc.data()['uid']] = doc.data()['nama'] ?? 'Pegawai';
      }

      // Stream SEMUA izin (pending, disetujui, ditolak) dari pegawai-pegawai tersebut
      yield* permissionsCollection
          .where('uid', whereIn: employeeUIDs)
          .orderBy('created_at', descending: true)
          .snapshots()
          .asyncMap((snapshot) async {
            final docs = snapshot.docs.toList();
            // Tambahkan nama pegawai ke setiap dokumen dengan cara yang aman
            for (var i = 0; i < docs.length; i++) {
              final data = docs[i].data() as Map<String, dynamic>;
              if (!data.containsKey('nama_pegawai')) {
                data['nama_pegawai'] = employeeNames[data['uid']] ?? 'Pegawai';
              }
            }
            return docs;
          });
    } catch (e) {
      print('Error in getAllPermissionsForApproval: $e');
      yield [];
    }
  }
  Future<void> approvePermission(String permissionDocId, String approvalNotes) async {
    try {
      await permissionsCollection.doc(permissionDocId).update({
        'status': 'Disetujui',
        'approved_at': FieldValue.serverTimestamp(),
        'approved_by': await getCustomUID(),
        'approval_notes': approvalNotes,
      });
    } catch (e) {
      print('Error approving permission: $e');
      rethrow;
    }
  }

  // 10. REJECT IZIN (untuk pimpinan)
  Future<void> rejectPermission(String permissionDocId, String rejectionReason) async {
    try {
      await permissionsCollection.doc(permissionDocId).update({
        'status': 'Ditolak',
        'rejected_at': FieldValue.serverTimestamp(),
        'rejected_by': await getCustomUID(),
        'rejection_reason': rejectionReason,
      });
    } catch (e) {
      print('Error rejecting permission: $e');
      rethrow;
    }
  }

  // 11. GET EMPLOYEE RECAP BY OFFICE (untuk pimpinan)
  Future<Map<String, dynamic>> getEmployeeRecapByOffice() async {
    try {
      String customUID = await getCustomUID();
      
      // Dapatkan office_id dari pimpinan
      final leaderDoc = await _firestore.collection('users').doc(customUID).get();
      String? officeId = leaderDoc.data()?['office_id'];
      
      if (officeId == null) {
        return {};
      }

      // Ambil semua pegawai di kantor
      final employeesSnapshot = await _firestore
          .collection('users')
          .where('office_id', isEqualTo: officeId)
          .where('role', isEqualTo: 'pegawai')
          .get();

      final employees = employeesSnapshot.docs;
      String today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      
      List<Map<String, dynamic>> employeeData = [];

      for (var employeeDoc in employees) {
        final employee = employeeDoc.data();
        final employeeUID = employee['uid'];
        
        // Cek attendance hari ini
        final todayDocId = "${employeeUID}_$today";
        final attendanceDoc = await attendanceCollection.doc(todayDocId).get();
        
        // Cek pending permissions
        final permissionsSnapshot = await permissionsCollection
            .where('uid', isEqualTo: employeeUID)
            .where('status', isEqualTo: 'Menunggu Persetujuan')
            .get();

        employeeData.add({
          'uid': employeeUID,
          'nama': employee['nama'],
          'email': employee['email'],
          'checked_in': attendanceDoc.exists,
          'check_in_time': attendanceDoc.exists ? ((attendanceDoc.data() as Map<String, dynamic>?)?['check_in'] ?? '-') : '-',
          'check_out_time': attendanceDoc.exists ? ((attendanceDoc.data() as Map<String, dynamic>?)?['check_out'] ?? '-') : '-',
          'attendance_status': attendanceDoc.exists ? ((attendanceDoc.data() as Map<String, dynamic>?)?['status'] ?? 'Belum Absen') : 'Belum Absen',
          'pending_permissions': permissionsSnapshot.docs.length,
        });
      }

      return {
        'office_id': officeId,
        'total_employees': employees.length,
        'checked_in_today': employeeData.where((e) => e['checked_in']).length,
        'employees': employeeData,
      };
    } catch (e) {
      print('Error getting employee recap: $e');
      return {};
    }
  }

  // 12. STREAM EMPLOYEE RECAP BY OFFICE (real-time)
  Stream<Map<String, dynamic>> getEmployeeRecapStreamByOffice() async* {
    try {
      String customUID = await getCustomUID();
      
      // Dapatkan office_id dari pimpinan
      final leaderDoc = await _firestore.collection('users').doc(customUID).get();
      String? officeId = leaderDoc.data()?['office_id'];
      
      if (officeId == null) {
        yield {};
        return;
      }

      String today = DateFormat('yyyy-MM-dd').format(DateTime.now());

      // Stream attendance untuk semua pegawai di office ini hari ini
      yield* attendanceCollection
          .where('office_id', isEqualTo: officeId)
          .where('date', isEqualTo: today)
          .snapshots()
          .asyncMap((attendanceSnapshot) async {
            // Dapatkan data pegawai
            final employeesSnapshot = await _firestore
                .collection('users')
                .where('office_id', isEqualTo: officeId)
                .where('role', isEqualTo: 'pegawai')
                .get();

            final employees = employeesSnapshot.docs;
            List<Map<String, dynamic>> employeeData = [];

            for (var employeeDoc in employees) {
              final employee = employeeDoc.data();
              final employeeUID = employee['uid'];
              
              // Cek attendance - cari dengan aman tanpa exception
              QueryDocumentSnapshot? attendanceDoc;
              try {
                attendanceDoc = attendanceSnapshot.docs.firstWhere(
                  (doc) => doc['uid'] == employeeUID,
                );
              } catch (e) {
                // Tidak ada attendance record, akan ditandai sebagai belum absen
                attendanceDoc = null;
              }

              final attendanceExists = attendanceDoc != null;

              // Cek pending permissions
              final permissionsSnapshot = await _firestore
                  .collection('permissions')
                  .where('uid', isEqualTo: employeeUID)
                  .where('status', isEqualTo: 'Menunggu Persetujuan')
                  .get();

              employeeData.add({
                'uid': employeeUID,
                'nama': employee['nama'],
                'email': employee['email'],
                'checked_in': attendanceExists,
                'check_in_time': attendanceExists ? ((attendanceDoc.data() as Map<String, dynamic>?)?['check_in'] ?? '-') : '-',
                'check_out_time': attendanceExists ? ((attendanceDoc.data() as Map<String, dynamic>?)?['check_out'] ?? '-') : '-',
                'attendance_status': attendanceExists ? ((attendanceDoc.data() as Map<String, dynamic>?)?['status'] ?? 'Hadir') : 'Belum Absen',
                'pending_permissions': permissionsSnapshot.docs.length,
              });
            }

            return {
              'office_id': officeId,
              'total_employees': employees.length,
              'checked_in_today': employeeData.where((e) => e['checked_in']).length,
              'employees': employeeData,
              'last_updated': DateTime.now().toString(),
            };
          });
    } catch (e) {
      print('Error in getEmployeeRecapStreamByOffice: $e');
      yield {};
    }
  }
}