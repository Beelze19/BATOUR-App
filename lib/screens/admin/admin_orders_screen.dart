import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/booking_text.dart';
import '../../core/format.dart';
import '../../core/status.dart';
import '../../core/ui.dart';
import '../../data/api.dart';
import '../../services/booking_service.dart';
import '../../widgets/poll_builder.dart';
import 'order_detail_screen.dart';
import '../../core/app_colors.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  final _service = BookingService();
  String _tab = 'Menunggu';

  static const _tabs = {
    'Menunggu': [BookingStatus.pending],
    'Dikonfirmasi': [BookingStatus.confirmed],
    'Selesai': [BookingStatus.completed],
    'Ditolak/Batal': [BookingStatus.rejected, BookingStatus.cancelled],
  };

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: PollBuilder<List<Map<String, dynamic>>>(
        fetch: Api.instance.bookings,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Gagal memuat: ${snap.error}'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final now = DateTime.now();
          final docs = snap.data!.where((d) {
            return _tabs[_tab]!.contains(d['status']);
          }).toList()
            ..sort((a, b) {
              final x = toDate(a['createdAt']) ?? now;
              final y = toDate(b['createdAt']) ?? now;
              // antrian: terlama di atas; tab lain: terbaru di atas
              return _tab == 'Menunggu' ? x.compareTo(y) : y.compareTo(x);
            });

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text('Pesanan',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: _tabs.keys
                    .map((t) => ChoiceChip(
                          label: Text(t),
                          selected: _tab == t,
                          onSelected: (_) => setState(() => _tab = t),
                        ))
                    .toList(),
              ),
              if (_tab == 'Menunggu')
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFCFE5E8),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Hanya pesanan yang sudah dibayar atau DP yang masuk antrian. Urutan mengikuti waktu pesan, terlama lebih dulu. Hanya antrian teratas yang bisa dikonfirmasi.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF07484F)),
                  ),
                ),
              const SizedBox(height: 12),
              if (docs.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Tidak ada pesanan.', textAlign: TextAlign.center),
                ),
              for (var i = 0; i < docs.length; i++)
                _OrderCard(
                  booking: docs[i],
                  queueNo: _tab == 'Menunggu' ? i + 1 : null,
                  service: _service,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard(
      {required this.booking, required this.queueNo, required this.service});
  final Map<String, dynamic> booking;
  final int? queueNo;
  final BookingService service;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final status = (b['status'] as String?) ?? '';
    final created = toDate(b['createdAt']);
    final isFirst = queueNo == 1;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text('${b['userName'] ?? '-'}',
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700)),
                ),
                StatusChip(status),
              ],
            ),
            if (queueNo != null)
              Text(
                  'Antrian #$queueNo · dipesan ${created == null ? '-' : tanggalJam(created)}',
                  style: TextStyle(
                      color: isFirst ? context.c.teal : context.c.muted,
                      fontWeight: FontWeight.w700,
                      fontSize: 13)),
            const SizedBox(height: 4),
            Text('${bookingTitle(b)} · ${bookingDetail(b)}',
                style: const TextStyle(fontSize: 13)),
            Text(
                'Total ${rupiah(b['totalPrice'] as num)}'
                '${b['paidAmount'] != null ? ' · dibayar ${rupiah(b['paidAmount'] as num)}' : ''}',
                style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44)),
                  onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => OrderDetailScreen(bookingId: (b['id'] as String)))),
                  child: const Text('Lihat bukti pembayaran'),
                ),
                if (status == BookingStatus.pending) ...[
                  FilledButton(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 44)),
                    onPressed: isFirst
                        ? () => runSafe(context, () => service.confirm((b['id'] as String)),
                            success: 'Pesanan dikonfirmasi')
                        : null,
                    child: Text(isFirst ? 'Konfirmasi' : 'Menunggu #1'),
                  ),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        foregroundColor: context.c.danger,
                        side: BorderSide(color: context.c.danger)),
                    onPressed: () async {
                      final reason =
                          await askText(context, 'Tolak pesanan', 'Alasan');
                      if (reason == null || !context.mounted) return;
                      await runSafe(
                          context,
                          () => service.reject((b['id'] as String),
                              reason: reason.isEmpty ? null : reason),
                          success: 'Pesanan ditolak, tanggal dilepas');
                    },
                    child: const Text('Tolak'),
                  ),
                ],
                if (status == BookingStatus.confirmed)
                  FilledButton(
                    style:
                        FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                    onPressed: () => runSafe(
                        context, () => service.markCompleted((b['id'] as String)),
                        success: 'Ditandai selesai'),
                    child: const Text('Tandai selesai'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
