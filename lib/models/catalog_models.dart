import '../utils/format.dart';

class CategoryItem {
  final String id, name, slug, description;
  const CategoryItem({required this.id, required this.name, required this.slug, required this.description});

  factory CategoryItem.fromJson(Map<String, dynamic> j) => CategoryItem(
        id: str(j['id']),
        name: str(j['name']),
        slug: str(j['slug']),
        description: str(j['description']),
      );
}

class TicketItem {
  final String id, categoryId, name, description, validFrom, validUntil;
  final double price;
  final int stock;
  final String? imageUrl;
  const TicketItem({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.description,
    required this.price,
    required this.stock,
    required this.validFrom,
    required this.validUntil,
    this.imageUrl,
  });

  factory TicketItem.fromJson(Map<String, dynamic> j) {
    final img = str(j['imageUrl']);
    return TicketItem(
      id: str(j['id']),
      categoryId: str(j['categoryId']),
      name: str(j['name']),
      description: str(j['description']),
      price: toDouble(j['price']),
      stock: toInt(j['stock']),
      validFrom: str(j['validFrom']),
      validUntil: str(j['validUntil']),
      imageUrl: img.isEmpty ? null : img,
    );
  }
}

// Di respons namanya `name` (saat admin mengirim: `sessionName`).
class ScheduleItem {
  final String id, name, scheduleDate, startTime, endTime;
  final int capacity, booked, available;
  final double rentalPrice;
  const ScheduleItem({
    required this.id,
    required this.name,
    required this.scheduleDate,
    required this.startTime,
    required this.endTime,
    required this.capacity,
    required this.booked,
    required this.available,
    required this.rentalPrice,
  });

  bool get rentable => rentalPrice > 0;

  factory ScheduleItem.fromJson(Map<String, dynamic> j) {
    final cap = toInt(j['capacity']);
    final booked = toInt(j['bookedCapacity']);
    return ScheduleItem(
      id: str(j['id']),
      name: str(j['name']),
      scheduleDate: str(j['scheduleDate']),
      startTime: str(j['startTime']),
      endTime: str(j['endTime']),
      capacity: cap,
      booked: booked,
      available: j['availableCapacity'] == null ? cap - booked : toInt(j['availableCapacity']),
      rentalPrice: toDouble(j['rentalPrice']),
    );
  }
}