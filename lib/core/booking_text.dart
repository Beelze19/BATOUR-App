import 'format.dart';

String bookingTitle(Map<String, dynamic> b) {
  if (b['type'] == 'tour') {
    final n = (b['destinationNames'] as List?)?.length ?? 0;
    return 'Tour $n destinasi';
  }
  return (b['homestayName'] as String?) ?? 'Homestay';
}

String bookingDetail(Map<String, dynamic> b) {
  if (b['type'] == 'tour') {
    final d = toDate(b['tourDate']);
    return '${d == null ? '-' : tanggal(d)} · ${b['participants']} peserta';
  }
  final i = toDate(b['checkIn']);
  final o = toDate(b['checkOut']);
  if (i == null || o == null) return '-';
  return '${tanggal(i)} - ${tanggal(o)} · ${b['nights']} malam';
}
