import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_user.dart';
import 'api_service.dart';

// Sesi pelanggan: token JWT + profil yang sedang masuk.
// Token disimpan ApiService (dipakai sebagai header Authorization).
class AuthService {
  static const _profileKey = 'customer_profile';

  static AppUser? _user;
  // Diset saat logout / sesi dicabut, supaya main.dart tidak ikut mengalihkan.
  static bool loggingOut = false;

  // Backend menaikkan token_version: token lama TIDAK berlaku lagi, jadi token
  // baru dari respons WAJIB disimpan. `loggingOut` ditahan agar request lain
  // yang sempat membawa token lama tidak melempar pengguna ke login.
  static Future<void> changePassword({required String current, required String next}) async {
    loggingOut = true;
    try {
      final data = await ApiService.post('/auth/change-password', body: {
        'currentPassword': current,
        'newPassword': next,
        'confirmPassword': next,
      });
      final token = data is Map<String, dynamic> ? data['accessToken'] : null;
      if (token is String && token.isNotEmpty) await ApiService.saveToken(token);
    } finally {
      loggingOut = false;
    }
  }

  static AppUser? get currentUser => _user;
  static bool get isLoggedIn => _user != null;

  static Future<void> login(String email, String password) async {
    final data = await ApiService.post(
      '/auth/login',
      body: {'email': email.trim(), 'password': password},
    );
    await _saveSession(data);
  }

  // Backend hanya menerima name, email, password. Nomor HP opsional dikirim
  // lewat PATCH /auth/me setelah akun dibuat supaya registrasi tetap lolos.
  static Future<void> register({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    await ApiService.post(
      '/auth/register',
      body: {'name': name.trim(), 'email': email.trim(), 'password': password},
    );

    final hp = (phone ?? '').trim();
    if (hp.isEmpty) return;
    // Belum login; setelah login baru profil bisa diperbarui.
    await login(email, password);
    try {
      await ApiService.patch('/auth/me', body: {'phone': hp});
    } catch (_) {
      // Nomor HP gagal tersimpan bukan alasan menggagalkan pendaftaran.
    }
  }

  // Token tersimpan -> muat profil. Profil lama dipakai dulu bila offline.
  static Future<bool> restore() async {
    final token = await ApiService.getToken();
    if (token == null || token.isEmpty) return false;

    _user = await _readProfile();
    try {
      final me = await ApiService.get('/auth/me');
      if (me is Map<String, dynamic>) {
        _user = AppUser.fromJson(me);
        await _writeProfile(_user!);
      }
    } on ApiException catch (e) {
      // 401/403 sudah ditangani ApiService (sesi berakhir); jaringan -> pakai cache.
      if (e.statusCode != null && e.statusCode! >= 400 && e.statusCode! < 500) {
        _user = null;
      }
    } catch (_) {}
    return _user != null;
  }

  // Dipakai layar setelah profil diubah (mis. di Batch 5).
  static Future<void> refreshProfile() async {
    final me = await ApiService.get('/auth/me');
    if (me is Map<String, dynamic>) {
      _user = AppUser.fromJson(me);
      await _writeProfile(_user!);
    }
  }

  // Kirim hanya kolom yang berubah. Nilai null = kosongkan (phone/address).
  static Future<AppUser> updateProfile(Map<String, dynamic> changes) async {
    final data = await ApiService.patch('/auth/me', body: changes);
    final user = AppUser.fromJson(data as Map<String, dynamic>);
    _user = user;
    await _writeProfile(user);
    return user;
  }

  static Future<void> logout() async {
    loggingOut = true;
    try {
      await ApiService.post('/auth/logout');
    } catch (_) {
      // Server tidak terjangkau tetap berarti sesi lokal dihapus.
    } finally {
      await clearSession();
      loggingOut = false;
    }
  }

  // Hapus sesi tanpa memanggil server (dipakai saat token ditolak).
  static Future<void> clearSession() async {
    _user = null;
    await ApiService.clearToken();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_profileKey);
  }

  static Future<void> _saveSession(dynamic data) async {
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        code: 'UNKNOWN',
        message: 'Respons login tidak valid.',
      );
    }
    final token = data['accessToken']?.toString() ?? '';
    if (token.isEmpty) {
      throw const ApiException(
        code: 'UNKNOWN',
        message: 'Respons login tidak valid.',
      );
    }
    await ApiService.saveToken(token);

    final user = data['user'];
    if (user is Map<String, dynamic>) {
      _user = AppUser.fromJson(user);
      await _writeProfile(_user!);
    }
  }

  static Future<AppUser?> _readProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_profileKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw);
      return json is Map<String, dynamic> ? AppUser.fromJson(json) : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _writeProfile(AppUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, jsonEncode(user.toJson()));
  }
}
