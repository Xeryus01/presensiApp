import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../models/office_model.dart';
import 'office_service.dart';

class OfficeAssignmentService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final OfficeService _officeService = OfficeService();
  final String _usersCollection = 'users';
  final String _officesCollection = 'offices';

  /// Assign pegawai ke kantor
  /// Hanya admin dan ketua_tim yang bisa melakukan ini
  Future<bool> assignPegawaiToOffice({
    required String pegawaiUid,
    required String officeId,
    required UserRole currentUserRole,
  }) async {
    try {
      // Validasi hanya admin dan ketua_tim
      if (currentUserRole == UserRole.pegawai) {
        print('Pegawai tidak bisa melakukan assignment');
        return false;
      }

      // Validasi office ada
      final office = await _officeService.getOfficeById(officeId);
      if (office == null) {
        print('Kantor tidak ditemukan');
        return false;
      }

      // Validasi pegawai ada dan role-nya pegawai
      final pegawaiDoc = await _firestore
          .collection(_usersCollection)
          .doc(pegawaiUid)
          .get();

      if (!pegawaiDoc.exists) {
        print('Pegawai tidak ditemukan');
        return false;
      }

      final userData = pegawaiDoc.data() as Map<String, dynamic>;
      if (userData['role'] != 'pegawai') {
        print('User bukan pegawai');
        return false;
      }

      // Update office_id pegawai
      await _firestore
          .collection(_usersCollection)
          .doc(pegawaiUid)
          .update({
        'office_id': officeId,
      });

      // Log assignment ke collection terpisah untuk audit trail
      await _logAssignment(
        pegawaiUid: pegawaiUid,
        officeId: officeId,
        action: 'ASSIGN',
        performedBy: currentUserRole.value,
      );

      print('Pegawai $pegawaiUid berhasil di-assign ke kantor $officeId');
      return true;
    } catch (e) {
      print('Error assigning pegawai to office: $e');
      return false;
    }
  }

  /// Pindahkan pegawai ke kantor lain
  Future<bool> transferPegawaiToOffice({
    required String pegawaiUid,
    required String newOfficeId,
    required UserRole currentUserRole,
  }) async {
    try {
      // Gunakan logic yang sama dengan assign
      return await assignPegawaiToOffice(
        pegawaiUid: pegawaiUid,
        officeId: newOfficeId,
        currentUserRole: currentUserRole,
      );
    } catch (e) {
      print('Error transferring pegawai: $e');
      return false;
    }
  }

  /// Hapus assignment kantor dari pegawai (membuat bebas kantor)
  Future<bool> removePegawaiFromOffice({
    required String pegawaiUid,
    required UserRole currentUserRole,
  }) async {
    try {
      // Validasi hanya admin dan ketua_tim
      if (currentUserRole == UserRole.pegawai) {
        print('Pegawai tidak bisa melakukan removal');
        return false;
      }

      // Update office_id menjadi null
      await _firestore
          .collection(_usersCollection)
          .doc(pegawaiUid)
          .update({
        'office_id': null,
      });

      // Log removal
      await _logAssignment(
        pegawaiUid: pegawaiUid,
        officeId: null,
        action: 'REMOVE',
        performedBy: currentUserRole.value,
      );

      print('Pegawai $pegawaiUid dihapus dari assignment kantor');
      return true;
    } catch (e) {
      print('Error removing pegawai from office: $e');
      return false;
    }
  }

  /// Dapatkan kantor yang di-assign ke pegawai
  Future<OfficeModel?> getPegawaiAssignedOffice(String pegawaiUid) async {
    try {
      print('🔍 [getPegawaiAssignedOffice] Mencari office untuk pegawai: $pegawaiUid');
      
      final pegawaiDoc = await _firestore
          .collection(_usersCollection)
          .doc(pegawaiUid)
          .get();

      if (!pegawaiDoc.exists) {
        print('❌ [getPegawaiAssignedOffice] Pegawai tidak ditemukan: $pegawaiUid');
        return null;
      }

      final userData = pegawaiDoc.data() as Map<String, dynamic>;
      final officeId = userData['office_id'];

      print('📋 [getPegawaiAssignedOffice] Data pegawai: $userData');
      print('📌 [getPegawaiAssignedOffice] Office ID dari user: $officeId');

      if (officeId == null) {
        print('⚠️ [getPegawaiAssignedOffice] Pegawai tidak di-assign ke kantor apapun');
        return null;
      }

      // Cek langsung di collection offices
      print('🔎 [getPegawaiAssignedOffice] Mencari di offices collection dengan ID: $officeId');
      
      final officeDoc = await _firestore
          .collection(_officesCollection)
          .doc(officeId)
          .get();

      if (!officeDoc.exists) {
        print('❌ [getPegawaiAssignedOffice] Office tidak ditemukan: $officeId');
        print('   Daftar offices yang tersedia:');
        
        // Log semua offices yang ada
        final allOffices = await _firestore.collection(_officesCollection).get();
        for (final doc in allOffices.docs) {
          print('   - ${doc.id}: ${doc.data()['nama']}');
        }
        return null;
      }

      final officeData = officeDoc.data()!;
      print('✅ [getPegawaiAssignedOffice] Office ditemukan: $officeData');
      
      final office = OfficeModel.fromMap(officeData, officeDoc.id);
      print('✅ [getPegawaiAssignedOffice] Office model created: ${office.nama} (${office.latitude}, ${office.longitude})');
      
      return office;
    } catch (e) {
      print('❌ [getPegawaiAssignedOffice] Error: $e');
      return null;
    }
  }

  /// Dapatkan semua pegawai yang di-assign ke kantor tertentu
  Future<List<UserModel>> getPegawaiByOffice(String officeId) async {
    try {
      final snapshot = await _firestore
          .collection(_usersCollection)
          .where('office_id', isEqualTo: officeId)
          .where('role', isEqualTo: 'pegawai')
          .where('is_active', isEqualTo: true)
          .get();

      return snapshot.docs
          .map((doc) => UserModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      print('Error getting pegawai by office: $e');
      return [];
    }
  }

  /// Stream pegawai yang di-assign ke kantor (real-time)
  Stream<List<UserModel>> getPegawaiByOfficeStream(String officeId) {
    return _firestore
        .collection(_usersCollection)
        .where('office_id', isEqualTo: officeId)
        .where('role', isEqualTo: 'pegawai')
        .where('is_active', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => UserModel.fromMap(doc.data(), doc.id))
          .toList();
    });
  }

  /// Dapatkan semua pegawai yang belum di-assign ke kantor manapun
  Future<List<UserModel>> getUnassignedPegawai() async {
    try {
      final snapshot = await _firestore
          .collection(_usersCollection)
          .where('role', isEqualTo: 'pegawai')
          .where('office_id', isNull: true)
          .where('is_active', isEqualTo: true)
          .get();

      return snapshot.docs
          .map((doc) => UserModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      print('Error getting unassigned pegawai: $e');
      return [];
    }
  }

  /// Stream pegawai yang belum di-assign (real-time)
  Stream<List<UserModel>> getUnassignedPegawaiStream() {
    return _firestore
        .collection(_usersCollection)
        .where('role', isEqualTo: 'pegawai')
        .where('office_id', isNull: true)
        .where('is_active', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => UserModel.fromMap(doc.data(), doc.id))
          .toList();
    });
  }

  /// Validasi apakah pegawai bisa absen di lokasi ini
  /// Returns:
  /// - true jika pegawai TIDAK di-assign kantor (bisa absen dimana saja)
  /// - true jika pegawai di-assign dan berada dalam radius kantor yang di-assign
  /// - false jika pegawai di-assign tapi diluar radius kantor
  Future<Map<String, dynamic>> validateAttendanceLocation({
    required String pegawaiUid,
    required double userLatitude,
    required double userLongitude,
  }) async {
    try {
      // Ambil assigned office
      final assignedOffice = await getPegawaiAssignedOffice(pegawaiUid);

      // Jika tidak di-assign kantor, bisa absen dimana saja
      if (assignedOffice == null) {
        return {
          'isValid': true,
          'message': 'Pegawai tidak di-assign ke kantor, bisa absen dimana saja',
          'assignedOffice': null,
          'distance': null,
        };
      }

      // Hitung jarak dengan kantor yang di-assign
      final distance = _officeService.calculateDistance(
        userLatitude,
        userLongitude,
        assignedOffice.latitude,
        assignedOffice.longitude,
      );

      // Default radius 100 meter (0.1 km)
      const radiusKm = 0.1;

      if (distance <= radiusKm) {
        return {
          'isValid': true,
          'message':
              'Pegawai berada di dalam radius kantor ${assignedOffice.nama}',
          'assignedOffice': assignedOffice,
          'distance': distance,
        };
      } else {
        return {
          'isValid': false,
          'message':
              'Pegawai berada di luar radius kantor. Jarak: ${distance.toStringAsFixed(2)} km dari ${assignedOffice.nama}',
          'assignedOffice': assignedOffice,
          'distance': distance,
        };
      }
    } catch (e) {
      print('Error validating attendance location: $e');
      return {
        'isValid': false,
        'message': 'Error: $e',
        'assignedOffice': null,
        'distance': null,
      };
    }
  }

  /// Log assignment untuk audit trail
  Future<void> _logAssignment({
    required String pegawaiUid,
    required String? officeId,
    required String action, // 'ASSIGN', 'REMOVE', 'TRANSFER'
    required String performedBy,
  }) async {
    try {
      await _firestore.collection('office_assignment_logs').add({
        'pegawai_uid': pegawaiUid,
        'office_id': officeId,
        'action': action,
        'performed_by': performedBy,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      print('Error logging assignment: $e');
    }
  }

  /// Dapatkan history assignment pegawai
  Future<List<Map<String, dynamic>>> getAssignmentHistory(
      String pegawaiUid) async {
    try {
      final snapshot = await _firestore
          .collection('office_assignment_logs')
          .where('pegawai_uid', isEqualTo: pegawaiUid)
          .orderBy('timestamp', descending: true)
          .limit(50)
          .get();

      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      print('Error getting assignment history: $e');
      return [];
    }
  }
}
