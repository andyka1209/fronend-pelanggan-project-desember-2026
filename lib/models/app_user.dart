// lib/models/app_user.dart
// Data akun yang sedang login (objek `user` dari /auth/login dan /auth/me).
class AppUser {
  final String id;
  final String name;
  final String email;
  final String role; // 'customer' atau 'admin'
  final String status;
  final String createdAt;
  final String? phone;
  final String? address;
  final String? avatarUrl; // foto profil dari Cloudinary; null = pakai inisial

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    this.createdAt = '',
    this.phone,
    this.address,
    this.avatarUrl,
  });

  String get firstName {
    final parts = name.trim().split(' ');
    return parts.isEmpty || parts.first.isEmpty ? name : parts.first;
  }

  // Inisial untuk avatar bila foto belum ada.
  String get initial {
    final trimmed = name.trim();
    return trimmed.isEmpty ? 'P' : trimmed.substring(0, 1).toUpperCase();
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? '').toString(),
      status: (json['status'] ?? 'active').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
      phone: json['phone']?.toString(),
      address: json['address']?.toString(),
      avatarUrl: json['avatarUrl']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'role': role,
    'status': status,
    'createdAt': createdAt,
    'phone': phone,
    'address': address,
    'avatarUrl': avatarUrl,
  };
}
