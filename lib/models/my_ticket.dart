import '../utils/format.dart';

// Satu baris di "Tiket Saya": satu tiket terbit, atau satu pesanan yang belum dibayar.
class MyTicket {
  final String? code; // kode unik; null selama belum dibayar
  final String status; // pending | paid | used | expired | cancelled
  final String ticketName, orderCode, bookingCode, visitDate, usedAt;
  final String scheduleName, scheduleDate, startTime, endTime;
  final String? orderId; // ada setelah patch backend
  final double? totalAmount;
  final DateTime? expiresAt;

  const MyTicket({
    required this.code,
    required this.status,
    required this.ticketName,
    required this.orderCode,
    required this.bookingCode,
    required this.visitDate,
    required this.usedAt,
    required this.scheduleName,
    required this.scheduleDate,
    required this.startTime,
    required this.endTime,
    this.orderId,
    this.totalAmount,
    this.expiresAt,
  });

  bool get hasCode => code != null;
  bool get isPending => status == 'pending';

  // Tanggal jadwal (tanggal murni) lebih aman daripada timestamp kunjungan.
  String get dateLabel => Fmt.dateLong(scheduleDate.isNotEmpty ? scheduleDate : visitDate);

  String get sessionLabel =>
      scheduleName.isEmpty ? '' : '$scheduleName · ${Fmt.time(startTime)}–${Fmt.time(endTime)}';

  factory MyTicket.fromJson(Map<String, dynamic> j) {
    final raw = j['schedule'];
    final sch = raw is Map<String, dynamic> ? raw : const <String, dynamic>{};
    final code = str(j['ticketCode']);
    final oid = str(j['orderId']);
    final total = j['totalAmount'];
    return MyTicket(
      code: code.isEmpty ? null : code,
      status: str(j['status']),
      ticketName: str(j['ticketName'], 'Ticket'),
      orderCode: str(j['orderCode']),
      bookingCode: str(j['bookingCode']),
      visitDate: str(j['visitDate']),
      usedAt: str(j['usedAt']),
      scheduleName: str(sch['name']),
      scheduleDate: str(sch['date']),
      startTime: str(sch['startTime']),
      endTime: str(sch['endTime']),
      orderId: oid.isEmpty ? null : oid,
      totalAmount: total == null ? null : toDouble(total),
      expiresAt: DateTime.tryParse(str(j['expiresAt']))?.toLocal(),
    );
  }
}