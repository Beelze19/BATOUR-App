import 'package:flutter/material.dart';

import '../../core/booking_text.dart';
import '../../core/format.dart';
import '../../core/status.dart';
import '../../core/ui.dart';
import '../../services/booking_service.dart';
import '../../widgets/poll_builder.dart';
import '../../core/app_colors.dart';

/// Admin melihat bukti pembayaran (bisa di-zoom) dan memutuskan.
class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({super.key, required this.bookingId});
  final String bookingId;

  @override
  Widget build(BuildContext context) {
    final service = BookingService();
    return Scaffold(
      appBar: AppBar(title: const Text('Bukti pembayaran')),
      body: PollBuilder<Map<String, dynamic>>(
        fetch: () => service.getBooking(bookingId),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Gagal memuat: ${snap.error}'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final b = snap.data!;
          final status = (b['status'] as String?) ?? '';
          final proofUrl = b['paymentProofUrl'] as String?;
          final paidAt = toDate(b['paidAt']);

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (proofUrl == null)
                const Panel(
                    child: Text('Pengguna belum mengunggah bukti pembayaran.'))
              else
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: InteractiveViewer(
                    child: Image.network(
                      proofUrl,
                      fit: BoxFit.contain,
                      loadingBuilder: (context, child, progress) =>
                          progress == null
                              ? child
                              : const SizedBox(
                                  height: 260,
                                  child: Center(
                                      child: CircularProgressIndicator())),
                      errorBuilder: (_, __, ___) => const Panel(
                          child: Text('Gagal memuat bukti pembayaran.')),
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              Panel(
                child: Column(
                  children: [
                    KV('Status', statusLabel(status)),
                    KV('Pemesan', '${b['userName'] ?? '-'}'),
                    KV('Pesanan', bookingTitle(b)),
                    KV('Detail', bookingDetail(b)),
                    KV('Nomor VA', formatVa('${b['vaNumber'] ?? '-'}')),
                    KV('Jenis',
                        b['paymentType'] == 'dp' ? 'DP' : (b['paymentType'] == 'full' ? 'Bayar penuh' : '-')),
                    KV('Nominal dibayar',
                        b['paidAmount'] == null ? '-' : rupiah(b['paidAmount'] as num)),
                    KV('Total pesanan', rupiah(b['totalPrice'] as num)),
                    KV('Waktu unggah', paidAt == null ? '-' : tanggalJam(paidAt)),
                  ],
                ),
              ),
              if (status == BookingStatus.pending) ...[
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => runSafe(
                      context, () => service.confirm(bookingId),
                      success: 'Pesanan dikonfirmasi'),
                  child: const Text('Konfirmasi'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      foregroundColor: context.c.danger,
                      side: BorderSide(color: context.c.danger)),
                  onPressed: () async {
                    final reason =
                        await askText(context, 'Tolak pesanan', 'Alasan');
                    if (reason == null || !context.mounted) return;
                    await runSafe(
                        context,
                        () => service.reject(bookingId,
                            reason: reason.isEmpty ? null : reason),
                        success: 'Pesanan ditolak, tanggal dilepas');
                  },
                  child: const Text('Tolak'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
