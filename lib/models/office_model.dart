class OfficeModel {
  final String id;
  final String nama;
  final String alamat;
  final double latitude;
  final double longitude;
  final String? noTelepon;
  final String? email;
  final bool isActive;

  OfficeModel({
    required this.id,
    required this.nama,
    required this.alamat,
    required this.latitude,
    required this.longitude,
    this.noTelepon,
    this.email,
    this.isActive = true,
  });

  // Konversi dari Firestore Map ke Model
  factory OfficeModel.fromMap(Map<String, dynamic> map, String id) {
    // Helper function untuk parse latitude/longitude yang bisa string atau number
    double parseCoordinate(dynamic value) {
      if (value == null) return 0.0;
      if (value is double) return value;
      if (value is int) return value.toDouble();
      if (value is String) {
        try {
          return double.parse(value);
        } catch (e) {
          print('Error parsing coordinate "$value": $e');
          return 0.0;
        }
      }
      return 0.0;
    }

    return OfficeModel(
      id: id,
      nama: map['nama'] ?? '',
      alamat: map['alamat'] ?? '',
      latitude: parseCoordinate(map['latitude']),
      longitude: parseCoordinate(map['longitude']),
      noTelepon: map['no_telepon'] ?? map['noTelepon'],
      email: map['email'],
      isActive: map['is_active'] ?? true,
    );
  }

  // Konversi dari Model ke Firestore Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama': nama,
      'alamat': alamat,
      'latitude': latitude,
      'longitude': longitude,
      'no_telepon': noTelepon,
      'email': email,
      'is_active': isActive,
    };
  }

  OfficeModel copyWith({
    String? id,
    String? nama,
    String? alamat,
    double? latitude,
    double? longitude,
    String? noTelepon,
    String? email,
    bool? isActive,
  }) {
    return OfficeModel(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      alamat: alamat ?? this.alamat,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      noTelepon: noTelepon ?? this.noTelepon,
      email: email ?? this.email,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  String toString() => 'OfficeModel(id: $id, nama: $nama, lat: $latitude, lon: $longitude)';
}
