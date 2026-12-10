String str(dynamic v, [String def = '']) => v == null ? def : v.toString();

int toInt(dynamic v) {
  if (v is num) return v.toInt();
  return int.tryParse(str(v)) ?? 0;
}

// Backend mengirim uang sebagai teks ("25000.00"), jadi harus diurai.
double toDouble(dynamic v) {
  if (v is num) return v.toDouble();
  return double.tryParse(str(v)) ?? 0;
}

class Fmt {
  static const _days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String two(int n) => n.toString().padLeft(2, '0');

  static String dayShort(DateTime d) => _days[d.weekday - 1];
  static String monthShort(DateTime d) => _months[d.month - 1];

  // "25000.00" -> "Rp 25.000"
  static String rupiah(dynamic v) {
    final n = toDouble(v).round();
    final digits = n.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
      buf.write(digits[i]);
    }
    return '${n < 0 ? '-' : ''}Rp $buf';
  }

  static String ymd(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';

  static DateTime? _parse(dynamic v) => _parseAt(v, local: true);

  static DateTime? _parseAt(dynamic v, {required bool local}) {
    final t = str(v);
    if (t.isEmpty) return null;
    final d = DateTime.tryParse(t);
    if (d == null) return null;
    return local ? d.toLocal() : d;
  }

  // Tanggal kalender (YYYY-MM-DD atau DateTime) tanpa ubah zona: tanggal sesi
  // adalah tanggal lokal kolam, bukan instan UTC. "2026-12-07" harus tetap
  // tampil "Sen, 7 Des 2026" di perangkat mana pun.
  static String dateDay(dynamic v) {
    final d = _parseAt(v, local: false);
    if (d == null) return str(v, '-');
    return '${_days[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]} ${d.year}';
  }

  // "Sen, 7 Des 2026"
  static String dateLong(dynamic v) {
    final d = _parse(v);
    if (d == null) return str(v, '-');
    return '${_days[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]} ${d.year}';
  }

  static String dateTime(dynamic v) {
    final d = _parse(v);
    if (d == null) return str(v, '-');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }

  // "06:00:00" -> "06:00"
  static String time(dynamic v) {
    final t = str(v);
    return t.length >= 5 ? t.substring(0, 5) : t;
  }
}

// Aturan isian; sama dengan aturan backend supaya tidak ditolak di server.
class Validators {
  static String? name(String? v) =>
      (v ?? '').trim().length >= 2 ? null : 'Name must be at least 2 characters';

  static String? email(String? v) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim())
      ? null
      : 'Invalid email format';

  static String? phone(String? v) =>
      RegExp(r'^[+]?[0-9\s-]{8,20}$').hasMatch((v ?? '').trim())
      ? null
      : 'Invalid phone number (8–20 digits)';

  static String? password(String? v) =>
      (v ?? '').length >= 8 ? null : 'Password must be at least 8 characters';
}
