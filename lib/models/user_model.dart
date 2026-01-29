enum UserRole {
  pimpinan,
  admin,
  pegawai,
}

extension UserRoleExtension on UserRole {
  String get displayName {
    switch (this) {
      case UserRole.pimpinan:
        return 'Pimpinan';
      case UserRole.admin:
        return 'Admin';
      case UserRole.pegawai:
        return 'Pegawai';
    }
  }

  String get value {
    switch (this) {
      case UserRole.pimpinan:
        return 'pimpinan';
      case UserRole.admin:
        return 'admin';
      case UserRole.pegawai:
        return 'pegawai';
    }
  }

  static UserRole fromString(String role) {
    switch (role.toLowerCase()) {
      case 'pimpinan':
        return UserRole.pimpinan;
      case 'admin':
        return UserRole.admin;
      case 'pegawai':
      default:
        return UserRole.pegawai;
    }
  }
}

class UserModel {
  final String uid;
  final String nama;
  final String email;
  final UserRole role;
  final String? fotoProfil;
  final String? officeId; // Kantor yang di-assign ke pegawai
  final DateTime createdAt;
  final bool isActive;

  UserModel({
    required this.uid,
    required this.nama,
    required this.email,
    required this.role,
    this.fotoProfil,
    this.officeId,
    required this.createdAt,
    this.isActive = true,
  });

  // Konversi dari Firestore Map ke Model
  factory UserModel.fromMap(Map<String, dynamic> map, String docId) {
    return UserModel(
      uid: map['uid'] ?? docId, // Prioritas: field uid dari data, fallback ke docId
      nama: map['nama'] ?? '',
      email: map['email'] ?? '',
      role: UserRoleExtension.fromString(map['role'] ?? 'pegawai'),
      fotoProfil: map['foto_profil'],
      officeId: map['office_id'],
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'].toString())
          : DateTime.now(),
      isActive: map['is_active'] ?? true,
    );
  }

  // Konversi dari Model ke Firestore Map
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'nama': nama,
      'email': email,
      'role': role.value,
      'foto_profil': fotoProfil,
      'office_id': officeId,
      'created_at': createdAt.toIso8601String(),
      'is_active': isActive,
    };
  }

  UserModel copyWith({
    String? uid,
    String? nama,
    String? email,
    UserRole? role,
    String? fotoProfil,
    String? officeId,
    DateTime? createdAt,
    bool? isActive,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      nama: nama ?? this.nama,
      email: email ?? this.email,
      role: role ?? this.role,
      fotoProfil: fotoProfil ?? this.fotoProfil,
      officeId: officeId ?? this.officeId,
      createdAt: createdAt ?? this.createdAt,
      isActive: isActive ?? this.isActive,
    );
  }
}
