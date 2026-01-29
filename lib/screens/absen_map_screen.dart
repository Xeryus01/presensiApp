import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart'; // Untuk Peta OSM
import 'package:latlong2/latlong.dart';      // Untuk Koordinat
import 'package:geolocator/geolocator.dart'; // Untuk GPS
import '../services/database_service.dart';    // Service Database yang sudah kita buat
import '../services/attendance_validation_service.dart';
import '../services/office_assignment_service.dart';
import '../services/office_service.dart';
import '../services/mock_location_service.dart';
import '../models/office_model.dart';

class AbsenMapScreen extends StatefulWidget {
  final bool isCheckIn; // True = Masuk, False = Pulang

  const AbsenMapScreen({super.key, required this.isCheckIn});

  @override
  State<AbsenMapScreen> createState() => _AbsenMapScreenState();
}

class _AbsenMapScreenState extends State<AbsenMapScreen> {
  final MapController _mapController = MapController();
  final DatabaseService _dbService = DatabaseService();
  final AttendanceValidationService _validationService = AttendanceValidationService();
  final OfficeAssignmentService _officeAssignmentService = OfficeAssignmentService();
  final OfficeService _officeService = OfficeService();

  // --- KONFIGURASI KANTOR (DARI DATABASE) ---
  OfficeModel? _assignedOffice;
  LatLng _officeLocation = const LatLng(-2.15743907, 106.16447667); // Default: BPS Babel
  static const double _maxRadius = 200.0; // Radius toleransi 100 meter

  LatLng? _currentPosition;
  bool _isLoading = true;      // Status loading awal
  bool _isSubmitting = false;  // Status saat tombol ditekan
  bool _isInRange = false;     // Status apakah dalam radius
  String _statusMessage = "Mencari Lokasi...";
  double _currentDistance = 0.0;
  bool _isTestMode = false;    // Mode testing untuk emulator
  bool _hasMockLocationWarning = false; // Flag untuk warning mock location
  Map<String, dynamic>? _locationValidation; // Hasil validasi lokasi

  @override
  void initState() {
    super.initState();
    _loadAssignedOffice();
  }

  /// Load kantor yang di-assign ke pegawai dari database
  Future<void> _loadAssignedOffice() async {
    try {
      final customUID = await _dbService.getCustomUID();
      final office = await _officeAssignmentService.getPegawaiAssignedOffice(customUID);
      
      if (mounted) {
        setState(() {
          _assignedOffice = office;
          if (office != null) {
            _officeLocation = LatLng(office.latitude, office.longitude);
          }
        });
        // Setelah office loaded, baru determine position
        _determinePosition();
      }
    } catch (e) {
      print('Error loading assigned office: $e');
      // Jika error, tetap lanjut dengan default location
      if (mounted) {
        _determinePosition();
      }
    }
  }

  /// Fungsi Utama: Mendapatkan Lokasi & Hitung Jarak
  Future<void> _determinePosition() async {
    setState(() {
      _isLoading = true;
      _statusMessage = "Mencari sinyal GPS...";
    });

    bool serviceEnabled;
    LocationPermission permission;

    // 1. Cek apakah GPS aktif di HP
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _showError("Layanan lokasi (GPS) tidak aktif. Mohon nyalakan GPS.");
      return;
    }

