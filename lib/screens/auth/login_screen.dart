import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../core/ui.dart';
import '../../services/auth_service.dart';
import '../../widgets/batour_logo.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;
  bool _hide = true;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await AuthService().signIn(_email.text, _pass.text);
      // AuthGate otomatis berpindah ke halaman sesuai role.
    } catch (e) {
      if (mounted) showMsg(context, AuthService.errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgot() async {
    // Versi lokal (XAMPP) tidak mengirim email. Password diatur ulang oleh admin.
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Lupa password'),
        content: const Text(
            'Hubungi admin untuk mengatur ulang password Anda. '
            'Setelah masuk, Anda bisa mengubahnya di menu Profil.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('OK')),
        ],
      ),
    );
  }

  InputDecoration _dec(String hint, {Widget? suffix}) {
    final c = context.c;
    OutlineInputBorder b(Color col, double w) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: col, width: w),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: c.muted, fontSize: 16),
      filled: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 19),
      suffixIcon: suffix,
      border: b(c.line, 1.5),
      enabledBorder: b(c.line, 1.5),
      focusedBorder: b(c.teal, 2),
      errorBorder: b(c.danger, 1.5),
      focusedErrorBorder: b(c.danger, 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Foto menjorok 58 px ke bawah kartu, seperti desain.
            SizedBox(
              height: 272,
              child: Stack(
                clipBehavior: Clip.none,
                children: const [
                  Positioned(left: 0, right: 0, top: 0, height: 330, child: _Hero()),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x2E073F49),
                      blurRadius: 34,
                      offset: Offset(0, 14)),
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                    left: 22,
                    right: 22,
                    top: 0,
                    height: 5,
                    child: ClipRRect(
                      borderRadius:
                          const BorderRadius.vertical(bottom: Radius.circular(6)),
                      child: CustomPaint(painter: _StripePainter(c.teal)),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                    child: Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 6),
                          Text('Masuk', style: serif(26, color: c.ink)),
                          const SizedBox(height: 4),
                          Text('Selamat datang kembali di Kota Batam.',
                              style: TextStyle(fontSize: 14, color: c.muted)),
                          const SizedBox(height: 18),
                          TextFormField(
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            style: const TextStyle(fontSize: 16),
                            decoration: _dec('Email'),
                            validator: (v) => (v == null || !v.contains('@'))
                                ? 'Email tidak valid'
                                : null,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _pass,
                            obscureText: _hide,
                            style: const TextStyle(fontSize: 16),
                            decoration: _dec(
                              'Password',
                              suffix: IconButton(
                                tooltip: _hide
                                    ? 'Tampilkan password'
                                    : 'Sembunyikan password',
                                color: c.muted,
                                icon: Icon(
                                    _hide
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 26),
                                onPressed: () => setState(() => _hide = !_hide),
                              ),
                            ),
                            validator: (v) =>
                                (v == null || v.isEmpty) ? 'Isi password' : null,
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _forgot,
                              style: TextButton.styleFrom(
                                foregroundColor: c.teal,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 8),
                                textStyle: const TextStyle(fontSize: 14),
                              ),
                              child: const Text('Lupa password?'),
                            ),
                          ),
                          const SizedBox(height: 6),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: const [
                                BoxShadow(
                                    color: Color(0x59C4522A),
                                    blurRadius: 14,
                                    offset: Offset(0, 6)),
                              ],
                            ),
                            child: ElevatedButton(
                              onPressed: _busy ? null : _submit,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: kClay,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                minimumSize: const Size.fromHeight(54),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16)),
                                textStyle: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w700),
                              ),
                              child: _busy
                                  ? const SizedBox(
                                      height: 22,
                                      width: 22,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2, color: Colors.white))
                                  : const Text('Masuk'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 18, bottom: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Belum punya akun?',
                      style: TextStyle(fontSize: 15)),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const RegisterScreen())),
                    style: TextButton.styleFrom(foregroundColor: c.teal),
                    child: const Text('Daftar',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w500)),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Mulai dari ikon Batam', style: serif(16, color: c.ink)),
                  const SizedBox(height: 10),
                  _dragScroll(
                    context,
                    SizedBox(
                      height: 44,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _landmarks.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, i) => _LandmarkChip(
                            label: _landmarks[i].$1, kind: _landmarks[i].$2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            const SizedBox(
              height: 54,
              child: CustomPaint(painter: _RebungBand()),
            ),
          ],
        ),
      ),
    );
  }
}

/// Agar daftar horizontal bisa digeser dengan mouse di Chrome.
Widget _dragScroll(BuildContext context, Widget child) => ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(dragDevices: {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.trackpad,
      }),
      child: child,
    );

