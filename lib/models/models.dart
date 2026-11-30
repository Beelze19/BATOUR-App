/// Daftar foto mentah dari server: [{id, url}, ...]. Indeks 0 = sampul.
List<Map<String, dynamic>> rawPhotos(Map<String, dynamic>? data) =>
    ((data?['photos'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

List<String> photoUrls(Map<String, dynamic>? data) =>
    rawPhotos(data).map((p) => p['url'] as String).toList();

class Destination {
  Destination({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.openHours,
    required this.price,
    required this.active,
    required this.photos,
  });

  final String id;
  final String name;
  final String category;
  final String description;
  final String openHours;
  final num price;
  final bool active;
  final List<String> photos;

  String? get cover => photos.isEmpty ? null : photos.first;

  factory Destination.fromMap(Map<String, dynamic> d) => Destination(
        id: d['id'] as String,
        name: (d['name'] as String?) ?? '',
        category: (d['category'] as String?) ?? '',
        description: (d['description'] as String?) ?? '',
        openHours: (d['openHours'] as String?) ?? '',
        price: (d['price'] as num?) ?? 0,
        active: (d['active'] as bool?) ?? true,
        photos: photoUrls(d),
      );
}

class Homestay {
  Homestay({
    required this.id,
    required this.branchId,
    required this.name,
    required this.price,
    required this.capacity,
    required this.facilities,
    required this.active,
    required this.photos,
  });

  final String id;
  final String branchId;
  final String name;
  final num price;
  final int capacity;
  final List<String> facilities;
  final bool active;
  final List<String> photos;

  String? get cover => photos.isEmpty ? null : photos.first;

  factory Homestay.fromMap(Map<String, dynamic> d) => Homestay(
        id: d['id'] as String,
        branchId: (d['branchId'] as String?) ?? '',
        name: (d['name'] as String?) ?? '',
        price: (d['pricePerNight'] as num?) ?? 0,
        capacity: (d['capacity'] as num?)?.toInt() ?? 1,
        facilities: ((d['facilities'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        active: (d['active'] as bool?) ?? true,
        photos: photoUrls(d),
      );
}

class Branch {
  Branch({required this.id, required this.name, required this.address});
  final String id;
  final String name;
  final String address;

  factory Branch.fromMap(Map<String, dynamic> d) => Branch(
        id: d['id'] as String,
        name: (d['name'] as String?) ?? '',
        address: (d['address'] as String?) ?? '',
      );
}
