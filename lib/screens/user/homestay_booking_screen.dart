import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/ui.dart';
import '../../models/models.dart';
import '../../services/booking_service.dart';
import '../../widgets/photo_gallery.dart';
import '../../widgets/poll_builder.dart';
import '../../widgets/range_calendar.dart';
import 'payment_screen.dart';
import '../../core/app_colors.dart';

class HomestayBookingScreen extends StatefulWidget {
  const HomestayBookingScreen(
      {super.key, required this.homestay, required this.branchName});
  final Homestay homestay;
  final String branchName;

  @override
  State<HomestayBookingScreen> createState() => _HomestayBookingScreenState();
}

class _HomestayBookingScreenState extends State<HomestayBookingScreen> {
  final _service = BookingService();
  DateTime? _in;
  DateTime? _out;
  int _guests = 1;
  bool _busy = false;

  int get _nights =>
      (_in == null || _out == null) ? 0 : _out!.difference(_in!).inDays;
  num get _total => widget.homestay.price * _nights;

  Future<void> _order() async {
    setState(() => _busy = true);
    try {
      final id = await _service.createHomestayBooking(
        homestayId: widget.homestay.id,
        checkIn: _in!,
        checkOut: _out!,
        guests: _guests,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => PaymentScreen(bookingId: id)));
    } on SlotTakenException catch (e) {
      if (mounted) {
        showMsg(context, '$e. Silakan pilih tanggal lain.');
        setState(() {
          _in = null;
          _out = null;
        });
      }
    } catch (e) {
      if (mounted) showMsg(context, cleanError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.homestay;
    return Scaffold(
      appBar: AppBar(title: Text('${widget.branchName} · ${h.name}')),
      body: ListView(
        children: [
          PhotoGallery(collection: 'homestays', docId: h.id, height: 220),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(h.name,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w800)),
                Text('Maks. ${h.capacity} tamu · ${h.facilities.join(', ')}',
                    style: TextStyle(color: context.c.muted)),
                const SizedBox(height: 4),
                Text('${rupiah(h.price)} / malam',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: context.c.teal)),
                const SizedBox(height: 16),
                const Text('Pilih tanggal',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Panel(
                  child: PollBuilder<Set<DateTime>>(
                    fetch: () => _service.bookedDates(widget.homestay.id),
                    builder: (context, snap) => RangeCalendar(
                      booked: snap.data ?? <DateTime>{},
                      checkIn: _in,
                      checkOut: _out,
                      onChanged: (i, o) => setState(() {
                        _in = i;
                        _out = o;
                      }),
                      onBlocked: () => showMsg(context,
                          'Rentang tanggal melewati tanggal yang sudah dipesan'),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(
                        child: Text('Jumlah tamu',
                            style: TextStyle(fontWeight: FontWeight.w700))),
                    IconButton(
                        tooltip: 'Kurangi tamu',
                        onPressed: _guests > 1
                            ? () => setState(() => _guests--)
                            : null,
                        icon: const Icon(Icons.remove_circle_outline)),
                    Text('$_guests',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    IconButton(
                        tooltip: 'Tambah tamu',
                        onPressed: _guests < h.capacity
                            ? () => setState(() => _guests++)
                            : null,
                        icon: const Icon(Icons.add_circle_outline)),
                  ],
                ),
                const SizedBox(height: 8),
                Panel(
                  child: Column(
                    children: [
                      KV('Check-in', _in == null ? '-' : tanggal(_in!)),
                      KV('Check-out', _out == null ? '-' : tanggal(_out!)),
                      KV('${rupiah(h.price)} x $_nights malam',
                          rupiah(_total),
                          bold: false),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total',
                              style: TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w800)),
                          Text(rupiah(_total),
                              style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: context.c.teal)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: (_busy || _nights == 0) ? null : _order,
                  child: _busy
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Pesan homestay'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
