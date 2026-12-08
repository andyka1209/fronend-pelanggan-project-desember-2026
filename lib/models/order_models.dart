import '../utils/format.dart';

class IssuedTicket {
  final String code;
  final String status;
  final String visitDate;
  const IssuedTicket({required this.code, required this.status, required this.visitDate});

  factory IssuedTicket.fromJson(Map<String, dynamic> j) => IssuedTicket(
        code: str(j['ticketCode']),
        status: str(j['status']),
        visitDate: str(j['visitDate']),
      );
}

class PaymentInfo {
  final String status;
  final String method;
  final String paidAt;
  const PaymentInfo({required this.status, required this.method, required this.paidAt});

  factory PaymentInfo.fromJson(Map<String, dynamic> j) =>
      PaymentInfo(status: str(j['status']), method: str(j['method']), paidAt: str(j['paidAt']));

  String get methodLabel {
    switch (method) {
      case 'bank_transfer':
        return 'Transfer bank';
      case 'e_wallet':
        return 'E-wallet';
      case 'card':
        return 'Kartu';
      case 'cash':
        return 'Tunai';
      default:
        return method.isEmpty ? '-' : method;
    }
  }
}

class OrderModel {
  final String id, orderCode, status, itemKind, itemName, visitDate, startTime, endTime;
  final int quantity;
  final double unitPrice, totalAmount;
  final DateTime? expiresAt;
  final List<IssuedTicket> tickets;
  final PaymentInfo? payment;

  const OrderModel({
    required this.id,
    required this.orderCode,
    required this.status,
    required this.itemKind,
    required this.itemName,
    required this.visitDate,
    required this.startTime,
    required this.endTime,
    required this.quantity,
    required this.unitPrice,
    required this.totalAmount,
    required this.expiresAt,
    required this.tickets,
    required this.payment,
  });

  bool get isPending => status == 'pending_payment';
  bool get isPaid => status == 'paid' || status == 'completed';
  bool get isRental => itemKind == 'pool_rental';

  factory OrderModel.fromJson(Map<String, dynamic> j) {
    final tix = j['tickets'];
    final pay = j['payment'];
    return OrderModel(
      id: str(j['id']),
      orderCode: str(j['orderCode']),
      status: str(j['status']),
      itemKind: str(j['itemKind'], 'ticket'),
      itemName: str(j['itemName']),
      visitDate: str(j['visitDate']),
      startTime: str(j['startTime']),
      endTime: str(j['endTime']),
      quantity: toInt(j['quantity']),
      unitPrice: toDouble(j['unitPrice']),
      totalAmount: toDouble(j['totalAmount']),
      expiresAt: DateTime.tryParse(str(j['expiresAt']))?.toLocal(),
      tickets: tix is List
          ? tix.whereType<Map<String, dynamic>>().map(IssuedTicket.fromJson).toList()
          : const [],
      payment: pay is Map<String, dynamic> ? PaymentInfo.fromJson(pay) : null,
    );
  }
}

class PaymentToken {
  final String? redirectUrl;
  const PaymentToken(this.redirectUrl);

  factory PaymentToken.fromJson(Map<String, dynamic> j) {
    final u = str(j['redirectUrl']);
    return PaymentToken(u.isEmpty ? null : u);
  }
}