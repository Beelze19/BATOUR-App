import 'package:flutter/material.dart';

/// Logo BATOUR: huruf "A" digambar sebagai pucuk rebung dengan garis kipas,
/// di bawahnya garis titik-titik melengkung. Digambar langsung (tanpa file gambar).
class BatourLogo extends StatelessWidget {
  const BatourLogo({super.key, this.width = 190, this.gold, this.glow = false});
  final double width;

  /// null = ikut mode Terang/Gelap. true = selalu emas (untuk di atas foto).
  final bool? gold;

  /// Cahaya lembut di belakang huruf.
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'BATOUR',
      child: SizedBox(
        width: width,
        height: width * 84 / 264,
        // Mode gelap: logo berwarna emas agar terbaca di latar gelap.
        child: CustomPaint(
            painter: _LogoPainter(
                gold ?? Theme.of(context).brightness == Brightness.dark, glow)),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.dark, this.glow);
  final bool dark;
  final bool glow;

  static const _teal1 = Color(0xFF0B5F6B);
  static const _teal2 = Color(0xFF073F49);
  static const _clay = Color(0xFFC4522A);
  static const _gold1 = Color(0xFFFFF4CF);
  static const _gold2 = Color(0xFFFFC861);
  static const _gold3 = Color(0xFFF09A2E);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 264);

    // Huruf B, T, O, U, R (tengah tiap huruf di posisi x tertentu).
    const letters = <String, double>{
      'B': 22,
      'T': 110,
      'O': 154,
      'U': 198,
      'R': 242,
    };
    final shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: dark ? const [_gold1, _gold2, _gold3] : const [_teal1, _teal2],
    ).createShader(const Rect.fromLTWH(0, 20, 264, 44));
    final accent = dark ? _gold2 : _clay;

    void drawLetters({required bool blur}) {
      letters.forEach((ch, cx) {
        final tp = TextPainter(
          text: TextSpan(
            text: ch,
            style: TextStyle(
              fontFamily: 'Georgia',
              fontFamilyFallback: const ['Times New Roman', 'Noto Serif', 'serif'],
              fontSize: 54,
              fontWeight: FontWeight.w700,
              foreground: Paint()
                ..shader = shader
                ..maskFilter = blur ? const MaskFilter.blur(BlurStyle.normal, 4) : null,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final base = tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
        tp.paint(canvas, Offset(cx - tp.width / 2, 62 - base));
      });
    }

    if (glow) {
      canvas.saveLayer(null, Paint()..color = const Color.fromRGBO(0, 0, 0, 0.55));
      drawLetters(blur: true);
      canvas.restore();
    }
    drawLetters(blur: false);

    // Huruf A = pucuk rebung.
    final stroke = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(50, 62)
        ..lineTo(66, 14)
        ..lineTo(82, 62),
      stroke..strokeWidth = 5.5,
    );
    canvas.drawLine(const Offset(58, 44), const Offset(74, 44), stroke..strokeWidth = 3.5);

    final fan = Paint()
      ..color = dark
          ? const Color.fromRGBO(255, 200, 97, 0.85)
          : const Color.fromRGBO(196, 82, 42, 0.85)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1;
    for (final x in const [33.0, 39.0, 45.0, 87.0, 93.0, 99.0]) {
      canvas.drawLine(const Offset(66, 14), Offset(x, 62), fan);
    }

    // Garis titik-titik melengkung di bawah logo.
    final curve = Path()
      ..moveTo(4, 76)
      ..quadraticBezierTo(132, 66, 260, 76);
    final dot = Paint()
      ..color = dark ? const Color(0xFFFFD27A) : _clay
      ..style = PaintingStyle.fill;
    for (final m in curve.computeMetrics()) {
      for (double d = 0; d <= m.length; d += 11.6) {
        final t = m.getTangentForOffset(d);
        if (t != null) canvas.drawCircle(t.position, 1.8, dot);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LogoPainter oldDelegate) =>
      oldDelegate.dark != dark || oldDelegate.glow != glow;
}