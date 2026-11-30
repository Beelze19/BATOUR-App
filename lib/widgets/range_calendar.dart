import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/app_theme.dart';
import '../core/format.dart';

/// Kalender pilih check-in / check-out. Tanggal terisi tidak bisa dipilih
/// sebagai check-in, dan rentang yang menembus tanggal terisi ditolak.
/// Tanggal terisi boleh dipilih sebagai check-out (malam itu tidak dipakai).
class RangeCalendar extends StatefulWidget {
  const RangeCalendar({
    super.key,
    required this.booked,
    required this.checkIn,
    required this.checkOut,
    required this.onChanged,
    this.onBlocked,
  });

  final Set<DateTime> booked;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final void Function(DateTime? checkIn, DateTime? checkOut) onChanged;
  final VoidCallback? onBlocked;

  @override
  State<RangeCalendar> createState() => _RangeCalendarState();
}

class _RangeCalendarState extends State<RangeCalendar> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  bool _isBooked(DateTime d) => widget.booked.contains(dateOnly(d));

  /// Semua malam dari [from] sampai sebelum [to] harus kosong.
  bool _rangeFree(DateTime from, DateTime to) {
    for (var d = from; d.isBefore(to); d = nextDay(d)) {
      if (_isBooked(d)) return false;
    }
    return true;
  }

  void _tap(DateTime day) {
    final today = dateOnly(DateTime.now());
    if (day.isBefore(today)) return;
    final ci = widget.checkIn;
    final co = widget.checkOut;

    if (ci != null && co == null && day.isAfter(ci)) {
      if (_rangeFree(ci, day)) {
        widget.onChanged(ci, day);
      } else {
        widget.onBlocked?.call();
      }
      return;
    }
    if (_isBooked(day)) return;
    widget.onChanged(day, null);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final canGoBack = _month.isAfter(DateTime(now.year, now.month));
    final first = DateTime(_month.year, _month.month, 1);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final offset = first.weekday - 1; // Senin = 0
    final today = dateOnly(now);

    final cells = <Widget>[];
    for (var i = 0; i < offset; i++) {
      cells.add(const SizedBox.shrink());
    }
    for (var n = 1; n <= daysInMonth; n++) {
      final day = DateTime(_month.year, _month.month, n);
      final past = day.isBefore(today);
      final booked = _isBooked(day);
      final isIn = widget.checkIn != null && day == widget.checkIn;
      final isOut = widget.checkOut != null && day == widget.checkOut;
      final inRange = widget.checkIn != null &&
          widget.checkOut != null &&
          day.isAfter(widget.checkIn!) &&
          day.isBefore(widget.checkOut!);

      Color? bg;
      Color fg = kInk;
      var strike = false;
      if (isIn || isOut) {
        bg = kTeal;
        fg = Colors.white;
      } else if (inRange) {
        bg = const Color(0xFFCFE5E8);
      } else if (past) {
        fg = const Color(0xFF9AA7AB);
      } else if (booked) {
        bg = const Color(0xFFE3DED2);
        fg = const Color(0xFF5E5E5E);
        strike = true;
      }

      cells.add(InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _tap(day),
        child: Container(
          margin: const EdgeInsets.all(2),
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: bg, borderRadius: BorderRadius.circular(10)),
          child: Text(
            '$n',
            style: TextStyle(
              color: fg,
              fontWeight: (isIn || isOut) ? FontWeight.w800 : FontWeight.w500,
              decoration: strike ? TextDecoration.lineThrough : null,
            ),
          ),
        ),
      ));
    }

    return Column(
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Bulan sebelumnya',
              onPressed: canGoBack
                  ? () => setState(
                      () => _month = DateTime(_month.year, _month.month - 1))
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                DateFormat('MMMM yyyy', 'id_ID').format(_month),
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            IconButton(
              tooltip: 'Bulan berikutnya',
              onPressed: () => setState(
                  () => _month = DateTime(_month.year, _month.month + 1)),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        Row(
          children: const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min']
              .map((d) => Expanded(
                    child: Center(
                        child: Text(d,
                            style: const TextStyle(
                                fontSize: 12, color: kMuted))),
                  ))
              .toList(),
        ),
        const SizedBox(height: 4),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: cells,
        ),
        const SizedBox(height: 4),
        const Align(
          alignment: Alignment.centerLeft,
          child: Text('Abu-abu tercoret = sudah dipesan',
              style: TextStyle(fontSize: 12, color: kMuted)),
        ),
      ],
    );
  }
}
