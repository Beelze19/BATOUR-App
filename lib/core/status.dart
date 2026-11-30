import 'package:flutter/material.dart';

import 'format.dart';

class BookingStatus {
  static const awaitingPayment = 'awaiting_payment';
  static const pending = 'pending';
  static const confirmed = 'confirmed';
  static const rejected = 'rejected';
  static const cancelled = 'cancelled';
  static const completed = 'completed';
  static const blocked = 'blocked'; // kunci tanggal oleh admin
  static const expired = 'expired'; // hanya tampilan (waktu bayar habis)
}

/// Status yang ditampilkan. Pesanan yang belum bayar dan sudah lewat
/// waktunya dianggap "expired" walau belum sempat dibatalkan sistem.
String effectiveStatus(Map<String, dynamic> b) {
  final s = (b['status'] as String?) ?? '';
  if (s == BookingStatus.awaitingPayment) {
    final exp = toDate(b['expiresAt']);
    if (exp != null && exp.isBefore(DateTime.now())) {
      return BookingStatus.expired;
    }
  }
  return s;
}

String statusLabel(String s) {
  switch (s) {
    case BookingStatus.awaitingPayment:
      return 'Menunggu bayar';
    case BookingStatus.pending:
      return 'Menunggu konfirmasi';
    case BookingStatus.confirmed:
      return 'Dikonfirmasi';
    case BookingStatus.completed:
      return 'Selesai';
    case BookingStatus.rejected:
      return 'Ditolak';
    case BookingStatus.cancelled:
      return 'Dibatalkan';
    case BookingStatus.expired:
      return 'Waktu habis';
    case BookingStatus.blocked:
      return 'Diblokir';
    default:
      return s;
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final String status;

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    switch (status) {
      case BookingStatus.awaitingPayment:
        bg = const Color(0xFFF6D9A8);
        fg = const Color(0xFF4A2E00);
        break;
      case BookingStatus.pending:
        bg = const Color(0xFFCFE5E8);
        fg = const Color(0xFF07484F);
        break;
      case BookingStatus.confirmed:
      case BookingStatus.completed:
        bg = const Color(0xFF0B6E78);
        fg = Colors.white;
        break;
      case BookingStatus.rejected:
        bg = const Color(0xFFF3D3CA);
        fg = const Color(0xFF8F2B14);
        break;
      default:
        bg = const Color(0xFFE3DED2);
        fg = const Color(0xFF4A4A4A);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Text(statusLabel(status),
          style: TextStyle(
              color: fg, fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }
}