// ---------------------------------------------------------------- foto

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/login_hero.jpg',
          fit: BoxFit.cover,
          alignment: const Alignment(-0.44, 0),
          // Bila foto belum terdaftar di pubspec.yaml, tampil latar teal polos.
          errorBuilder: (_, __, ___) => const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF073F49), Color(0xFF0B6B78)],
              ),
            ),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, 0.45, 1],
              colors: [Color(0x73000000), Color(0x00000000), Color(0x40073F49)],
            ),
          ),
        ),
        Positioned(
          left: 28,
          top: 34 + top,
          child: const BatourLogo(width: 250, gold: true, glow: true),
        ),
      ],
    );
  }
}

/// Garis warna-warni di tepi atas kartu (merah bata, emas, teal).
class _StripePainter extends CustomPainter {
  const _StripePainter(this.teal);
  final Color teal;

  @override
  void paint(Canvas canvas, Size size) {
    final colors = [kClay, kGold, teal];
    var i = 0;
    for (double x = 0; x < size.width; x += 14) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 14, size.height),
          Paint()..color = colors[i % 3]);
      i++;
    }
  }

  @override
  bool shouldRepaint(covariant _StripePainter old) => old.teal != teal;
}

// ------------------------------------------------------------ ikon Batam

const _landmarks = [
  ('Jembatan Barelang', 0),
  ('Masjid Raya', 1),
  ('Welcome to Batam', 2),
  ('Pantai Nongsa', 3),
];

class _LandmarkChip extends StatelessWidget {
  const _LandmarkChip({required this.label, required this.kind});
  final String label;
  final int kind;

  @override
  Widget build(BuildContext context) {
    final dark = context.c.isDark;
    final fg = dark ? const Color(0xFFF0CF8A) : const Color(0xFF6B4A10);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF2A2518) : const Color(0xFFFFF3DC),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: CustomPaint(painter: _LandmarkIcon(kind, fg)),
          ),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(fontSize: 13, color: fg)),
        ],
      ),
    );
  }
}

class _LandmarkIcon extends CustomPainter {
  const _LandmarkIcon(this.kind, this.color);
  final int kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    switch (kind) {
      case 0: // jembatan
        canvas.drawLine(const Offset(2, 19), const Offset(22, 19), p..strokeWidth = 2);
        canvas.drawPath(
            Path()
              ..moveTo(8, 19)
              ..lineTo(12, 4)
              ..lineTo(16, 19),
            p..strokeWidth = 1.6);
        canvas.drawLine(const Offset(12, 4), const Offset(3, 19), p..strokeWidth = 1);
        canvas.drawLine(const Offset(12, 4), const Offset(21, 19), p);
      case 1: // masjid
        canvas.drawPath(
            Path()
              ..moveTo(12, 3)
              ..lineTo(4, 10)
              ..lineTo(20, 10)
              ..close(),
            p);
        canvas.drawPath(
            Path()
              ..moveTo(6, 10)
              ..lineTo(6, 19)
              ..lineTo(18, 19)
              ..lineTo(18, 10),
            p);
        canvas.drawPath(
            Path()
              ..moveTo(10, 19)
              ..lineTo(10, 14)
              ..lineTo(14, 14)
              ..lineTo(14, 19),
            p);
      case 2: // gerbang
        canvas.drawLine(const Offset(12, 2), const Offset(12, 7), p);
        canvas.drawPath(
            Path()
              ..moveTo(7, 22)
              ..lineTo(7, 10)
              ..lineTo(17, 10)
              ..lineTo(17, 22),
            p);
        canvas.drawPath(
            Path()
              ..moveTo(5, 10)
              ..lineTo(19, 10)
              ..lineTo(12, 6)
              ..close(),
            p);
      default: // pantai
        canvas.drawPath(
            Path()
              ..moveTo(3, 18)
              ..quadraticBezierTo(12, 8, 21, 18),
            p);
        canvas.drawPath(
            Path()
              ..moveTo(8, 18)
              ..quadraticBezierTo(12, 13, 16, 18),
            p);
        canvas.drawCircle(const Offset(17, 7), 2.5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _LandmarkIcon old) =>
      old.kind != kind || old.color != color;
}

// ------------------------------------------------------- pucuk rebung

class _RebungBand extends CustomPainter {
  const _RebungBand();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 420, size.height / 54);
    final teal = Paint()..color = const Color(0xFF0B5F6B);
    final gold = Paint()..color = kGold;
    final clay = Paint()..color = kClay;
    Path tri(double x0, double xa, double x1, double ya) => Path()
      ..moveTo(x0, 54)
      ..lineTo(xa, ya)
      ..lineTo(x1, 54)
      ..close();
    for (double x = 0; x < 420; x += 28) {
      canvas.drawPath(tri(x, x + 14, x + 28, 8), teal);
      canvas.drawPath(tri(x + 7, x + 14, x + 21, 24), gold);
      canvas.drawPath(tri(x + 11, x + 14, x + 17, 38), clay);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}