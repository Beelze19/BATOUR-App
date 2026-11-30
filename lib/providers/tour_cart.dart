import 'package:flutter/foundation.dart';

import '../core/app_config.dart';
import '../models/models.dart';

/// Keranjang tour: destinasi yang dipilih user + perhitungan harga.
class TourCart extends ChangeNotifier {
  final List<Destination> _items = [];
  int participants = 1;
  DateTime? date;
  bool withGuide = false;

  List<Destination> get items => List.unmodifiable(_items);
  bool contains(String id) => _items.any((d) => d.id == id);

  void toggle(Destination d) {
    if (contains(d.id)) {
      _items.removeWhere((x) => x.id == d.id);
    } else {
      _items.add(d);
    }
    notifyListeners();
  }

  void remove(String id) {
    _items.removeWhere((x) => x.id == id);
    notifyListeners();
  }

  void setParticipants(int v) {
    participants = v.clamp(1, 50);
    notifyListeners();
  }

  void setDate(DateTime? d) {
    date = d;
    notifyListeners();
  }

  void setGuide(bool v) {
    withGuide = v;
    notifyListeners();
  }

  /// Σ harga tiket × jumlah peserta
  num get ticketTotal =>
      _items.fold<num>(0, (s, d) => s + d.price) * participants;
  num get transport => _items.isEmpty ? 0 : AppConfig.transportFee;
  num get guide => (withGuide && _items.isNotEmpty) ? AppConfig.guideFee : 0;
  num get total => ticketTotal + transport + guide;

  void clear() {
    _items.clear();
    participants = 1;
    date = null;
    withGuide = false;
    notifyListeners();
  }
}