    // 2. Cek Izin Aplikasi
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _showError("Izin lokasi ditolak. Aplikasi butuh izin lokasi untuk absen.");
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      _showError("Izin lokasi ditolak permanen. Buka pengaturan untuk mengizinkan.");
      return;
    }

    // 3. Ambil posisi akurat (High Accuracy)
    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 30), // Timeout 30 detik untuk emulator
      ).timeout(
        const Duration(seconds: 35),
        onTimeout: () {
          // Jika timeout, gunakan lokasi default untuk testing (kantor)
          _showError("Tidak bisa mendapat GPS. Menggunakan lokasi default untuk testing.");
          return Position(
            latitude: _officeLocation.latitude,
            longitude: _officeLocation.longitude,
            timestamp: DateTime.now(),
            accuracy: 100,
            altitude: 0,
            altitudeAccuracy: 0,
            heading: 0,
            headingAccuracy: 0,
            speed: 0,
            speedAccuracy: 0,
          );
        },
      );

      // VALIDASI: Deteksi Mock Location
      final validationResult =
          await MockLocationService.validateLocationSecurity(position);

      if (MockLocationService.hasSecurityIssue(validationResult)) {
        // Ada masalah keamanan (mock location terdeteksi)
        if (mounted) {
          setState(() {
            _hasMockLocationWarning = true;
            _locationValidation = validationResult;
            _isLoading = false;
            _statusMessage = "⚠️ LOKASI TIDAK VALID";
            _isInRange = false;
          });
        }

        // Tampilkan dialog peringatan
        _showMockLocationWarning(validationResult);
        return;
      }

      LatLng currentLatLng = LatLng(position.latitude, position.longitude);

      // 4. Hitung Jarak ke Kantor (dalam meter)
      double distance = Geolocator.distanceBetween(
        currentLatLng.latitude,
        currentLatLng.longitude,
        _officeLocation.latitude,
        _officeLocation.longitude,
      );

      if (mounted) {
        setState(() {
          _currentPosition = currentLatLng;
          _currentDistance = distance;
          _isInRange = distance <= _maxRadius;
          _isLoading = false;
          _hasMockLocationWarning = false;
          _locationValidation = validationResult;
          
          if (_isInRange) {
            _statusMessage = "Posisi Anda sesuai.\nJarak: ${distance.toStringAsFixed(1)} meter.";
          } else {
            _statusMessage = "Anda berada di luar jangkauan kantor.\nJarak: ${distance.toStringAsFixed(1)} meter.";
          }
        });

        // Pindahkan kamera peta ke posisi user
        _mapController.move(currentLatLng, 18.0);
      }
    } catch (e) {
      _showError("Gagal mendapatkan lokasi: $e");
    }
  }

  /// Tampilkan dialog peringatan mock location
  void _showMockLocationWarning(Map<String, dynamic> validationResult) {
    final warningMessage =
        MockLocationService.getWarningMessage(validationResult);

    if (warningMessage.isEmpty) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: SingleChildScrollView(
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.red[50]!, Colors.orange[50]!],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header dengan icon
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.red[100],
                    ),
                    child: Icon(
                      Icons.security_outlined,
                      color: Colors.red[700],
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Title
                  Text(
                    "⚠️ Peringatan Keamanan",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.red[800],
                    ),
                  ),
                  const SizedBox(height: 8),
                  
                  // Subtitle
                  Text(
                    "Lokasi Tidak Valid",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.red[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Divider
                  Container(
                    height: 1,
                    color: Colors.red[200],
                  ),
                  const SizedBox(height: 16),
                  
                  // Content
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red[200]!, width: 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.info_outlined, 
                              color: Colors.red[700], 
                              size: 20
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                "Alasan Ditolak:",
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.red[700],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Padding(
                          padding: const EdgeInsets.only(left: 28),
                          child: Text(
                            warningMessage,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.6,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  // Tips/Suggestion
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.amber[50],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.lightbulb_outline, 
                          color: Colors.amber[700], 
                          size: 18
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "Aktifkan GPS asli & nonaktifkan mock location di pengaturan perangkat",
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.5,
                              color: Colors.amber[900],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  // Button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red[600],
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 2,
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        "Saya Mengerti",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showError(String message) {
    if (mounted) {
      setState(() {
        _isLoading = false;
        _statusMessage = message;
        _isInRange = false;
      });
    }
  }

  /// Mode Testing: Gunakan lokasi kantor untuk testing di emulator
  void _useTestLocation() {
    setState(() {
      _isTestMode = true;
      _currentPosition = _officeLocation;
      _currentDistance = 0;
      _isInRange = true;
      _isLoading = false;
      _statusMessage = "[TEST MODE] Lokasi: Kantor (Jarak: 0 m)";
    });
    _mapController.move(_officeLocation, 18.0);
  }

  /// Fungsi Simpan ke Database Firestore dengan validasi lokasi
  Future<void> _submitAttendance() async {
    if (_currentPosition == null) return;

    setState(() => _isSubmitting = true);

    try {
      final customUID = await _dbService.getCustomUID();
      final result = widget.isCheckIn
          ? await _validationService.processCheckIn(pegawaiUid: customUID)
          : await _validationService.processCheckOut(pegawaiUid: customUID);

      if (mounted) {
        if (result['success']) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(widget.isCheckIn ? "Berhasil Absen Masuk!" : "Berhasil Absen Pulang!"),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context); // Kembali ke Dashboard
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'Gagal menyimpan'),
              backgroundColor: Colors.red,
            ),
          );
          setState(() => _isSubmitting = false);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal menyimpan: $e"), backgroundColor: Colors.red),
        );
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isCheckIn ? "Absen Masuk" : "Absen Pulang"),
        backgroundColor: widget.isCheckIn ? Colors.blue : Colors.redAccent,
        foregroundColor: Colors.white,
      ),
      // Tombol Refresh Lokasi (Pojok Kanan Atas Peta)
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            mini: true,
            backgroundColor: Colors.white,
            onPressed: _determinePosition,
            child: const Icon(Icons.my_location, color: Colors.blue),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            mini: true,
            backgroundColor: Colors.amber,
            onPressed: _useTestLocation,
            tooltip: "Test Mode (Emulator)",
            child: const Icon(Icons.bug_report, color: Colors.white),
          ),
        ],
      ),
      body: Stack(
        children: [
          // --- LAYER 1: PETA OSM ---
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _officeLocation, 
              initialZoom: 16.0,
            ),
            children: [
              // Tile Layer (Gambar Peta)
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.presensi.app',
              ),

              // Circle Layer (Radius Kantor)
              CircleLayer(
                circles: [
                  CircleMarker(
                    point: _officeLocation,
                    color: Colors.blue.withOpacity(0.2), // Warna transparan
                    borderStrokeWidth: 2,
                    borderColor: Colors.blue,
                    radius: _maxRadius, 
                    useRadiusInMeter: true, // Pastikan radius dalam Meter
                  ),
                ],
              ),

              // Marker Layer (Pin)
              MarkerLayer(
                markers: [
                  // 1. Marker Kantor
                  Marker(
                    point: _officeLocation,
                    width: 80,
                    height: 80,
                    child: Column(
                      children: const [
                        Icon(Icons.business, color: Colors.blue, size: 40),
                        Text("Kantor", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10, backgroundColor: Colors.white54))
                      ],
                    ),
                  ),
                  
                  // 2. Marker Posisi User (Muncul jika lokasi ditemukan)
                  if (_currentPosition != null)
                    Marker(
                      point: _currentPosition!,
                      width: 80,
                      height: 80,
                      child: const Icon(Icons.person_pin_circle, color: Colors.red, size: 50),
                    ),
                ],
              ),
            ],
          ),

          // --- LAYER 2: LOADING OVERLAY (Jika sedang mencari GPS) ---
          if (_isLoading)
            Container(
              color: Colors.black45,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 10),
                    Text("Sedang akurasi lokasi...", style: TextStyle(color: Colors.white))
                  ],
                ),
              ),
            ),

          // --- LAYER 3: PANEL STATUS & TOMBOL ---
          Positioned(
            bottom: 30,
            left: 20,
            right: 20,
            child: Card(
              elevation: 8,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Indikator Status
                    Row(
                      children: [
                        Icon(
                          _hasMockLocationWarning
                              ? Icons.block_rounded
                              : (_isInRange ? Icons.check_circle : Icons.cancel),
                          color: _hasMockLocationWarning
                              ? Colors.red
                              : (_isInRange ? Colors.green : Colors.red),
                          size: 30,
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Text(
                            _statusMessage,
                            style: TextStyle(
                              color: _hasMockLocationWarning
                                  ? Colors.red[700]
                                  : (_isInRange ? Colors.green[700] : Colors.red[700]),
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 30),

                    // Tampilkan warning detail jika ada
                    if (_hasMockLocationWarning && _locationValidation != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 15),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Colors.red[50]!, Colors.orange[50]!],
                          ),
                          border: Border.all(color: Colors.red[300]!, width: 2),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.red.withOpacity(0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Header
                            Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.red[100],
                                  ),
                                  child: Icon(
                                    Icons.block_outlined,
                                    color: Colors.red[700],
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Akses Ditolak',
                                    style: TextStyle(
                                      color: Colors.red[800],
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            
                            // Reason
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.7),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.error_outline,
                                    color: Colors.red[600],
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _locationValidation!['isMock'] == true
                                          ? 'Mock Location terdeteksi diaktifkan'
                                          : _locationValidation!['isDeveloper'] == true
                                              ? 'Perangkat dalam mode Developer'
                                              : 'Akurasi GPS abnormal (${_locationValidation!['accuracy']?.toStringAsFixed(2)} m)',
                                      style: TextStyle(
                                        color: Colors.red[700],
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            
                            // Tips
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.amber[50],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.tips_and_updates_outlined,
                                    color: Colors.amber[700],
                                    size: 16,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Periksa pengaturan lokasi perangkat Anda',
                                      style: TextStyle(
                                        color: Colors.amber[900],
                                        fontSize: 11,
                                        height: 1.3,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Tombol Aksi
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: (_isInRange &&
                                  !_isLoading &&
                                  !_hasMockLocationWarning)
                              ? (widget.isCheckIn ? Colors.blue : Colors.redAccent)
                              : Colors.grey,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        // Tombol dimatikan jika: Loading, Diluar Jarak, Ada Mock Warning, atau Sedang Submit
                        onPressed: (_isInRange &&
                                !_isLoading &&
                                !_isSubmitting &&
                                !_hasMockLocationWarning)
                            ? _submitAttendance
                            : null,
                        child: _isSubmitting
                            ? const CircularProgressIndicator(color: Colors.white)
                            : Text(
                                _hasMockLocationWarning
                                    ? 'ABSEN DIBLOKIR'
                                    : (widget.isCheckIn
                                        ? "MASUK SEKARANG"
                                        : "PULANG SEKARANG"),
                                style: const TextStyle(
                                  color: Colors.white, 
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16
                                ),
                              ),
                      ),
                    )
                  ],
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}