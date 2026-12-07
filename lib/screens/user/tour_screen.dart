import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/ui.dart';
import '../../providers/tour_cart.dart';
import '../../services/booking_service.dart';
import '../../widgets/cover_image.dart';
import 'payment_screen.dart';
import '../../core/app_colors.dart';

class TourScreen extends StatefulWidget {
  const TourScreen({super.key});

  @override
  State<TourScreen> createState() => _TourScreenState();
}

class _TourScreenState extends State<TourScreen> {
  bool _busy = false;

  Future<void> _pickDate(TourCart cart) async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: cart.date ?? nextDay(now),
      firstDate: nextDay(now),
      lastDate: DateTime(now.year + 1, now.month, now.day),
    );
    if (d != null) cart.setDate(d);
  }

  Future<void> _order(TourCart cart) async {
    if (cart.items.isEmpty) {
      showMsg(context, 'Pilih minimal 1 destinasi');
      return;
    }
    if (cart.date == null) {
      showMsg(context, 'Pilih tanggal tour dulu');
      return;
    }
    setState(() => _busy = true);
    try {
      final id = await BookingService().createTourBooking(
        destinationIds: cart.items.map((d) => d.id).toList(),
        participants: cart.participants,
        tourDate: cart.date!,
        withGuide: cart.withGuide,
      );
      cart.clear();
      if (!mounted) return;
      Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => PaymentScreen(bookingId: id)));
    } catch (e) {
      if (mounted) showMsg(context, cleanError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<TourCart>();
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Tour saya',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickDate(cart),
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: Text(
                      cart.date == null ? 'Pilih tanggal' : tanggal(cart.date!)),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                decoration: BoxDecoration(
                  color: context.c.surface,
                  border: Border.all(color: context.c.line),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    IconButton(
                        tooltip: 'Kurangi peserta',
                        onPressed: () =>
                            cart.setParticipants(cart.participants - 1),
                        icon: const Icon(Icons.remove)),
                    Text('${cart.participants}',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    IconButton(
                        tooltip: 'Tambah peserta',
                        onPressed: () =>
                            cart.setParticipants(cart.participants + 1),
                        icon: const Icon(Icons.add)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Destinasi dipilih (${cart.items.length})',
              style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (cart.items.isEmpty)
            const Panel(
              child: Text(
                  'Belum ada destinasi. Buka Beranda lalu tekan Tambah pada destinasi yang ingin Anda kunjungi.'),
            ),
          ...cart.items.map((d) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                color: context.c.surface,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                child: ListTile(
                  leading: CoverImage(d.cover, width: 48, height: 48, radius: 10),
                  title: Text(d.name,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${rupiah(d.price)} / orang'),
                  trailing: TextButton(
                    onPressed: () => cart.remove(d.id),
                    child: Text('Hapus',
                        style: TextStyle(color: context.c.danger)),
                  ),
                ),
              )),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Pakai guide'),
            value: cart.withGuide,
            onChanged: cart.setGuide,
          ),
          Panel(
            child: Column(
              children: [
                KV('Tiket (${cart.items.length} destinasi x ${cart.participants} orang)',
                    rupiah(cart.ticketTotal),
                    bold: false),
                KV('Transport', rupiah(cart.transport), bold: false),
                KV('Guide', rupiah(cart.guide), bold: false),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800)),
                    Text(rupiah(cart.total),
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
            onPressed: _busy ? null : () => _order(cart),
            child: _busy
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Text('Pesan tour'),
          ),
        ],
      ),
    );
  }
}
