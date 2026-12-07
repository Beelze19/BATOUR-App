import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/booking_text.dart';
import '../../core/format.dart';
import '../../core/status.dart';
import '../../core/ui.dart';
import '../../data/api.dart';
import '../../widgets/poll_builder.dart';
import 'payment_screen.dart';
import '../../core/app_colors.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _filter = 'Semua';

  bool _match(String status) {
    switch (_filter) {
      case 'Aktif':
        return const [
          BookingStatus.awaitingPayment,
          BookingStatus.pending,
          BookingStatus.confirmed
        ].contains(status);
      case 'Selesai':
        return status == BookingStatus.completed;
      case 'Batal':
        return const [
          BookingStatus.cancelled,
          BookingStatus.expired,
          BookingStatus.rejected
        ].contains(status);
      default:
        return true;
    }
  }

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
          final docs = [...snap.data!]..sort((a, b) {
              final x = toDate(a['createdAt']) ?? DateTime.now();
              final y = toDate(b['createdAt']) ?? DateTime.now();
              return y.compareTo(x); // terbaru di atas
            });
          final shown =
              docs.where((d) => _match(effectiveStatus(d))).toList();

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text('Pesanan saya',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: ['Semua', 'Aktif', 'Selesai', 'Batal']
                    .map((f) => ChoiceChip(
                          label: Text(f),
                          selected: _filter == f,
                          onSelected: (_) => setState(() => _filter = f),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 12),
              if (shown.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Belum ada pesanan.',
                      textAlign: TextAlign.center),
                ),
              ...shown.map((d) {
                final b = d;
                final status = effectiveStatus(b);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => PaymentScreen(bookingId: d['id'] as String))),
                    child: Panel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(bookingTitle(b),
                                    style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700)),
                              ),
                              StatusChip(status),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(bookingDetail(b),
                              style: TextStyle(
                                  fontSize: 13, color: context.c.muted)),
                          Text('Total ${rupiah(b['totalPrice'] as num)}',
                              style: const TextStyle(fontSize: 13)),
                          if (status == BookingStatus.awaitingPayment)
                            const Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: Text('Ketuk untuk membayar',
                                  style: TextStyle(
                                      color: kCoral,
                                      fontWeight: FontWeight.w700)),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
