import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/booking_text.dart';
import '../../core/format.dart';
import '../../core/status.dart';
import '../../core/ui.dart';
import '../../data/api.dart';
import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/booking_service.dart';
import '../../services/seed.dart';
import '../../widgets/poll_builder.dart';
import '../../widgets/theme_mode_picker.dart';
import 'order_detail_screen.dart';
import '../../core/app_colors.dart';

typedef _Rows = List<Map<String, dynamic>>;

/// Semua data dashboard diambil sekaligus dari server.
class _DashData {
  _DashData(this.bookings, this.branches, this.homestays, this.locksToday);
  final _Rows bookings;
  final _Rows branches;
  final _Rows homestays;
  final _Rows locksToday;
}

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _service = BookingService();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _sweep();
    // Bersihkan pesanan kedaluwarsa tiap menit selama panel admin terbuka.
    // (Server juga membersihkannya otomatis setiap data dimuat.)
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _sweep());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _sweep() async {
    try {
      await _service.sweepExpired();
    } catch (_) {}
  }

  Future<_DashData> _fetch() async {
    final api = Api.instance;
    final r = await Future.wait<_Rows>([
      api.bookings(),
      api.branches(),
      api.homestays(),
      api.locksOn(dateOnly(DateTime.now())),
    ]);
    return _DashData(r[0], r[1], r[2], r[3]);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: PollBuilder<_DashData>(
        fetch: _fetch,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Gagal memuat: ${snap.error}'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snap.data!;
          final docs = data.bookings;
          final now = DateTime.now();
          final today = dateOnly(now);

          final pending = docs
              .where((b) => b['status'] == BookingStatus.pending)
              .toList()
            ..sort((a, b) {
              final x = toDate(a['createdAt']) ?? now;
              final y = toDate(b['createdAt']) ?? now;
              return x.compareTo(y);
            });
          final todayCount = docs.where((b) {
            final c = toDate(b['createdAt']);
            return c != null && dateOnly(c) == today;
          }).length;
          num revenue = 0;
          for (final b in docs) {
            final c = toDate(b['createdAt']);
            final st = b['status'];
            if ((st == BookingStatus.confirmed ||
                    st == BookingStatus.completed) &&
                c != null &&
                c.year == now.year &&
                c.month == now.month) {
              revenue += (b['paidAmount'] as num?) ?? 0;
            }
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Dashboard',
                        style: TextStyle(
                            fontSize: 24, fontWeight: FontWeight.w800)),
                  ),
                  const ThemeModeButton(),
                  IconButton(
                    tooltip: 'Keluar',
                    icon: const Icon(Icons.logout),
                    onPressed: () async {
                      if (await askConfirm(context, 'Keluar?',
                          'Anda akan keluar dari panel admin.',
                          yes: 'Keluar')) {
                        await AuthService().signOut();
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.9,
                children: [
                  _stat('${pending.length}', 'Perlu dikonfirmasi'),
                  _stat('$todayCount', 'Pesanan hari ini'),
                  _stat(rupiah(revenue), 'Pendapatan bulan ini'),
                  _stat('${data.locksToday.length} dari ${data.homestays.length}',
                      'Kamar terisi hari ini'),
                ],
              ),
              const SizedBox(height: 14),
              _Occupancy(
                branches: data.branches,
                homestays: data.homestays,
                locks: data.locksToday,
              ),
              const SizedBox(height: 14),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Antrian teratas',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    if (pending.isEmpty)
                      const Text('Tidak ada pesanan yang menunggu.')
                    else ...[
                      Text(
                          'Antrian #1 · dipesan ${tanggalJam(toDate(pending.first['createdAt']) ?? now)}',
                          style: TextStyle(
                              color: context.c.teal, fontWeight: FontWeight.w700)),
                      Text(
                          '${pending.first['userName'] ?? ''} · ${bookingTitle(pending.first)}'),
                      const SizedBox(height: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(44)),
                        onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => OrderDetailScreen(
                                    bookingId: pending.first['id'] as String))),
                        child: const Text('Periksa bukti pembayaran'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (data.branches.isEmpty)
                OutlinedButton(
                  onPressed: () => runSafe(context, Seed.run,
                      success: 'Data contoh berhasil diisi'),
                  child: const Text('Isi data contoh (3 cabang, kamar, destinasi)'),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _stat(String value, String label) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: context.c.surface, borderRadius: BorderRadius.circular(14)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              child: Text(value,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w800)),
            ),
            Text(label,
                style: TextStyle(fontSize: 12, color: context.c.muted)),
          ],
        ),
      );
}

/// Batang keterisian per cabang.
class _Occupancy extends StatelessWidget {
  const _Occupancy({
    required this.branches,
    required this.homestays,
    required this.locks,
  });
  final _Rows branches;
  final _Rows homestays;
  final _Rows locks;

  @override
  Widget build(BuildContext context) {
    final bs = branches.map(Branch.fromMap).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final rooms = homestays.map(Homestay.fromMap).toList();
    final usedIds = locks.map((l) => l['homestayId']).toSet();

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Keterisian kamar hari ini',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (bs.isEmpty) const Text('Belum ada cabang.'),
          ...bs.map((b) {
            final mine = rooms.where((r) => r.branchId == b.id).toList();
            final used = mine.where((r) => usedIds.contains(r.id)).length;
            final ratio = mine.isEmpty ? 0.0 : used / mine.length;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  SizedBox(width: 70, child: Text(b.name)),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 10,
                        backgroundColor: context.c.placeholder,
                        color: context.c.teal,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text('$used/${mine.length}'),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
