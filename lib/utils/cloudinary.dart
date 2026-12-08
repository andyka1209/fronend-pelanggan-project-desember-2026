
/// Optimasi URL gambar Cloudinary.
///
/// - c_fill: menyesuaikan gambar dengan ukuran yang ditentukan.
/// - w: lebar gambar.
/// - h: tinggi gambar.
/// - q_auto: kualitas gambar otomatis.
///
/// URL non-Cloudinary dikembalikan tanpa perubahan.
String cld(
  String url, {
  int? w,
  int? h,
}) {
  const marker = '/upload/';

  // Pastikan URL berasal dari Cloudinary.
  if (!url.contains('res.cloudinary.com') ||
      !url.contains(marker)) {
    return url;
  }

  // Susun transformasi gambar.
  final transformations = [
    'c_fill',
    if (w != null) 'w_$w',
    if (h != null) 'h_$h',
    'q_auto',
  ].join(',');

  // Sisipkan transformasi setelah /upload/.
  return url.replaceFirst(
    marker,
    '$marker$transformations/',
  );
}
