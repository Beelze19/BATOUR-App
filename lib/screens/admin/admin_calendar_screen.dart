import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/status.dart';
import '../../core/ui.dart';
import '../../data/api.dart';
import '../../models/models.dart';
import '../../services/booking_service.dart';
import '../../widgets/poll_builder.dart';
import '../../core/app_colors.dart';

/// Admin melihat kamar mana yang tersedia / terisi pada tanggal tertentu,
/// dan bisa memblokir tanggal (renovasi, dipakai pribadi).
class AdminCalendarScreen extends StatefulWidget {
  const AdminCalendarScreen({super.key});

  @override
  State<AdminCalendarScreen> createState() => _AdminCalendarScreenState();
}

class _AdminCalendarScreenState extends State<AdminCalendarScreen> {
  final _service = BookingService();
  String? _branchId;
  DateTime _date = dateOnly(DateTime.now());

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (d != null) setState(() => _date = dateOnly(d));
  }

  Future<void> _block(Homestay h) async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: dateOnly(now),
      lastDate: DateTime(now.year + 2),
      helpText: 'Pilih tanggal yang diblokir (termasuk tanggal akhir)',
    );
    if (range == null || !mounted) return;
    final note = await askText(context, 'Catatan (opsional)', 'Misal: renovasi');
    if (!mounted) return;
    await runSafe(
      context,
      () => _service.blockDates(
        homestayId: h.id,
        from: range.start,
        to: nextDay(range.end), // tanggal akhir ikut diblokir
        note: note ?? '',
      ),
      success: 'Tanggal diblokir',
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: PollBuilder<List<Map<String, dynamic>>>(
        fetch: Api.instance.branches,
        builder: (context, bs) {
          if (!bs.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final branches = bs.data!.map(Branch.fromMap).toList()
            ..sort((a, b) => a.name.compareTo(b.name));
          if (branches.isEmpty) {
            return const Center(
                child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                        'Belum ada cabang. Isi data contoh di Dashboard.',
                        textAlign: TextAlign.center)));
          }
          final branch = branches.firstWhere((b) => b.id == _branchId,
              orElse: () => branches.first);

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text('Ketersediaan kamar',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: branches
                    .map((b) => ChoiceChip(
                          label: Text(b.name),
                          selected: b.id == branch.id,
                          onSelected: (_) => setState(() => _branchId = b.id),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today, size: 18),
                label: Text('Lihat tanggal: ${tanggal(_date)}'),
              ),
              const SizedBox(height: 12),
              PollBuilder<List<Map<String, dynamic>>>(
                watchKey: branch.id,
                fetch: () => Api.instance.homestays(branchId: branch.id),
                builder: (context, hs) {
                  if (!hs.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final rooms = hs.data!.map(Homestay.fromMap).toList()
                    ..sort((a, b) => a.name.compareTo(b.name));
                  if (rooms.isEmpty) {
                    return const Text('Belum ada kamar di cabang ini.');
                  }
                  return PollBuilder<List<Map<String, dynamic>>>(
                    watchKey: _date,
                    fetch: () => Api.instance.locksOn(_date),
                    builder: (context, ls) {
                      final locks = <String, Map<String, dynamic>>{
                        for (final l in ls.data ?? const <Map<String, dynamic>>[])
                          l['homestayId'] as String: l,
                      };
                      return Column(
                        children: rooms
                            .map((r) => _RoomStatusCard(
                                  room: r,
                                  date: _date,
                                  lock: locks[r.id],
                                  service: _service,
                                  onBlock: () => _block(r),
                                ))
                            .toList(),
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 8),
              Text(
                'Kamar Pending, Terkonfirmasi, atau Diblokir tidak bisa dipilih pengguna pada tanggal tersebut.',
                style: TextStyle(fontSize: 12, color: context.c.muted),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RoomStatusCard extends StatelessWidget {
  const _RoomStatusCard({
    required this.room,
    required this.date,
    required this.lock,
    required this.service,
    required this.onBlock,
  });

  final Homestay room;
  final DateTime date;
  final Map<String, dynamic>? lock;
  final BookingService service;
  final VoidCallback onBlock;

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (context) {
        final lock = this.lock;
        final status = lock?['status'] as String?;
        final who = (lock?['userName'] as String?) ?? '';
        final note = (lock?['note'] as String?) ?? '';

        Widget chip;
        String subtitle;
        if (lock == null) {
          chip = _chip('Tersedia', const Color(0xFFCFE5E8),
              const Color(0xFF07484F));
          subtitle = 'Kosong, bisa dipesan pengguna';
        } else if (status == BookingStatus.blocked) {
          chip = _chip('Diblokir', const Color(0xFFE3DED2),
              const Color(0xFF4A4A4A));
          subtitle = note.isEmpty ? 'Diblokir admin' : 'Diblokir: $note';
        } else if (status == BookingStatus.confirmed) {
          chip = _chip('Terkonfirmasi', kTeal, Colors.white);
          subtitle = who;
        } else if (status == BookingStatus.pending) {
          chip = _chip('Pending', const Color(0xFFF6D9A8),
              const Color(0xFF4A2E00));
          subtitle = '$who · menunggu konfirmasi';
        } else {
          chip = _chip('Menunggu bayar', const Color(0xFFF6D9A8),
              const Color(0xFF4A2E00));
          subtitle = '$who · belum bayar';
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(room.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700)),
                          Text(subtitle,
                              style: TextStyle(
                                  fontSize: 13, color: context.c.muted)),
                        ],
                      ),
                    ),
                    chip,
                  ],
                ),
                const SizedBox(height: 8),
                if (lock == null)
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44)),
                    onPressed: onBlock,
                    child: const Text('Blokir tanggal'),
                  ),
                if (status == BookingStatus.blocked)
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44)),
                    onPressed: () => runSafe(context,
                        () => service.unblockDay(room.id, date),
                        success: 'Blokir dibuka untuk tanggal ini'),
                    child: const Text('Buka blokir tanggal ini'),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _chip(String text, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
        child: Text(text,
            style: TextStyle(
                color: fg, fontSize: 12, fontWeight: FontWeight.w700)),
      );
}
