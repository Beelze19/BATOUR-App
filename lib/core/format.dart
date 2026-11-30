import 'package:intl/intl.dart';

final NumberFormat _rp =
    NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

String rupiah(num v) => _rp.format(v);
String tanggal(DateTime d) => DateFormat('d MMM yyyy', 'id_ID').format(d);
String tanggalJam(DateTime d) =>
    DateFormat('d MMM yyyy, HH.mm', 'id_ID').format(d);

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime nextDay(DateTime d) => DateTime(d.year, d.month, d.day + 1);
/// Membaca tanggal dari JSON server.
/// "2026-12-01" dibaca sebagai tanggal lokal, "....Z" (UTC) diubah ke waktu lokal.
DateTime? toDate(dynamic v) {
  if (v is DateTime) return v;
  if (v is String && v.isNotEmpty) {
    final d = DateTime.tryParse(v);
    if (d == null) return null;
    return d.isUtc ? d.toLocal() : d;
  }
  return null;
}

/// Tanggal untuk dikirim ke server: "2026-12-01".
String ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${_two(d.month)}-${_two(d.day)}';

String _two(int n) => n.toString().padLeft(2, '0');

/// Durasi jadi "mm:ss" (tidak pernah negatif).
String mmss(Duration d) {
  final s = d.isNegative ? 0 : d.inSeconds;
  return '${_two(s ~/ 60)}:${_two(s % 60)}';
}

/// "8808263104729958" jadi "8808 2631 0472 9958".
String formatVa(String va) {
  final b = StringBuffer();
  for (var i = 0; i < va.length; i++) {
    if (i > 0 && i % 4 == 0) b.write(' ');
    b.write(va[i]);
  }
  return b.toString();
}
