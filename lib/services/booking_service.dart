// Alur status:
//   awaiting_payment (tanggal terkunci, 30 menit, ada Virtual Account)
//     -> pending      (bukti bayar/DP diunggah, masuk antrian admin)
//     -> confirmed    (admin, berurutan: yang pesan lebih dulu diproses dulu)
//     -> rejected     (admin)
//   awaiting_payment -> cancelled (user batal / waktu habis)
//
// Seluruh aturan (kunci tanggal, antrian, harga) dijaga di server PHP + MySQL,
// jadi tidak bisa dilewati dari aplikasi.

import 'dart:typed_data';

import '../core/format.dart';
import '../data/api.dart';

class SlotTakenException implements Exception {
  SlotTakenException(this.date);
  final DateTime date;

  @override
  String toString() => 'Tanggal ${tanggal(date)} sudah dipesan';
}

class BookingService {
  final _api = Api.instance;

  // ------------------------------------------------------- sisi pengguna

  /// Tanggal terisi untuk kalender user.
  Future<Set<DateTime>> bookedDates(String homestayId) =>
      _api.bookedDates(homestayId);

  /// Pesan homestay. Semua malam dikunci sekaligus di server: gagal semua atau berhasil semua.
  Future<String> createHomestayBooking({
    required String homestayId,
    required DateTime checkIn,
    required DateTime checkOut,
    required int guests,
  }) async {
    try {
      return await _api.createHomestayBooking(
          homestayId: homestayId,
          checkIn: checkIn,
          checkOut: checkOut,
          guests: guests);
    } on ApiException catch (e) {
      final d = toDate(e.data?['date']);
      if (e.status == 409 && d != null) throw SlotTakenException(d);
      rethrow;
    }
  }

  /// Pesan tour (tidak mengunci tanggal homestay).
  Future<String> createTourBooking({
    required List<String> destinationIds,
    required int participants,
    required DateTime tourDate,
    required bool withGuide,
  }) =>
      _api.createTourBooking(
          destinationIds: destinationIds,
          participants: participants,
          tourDate: tourDate,
          withGuide: withGuide);

  Future<Map<String, dynamic>> getBooking(String id) => _api.booking(id);

  /// Unggah bukti bayar atau DP. Status jadi pending dan timer berhenti.
  Future<void> submitPayment({
    required String bookingId,
    required Uint8List proof,
    required String type, // 'full' atau 'dp'
  }) =>
      _api.pay(bookingId, proof, type);

  Future<void> cancelByUser(String bookingId, {String? reason}) =>
      _api.cancel(bookingId, reason: reason);

  // --------------------------------------------------------- sisi admin

  /// Konfirmasi hanya untuk antrian pending paling lama (dijaga di server).
  Future<void> confirm(String bookingId) => _api.confirm(bookingId);

  Future<void> reject(String bookingId, {String? reason}) =>
      _api.reject(bookingId, reason: reason);

  Future<void> markCompleted(String bookingId) => _api.complete(bookingId);

  /// Batalkan semua pesanan belum bayar yang sudah lewat waktu.
  Future<int> sweepExpired() => _api.sweep();

  /// Blokir manual (renovasi, dipakai pribadi). Rentang [from, to).
  Future<void> blockDates({
    required String homestayId,
    required DateTime from,
    required DateTime to,
    String note = '',
  }) async {
    try {
      await _api.block(homestayId, from, to, note);
    } on ApiException catch (e) {
      final d = toDate(e.data?['date']);
      if (e.status == 409 && d != null) throw SlotTakenException(d);
      rethrow;
    }
  }

  Future<void> unblockDay(String homestayId, DateTime day) =>
      _api.unblock(homestayId, dateOnly(day));
}
