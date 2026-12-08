// Data kolam yang tidak ada di backend. Kosong = bagian itu disembunyikan.
class PoolInfo {
  static const String address = ''; // contoh: 'Jl. Contoh No. 1, Kota Contoh'
  static const String contactName = ''; // nama pengelola; kosong = pakai 'Pengelola kolam'
  static const String contactRole = 'Pengelola kolam';
  // Nomor dalam format internasional tanpa tanda +, mis. 6281234567890
  static const String contactPhone = '';

  static bool get hasContact => contactPhone.isNotEmpty;
}