import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/app_config.dart';
import '../../core/app_theme.dart';
import '../../core/booking_text.dart';
import '../../core/format.dart';
import '../../core/status.dart';
import '../../core/ui.dart';
import '../../services/booking_service.dart';
import '../../widgets/poll_builder.dart';
import '../../core/app_colors.dart';

/// Layar pembayaran: timer 30 menit, Virtual Account, unggah bukti.
/// Juga menampilkan keadaan lain (menunggu konfirmasi, dikonfirmasi, batal).
class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key, required this.bookingId});
  final String bookingId;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _service = BookingService();

  Timer? _timer;
  bool _full = false; // false = DP
  Uint8List? _proof;
  bool _busy = false;
  bool _autoCancelled = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _pick(ImageSource src) async {
    try {
      final x = await ImagePicker()
          .pickImage(source: src, imageQuality: 80, maxWidth: 1600);
      if (x == null) return;
      final bytes = await x.readAsBytes();
      if (mounted) setState(() => _proof = bytes);
    } catch (e) {
      if (mounted) showMsg(context, 'Tidak bisa membuka foto: ${cleanError(e)}');
    }
  }

  Future<void> _submit(Map<String, dynamic> b) async {
    setState(() => _busy = true);
    await runSafe(
      context,
      () => _service.submitPayment(
        bookingId: widget.bookingId,
        proof: _proof!,
        type: _full ? 'full' : 'dp',
      ),
      success: 'Bukti terkirim. Menunggu konfirmasi admin.',
    );
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _cancel() async {
    final ok = await askConfirm(context, 'Batalkan pesanan?',
        'Tanggal akan dilepas dan pesanan tidak bisa dipulihkan.',
        yes: 'Batalkan');
    if (!ok || !mounted) return;
    await runSafe(context, () => _service.cancelByUser(widget.bookingId,
        reason: 'Dibatalkan oleh pengguna'));
  }

  Widget _summary(Map<String, dynamic> b) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(bookingTitle(b),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              StatusChip(effectiveStatus(b)),
            ],
          ),
          const SizedBox(height: 4),
          Text(bookingDetail(b), style: TextStyle(color: context.c.muted)),
          const Divider(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              Text(rupiah(b['totalPrice'] as num),
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: context.c.teal)),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _payForm(Map<String, dynamic> b) {
    final exp = toDate(b['expiresAt']) ?? DateTime.now();
    final left = exp.difference(DateTime.now());
    final va = (b['vaNumber'] as String?) ?? '-';
    final total = b['totalPrice'] as num;
    final dp = (total * AppConfig.dpPercent / 100).round();

    return [
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF6D9A8),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            const Text('Sisa waktu pembayaran',
                style: TextStyle(
                    color: Color(0xFF4A2E00), fontWeight: FontWeight.w600)),
            Text(mmss(left),
                style: const TextStyle(
                    color: Color(0xFF4A2E00),
                    fontSize: 48,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2)),
            const Text(
              'Jika belum bayar atau DP saat waktu habis, pesanan batal otomatis dan tanggal dilepas.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF4A2E00), fontSize: 12),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _summary(b),
      const SizedBox(height: 16),
      const Text('Pilih pembayaran',
          style: TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: [
          ChoiceChip(
            label: Text('DP ${AppConfig.dpPercent}% (${rupiah(dp)})'),
            selected: !_full,
            onSelected: (_) => setState(() => _full = false),
          ),
          ChoiceChip(
            label: Text('Bayar penuh (${rupiah(total)})'),
            selected: _full,
            onSelected: (_) => setState(() => _full = true),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Panel(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Nomor Virtual Account',
                      style: TextStyle(fontSize: 12, color: context.c.muted)),
                  Text(formatVa(va),
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1)),
                ],
              ),
            ),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size(72, 44)),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: va));
                if (mounted) showMsg(context, 'Nomor VA disalin');
              },
              child: const Text('Salin'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      const Text('Bukti pembayaran',
          style: TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      Container(
        height: 200,
        width: double.infinity,
        decoration: BoxDecoration(
          color: context.c.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.c.line),
        ),
        child: _proof == null
            ? Center(
                child: Text(
                    'Belum ada foto.\nPastikan nominal dan nomor VA terlihat jelas.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.c.muted)))
            : ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.memory(_proof!, fit: BoxFit.cover)),
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          // Kamera tidak tersedia di Chrome, jadi tombolnya hanya muncul di HP.
          if (!kIsWeb) ...[
            Expanded(
              child: OutlinedButton(
                  onPressed: () => _pick(ImageSource.camera),
                  child: const Text('Ambil foto')),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: OutlinedButton(
                onPressed: () => _pick(ImageSource.gallery),
                child: Text(kIsWeb ? 'Pilih foto' : 'Pilih dari galeri')),
          ),
        ],
      ),
      const SizedBox(height: 16),
      ElevatedButton(
        onPressed: (_proof == null || _busy) ? null : () => _submit(b),
        child: _busy
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white))
            : const Text('Kirim bukti pembayaran'),
      ),
      TextButton(
        onPressed: _busy ? null : _cancel,
        child: Text('Batalkan pesanan',
            style: TextStyle(color: context.c.danger)),
      ),
    ];
  }

  Widget _message(IconData icon, Color color, String title, String text) {
    return Column(
      children: [
        const SizedBox(height: 24),
        Icon(icon, size: 64, color: color),
        const SizedBox(height: 12),
        Text(title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text(text, textAlign: TextAlign.center,
            style: TextStyle(color: context.c.muted)),
        const SizedBox(height: 20),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran')),
      body: PollBuilder<Map<String, dynamic>>(
        every: const Duration(seconds: 4),
        fetch: () => _service.getBooking(widget.bookingId),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Gagal memuat: ${snap.error}'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final b = snap.data!;
          final status = effectiveStatus(b);

          // Waktu habis: batalkan di server agar tanggal benar-benar dilepas.
          if (status == BookingStatus.expired && !_autoCancelled) {
            _autoCancelled = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _service
                  .cancelByUser(widget.bookingId,
                      reason: 'Waktu pembayaran habis')
                  .catchError((_) {});
            });
          }

          final children = <Widget>[];
          switch (status) {
            case BookingStatus.awaitingPayment:
              children.addAll(_payForm(b));
              break;
            case BookingStatus.pending:
              children
                ..add(_message(Icons.hourglass_top, context.c.teal,
                    'Menunggu konfirmasi admin',
                    'Bukti pembayaran Anda sudah dikirim. Admin akan memeriksa dan mengonfirmasi pesanan sesuai urutan pemesanan.'))
                ..add(_summary(b));
              break;
            case BookingStatus.confirmed:
            case BookingStatus.completed:
              children
                ..add(_message(Icons.check_circle, context.c.teal,
                    'Pesanan dikonfirmasi', 'Terima kasih! Sampai jumpa di Batam.'))
                ..add(_summary(b));
              break;
            case BookingStatus.rejected:
              children
                ..add(_message(Icons.cancel, context.c.danger,
                    'Pesanan ditolak',
                    (b['statusReason'] as String?) ??
                        'Silakan hubungi admin untuk informasi lebih lanjut.'))
                ..add(_summary(b));
              break;
            default: // cancelled / expired
              children
                ..add(_message(Icons.timer_off, context.c.muted,
                    status == BookingStatus.expired
                        ? 'Waktu pembayaran habis'
                        : 'Pesanan dibatalkan',
                    'Tanggal sudah dilepas dan tersedia kembali untuk pengguna lain.'))
                ..add(_summary(b))
                ..add(const SizedBox(height: 16))
                ..add(ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Kembali')));
          }
          return ListView(
              padding: const EdgeInsets.all(20), children: children);
        },
      ),
    );
  }
}
