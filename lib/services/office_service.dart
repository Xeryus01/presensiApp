import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/office_model.dart';

// Helper untuk Math functions
class Math {
  static double sin(double x) => math.sin(x);
  static double cos(double x) => math.cos(x);
  static double atan2(double y, double x) => math.atan2(y, x);
  static double sqrt(double x) => math.sqrt(x);
}

class OfficeService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _officesCollection = 'offices';

  // Ambil semua kantor
  Future<List<OfficeModel>> getAllOffices() async {
    try {
      final snapshot = await _firestore
          .collection(_officesCollection)
          .where('is_active', isEqualTo: true)
          .get();

      return snapshot.docs
          .map((doc) => OfficeModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      print('Error fetching offices: $e');
      return [];
    }
  }

  // Stream semua kantor (real-time)
  Stream<List<OfficeModel>> getAllOfficesStream() {
    return _firestore
        .collection(_officesCollection)
        .where('is_active', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => OfficeModel.fromMap(doc.data(), doc.id))
          .toList();
    });
  }

  // Ambil kantor berdasarkan ID
  Future<OfficeModel?> getOfficeById(String id) async {
    try {
      final doc = await _firestore.collection(_officesCollection).doc(id).get();
      if (doc.exists) {
        return OfficeModel.fromMap(doc.data()!, doc.id);
      }
      return null;
    } catch (e) {
      print('Error fetching office by ID: $e');
      return null;
    }
  }

  // Tambah kantor baru
  Future<bool> addOffice(OfficeModel office) async {
    try {
      await _firestore
          .collection(_officesCollection)
          .doc(office.id)
          .set(office.toMap());
      return true;
    } catch (e) {
      print('Error adding office: $e');
      return false;
    }
  }

  // Update kantor
  Future<bool> updateOffice(String id, OfficeModel office) async {
    try {
      await _firestore
          .collection(_officesCollection)
          .doc(id)
          .update(office.toMap());
      return true;
    } catch (e) {
      print('Error updating office: $e');
      return false;
    }
  }

  // Hapus kantor (soft delete - ubah is_active menjadi false)
  Future<bool> deleteOffice(String id) async {
    try {
      await _firestore.collection(_officesCollection).doc(id).update({
        'is_active': false,
      });
      return true;
    } catch (e) {
      print('Error deleting office: $e');
      return false;
    }
  }

  // Hitung jarak antara kantor dengan lokasi user (haversine formula)
  double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const earthRadiusKm = 6371;

    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);

    final a = Math.sin(dLat / 2) * Math.sin(dLat / 2) +
        Math.cos(_toRadians(lat1)) *
            Math.cos(_toRadians(lat2)) *
            Math.sin(dLon / 2) *
            Math.sin(dLon / 2);

    final c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  double _toRadians(double degrees) {
    return degrees * (3.14159265359 / 180);
  }

  // Cari kantor terdekat
  Future<OfficeModel?> findNearestOffice(double userLat, double userLon) async {
    try {
      final offices = await getAllOffices();
      if (offices.isEmpty) return null;

      offices.sort((a, b) {
        final distA = calculateDistance(userLat, userLon, a.latitude, a.longitude);
        final distB = calculateDistance(userLat, userLon, b.latitude, b.longitude);
        return distA.compareTo(distB);
      });

      return offices.first;
    } catch (e) {
      print('Error finding nearest office: $e');
      return null;
    }
  }

  // Cari kantor dalam radius (dalam km)
  Future<List<OfficeModel>> findOfficesInRadius(
      double userLat, double userLon, double radiusKm) async {
    try {
      final offices = await getAllOffices();
      final result = <OfficeModel>[];

      for (final office in offices) {
        final distance =
            calculateDistance(userLat, userLon, office.latitude, office.longitude);
        if (distance <= radiusKm) {
          result.add(office);
        }
      }

      result.sort((a, b) {
        final distA =
            calculateDistance(userLat, userLon, a.latitude, a.longitude);
        final distB =
            calculateDistance(userLat, userLon, b.latitude, b.longitude);
        return distA.compareTo(distB);
      });

      return result;
    } catch (e) {
      print('Error finding offices in radius: $e');
      return [];
    }
  }

  // Initialize dummy data
  Future<void> initializeDummyOffices() async {
    try {
      final officeCollection = _firestore.collection(_officesCollection);
      final existingDocs = await officeCollection.get();

      // Jika sudah ada data, skip
      if (existingDocs.docs.isNotEmpty) {
        print('Dummy data sudah ada');
        return;
      }

      // 6 Lokasi kantor (ganti lokasi_saya sesuai lokasi Anda)
      final dummyOffices = [
        OfficeModel(
          id: 'pusat_jakarta',
          nama: 'Kantor Pusat Jakarta',
          alamat: 'Jl. Sudirman No. 1, Jakarta Selatan, DKI Jakarta 12190',
          latitude: -6.2087,
          longitude: 106.8270,
          noTelepon: '(021) 2500-0000',
          email: 'pusat@company.com',
          isActive: true,
        ),
        OfficeModel(
          id: 'cabang_bandung',
          nama: 'Kantor Cabang Bandung',
          alamat: 'Jl. Ahmad Yani No. 50, Bandung, Jawa Barat 40173',
          latitude: -6.9271,
          longitude: 107.6411,
          noTelepon: '(022) 7203-001',
          email: 'bandung@company.com',
          isActive: true,
        ),
        OfficeModel(
          id: 'cabang_surabaya',
          nama: 'Kantor Cabang Surabaya',
          alamat: 'Jl. Pemuda No. 27, Surabaya, Jawa Timur 60271',
          latitude: -7.2506,
          longitude: 112.7508,
          noTelepon: '(031) 5345-001',
          email: 'surabaya@company.com',
          isActive: true,
        ),
        OfficeModel(
          id: 'cabang_medan',
          nama: 'Kantor Cabang Medan',
          alamat: 'Jl. Gatot Subroto No. 100, Medan, Sumatera Utara 20122',
          latitude: 3.1955,
          longitude: 101.6964,
          noTelepon: '(061) 4515-001',
          email: 'medan@company.com',
          isActive: true,
        ),
        OfficeModel(
          id: 'cabang_bali',
          nama: 'Kantor Cabang Bali',
          alamat: 'Jl. Raya Ubud No. 10, Ubud, Bali 80571',
          latitude: -8.5069,
          longitude: 115.2625,
          noTelepon: '(0361) 973-001',
          email: 'bali@company.com',
          isActive: true,
        ),
        OfficeModel(
          id: 'lokasi_saya',
          nama: 'Kantor Makassar (Lokasi Saya)',
          alamat: 'Jl. Penghibur No. 45, Makassar, Sulawesi Selatan 90111',
          latitude: -8.6705,
          longitude: 115.2126,
          noTelepon: '(0411) 856-001',
          email: 'makassar@company.com',
          isActive: true,
        ),
      ];

      // Batch write untuk performa lebih baik
      final batch = _firestore.batch();

      for (final office in dummyOffices) {
        batch.set(
          officeCollection.doc(office.id),
          office.toMap(),
        );
      }

      await batch.commit();
      print('Dummy offices berhasil ditambahkan');
    } catch (e) {
      print('Error initializing dummy offices: $e');
    }
  }
}

