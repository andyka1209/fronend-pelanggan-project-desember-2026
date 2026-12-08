import '../utils/format.dart';

class PoolBooking {
  final String id, requestCode, status, bookingDate, startTime, endTime;
  final String scheduleName, notes, rejectionReason;
  final int participants;
  final double price;
  final String? orderId; // terisi setelah admin menyetujui

  const PoolBooking({
    required this.id,
    required this.requestCode,
    required this.status,
    required this.bookingDate,
    required this.startTime,
    required this.endTime,
    required this.scheduleName,
    required this.notes,
    required this.rejectionReason,
    required this.participants,
    required this.price,
    this.orderId,
  });

  String get timeRange => '${Fmt.time(startTime)} – ${Fmt.time(endTime)}';

  factory PoolBooking.fromJson(Map<String, dynamic> j) {
    final oid = str(j['orderId']);
    return PoolBooking(
      id: str(j['id']),
      requestCode: str(j['requestCode']),
      status: str(j['status']),
      bookingDate: str(j['bookingDate']),
      startTime: str(j['startTime']),
      endTime: str(j['endTime']),
      scheduleName: str(j['scheduleName']),
      notes: str(j['notes']),
      rejectionReason: str(j['rejectionReason']),
      participants: toInt(j['participantCount']),
      price: toDouble(j['price']),
      orderId: oid.isEmpty ? null : oid,
    );
  }
}