import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../data/api.dart';
import '../../models/models.dart';
import '../../providers/tour_cart.dart';
import '../../widgets/batour_logo.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/poll_builder.dart';
import '../../widgets/weather_card.dart';
import 'destination_detail_screen.dart';
import '../../core/app_colors.dart';

/// Beranda: logo, sapaan, pencarian, banner geser, kategori, dan petak destinasi.
/// Hanya tampilan: data tetap dari Api.instance.destinations() dan keranjang TourCart.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _q = '';
  String _cat = 'Semua';

  void _open(String id) => Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => DestinationDetailScreen(destinationId: id)));

  static String _blurb(Destination d) {
    final t = d.description.trim().replaceAll('\n', ' ');
    if (t.isEmpty) return d.category;
    return t.length > 52 ? '${t.substring(0, 52)}…' : t;
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<TourCart>();
    final name = Session.instance.name;

    return ColoredBox(
      color: context.c.page,
      child: SafeArea(
        child: PollBuilder<List<Map<String, dynamic>>>(
          fetch: Api.instance.destinations,
          builder: (context, snap) {
            if (snap.hasError) {
              return Center(child: Text('Gagal memuat: ${snap.error}'));
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final all = snap.data!.map(Destination.fromMap).toList()
              ..sort((a, b) => a.name.compareTo(b.name));
            final cats = [
              'Semua',
              ...all.map((d) => d.category).where((c) => c.isNotEmpty).toSet(),
            ];
            if (!cats.contains(_cat)) _cat = 'Semua';
            final query = _q.trim().toLowerCase();
            final list = all.where((d) {
              final okCat = _cat == 'Semua' || d.category == _cat;
              final okQ = query.isEmpty ||
                  d.name.toLowerCase().contains(query) ||
                  d.category.toLowerCase().contains(query);
              return okCat && okQ;
            }).toList();

            final slides = <_Slide>[
              for (final d in all.where((d) => d.cover != null).take(4))
                _Slide(
                    title: d.name,
                    subtitle: _blurb(d),
                    url: d.cover,
                    onTap: () => _open(d.id)),
              const _Slide(
                  title: 'Sejarah dan budaya',
                  subtitle: 'Dari vihara hingga motif Melayu'),
            ];

            return ListView(
              padding: EdgeInsets.zero,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 22, 20, 0),
                  child: Align(
                      alignment: Alignment.centerLeft, child: BatourLogo()),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name.isEmpty ? 'Halo!' : 'Halo, $name',
                          style: TextStyle(fontSize: 15, color: context.c.muted)),
                      const SizedBox(height: 2),
                      Text('Mau ke mana di Batam?',
                          style: serif(27, color: context.c.ink, height: 1.2)),
                      const SizedBox(height: 16),
                      _SearchField(onChanged: (v) => setState(() => _q = v)),
                      const SizedBox(height: 16),
                      const WeatherCard(),
                      const SizedBox(height: 16),
                      _Banner(slides: slides),
                      const SizedBox(height: 18),
                      _dragScroll(
                        context,
                        SizedBox(
                          height: 42,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: cats.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 10),
                            itemBuilder: (_, i) => _CatChip(
                              label: cats[i],
                              selected: _cat == cats[i],
                              onTap: () => setState(() => _cat = cats[i]),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text('Destinasi populer', style: serif(20, color: context.c.ink)),
                      const SizedBox(height: 4),
                      const CustomPaint(
                          size: Size(84, 9), painter: _RebungPainter()),
                      const SizedBox(height: 14),
                      if (all.isEmpty)
                        Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                            child: Text(
                                'Belum ada destinasi. Admin dapat menambahkannya dari panel admin.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: context.c.muted)),
                          ),
                        )
                      else if (list.isEmpty)
                        Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                            child: Text(
                                'Destinasi tidak ditemukan. Coba kata kunci atau kategori lain.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: context.c.muted)),
                          ),
                        )
                      else
                        LayoutBuilder(builder: (context, c) {
                          final w = (c.maxWidth - 14) / 2;
                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            padding: EdgeInsets.zero,
                            itemCount: list.length,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 14,
                              mainAxisExtent: w + 108,
                            ),
                            itemBuilder: (_, i) {
                              final d = list[i];
                              return _Tile(
                                d: d,
                                added: cart.contains(d.id),
                                onOpen: () => _open(d.id),
                                onToggle: () => cart.toggle(d),
                              );
                            },
                          );
                        }),
                    ],
                  ),
                ),
              ],
            );
          },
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

// ------------------------------------------------------------- pencarian

class _SearchField extends StatelessWidget {
  const _SearchField({required this.onChanged});
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder b(Color c, double w) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: c, width: w),
        );
    return TextField(
      onChanged: onChanged,
      style: const TextStyle(fontSize: 16),
      decoration: InputDecoration(
        hintText: 'Cari destinasi',
        hintStyle: TextStyle(color: context.c.muted),
        prefixIcon: Padding(
          padding: EdgeInsets.only(left: 16, right: 10),
          child: Icon(Icons.search, size: 26, color: context.c.ink),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 52),
        filled: true,
        fillColor: context.c.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
        border: b(context.c.line, 1.5),
        enabledBorder: b(context.c.line, 1.5),
        focusedBorder: b(context.c.btn, 2),
      ),
    );
  }
}

// ---------------------------------------------------------------- banner

class _Slide {
  const _Slide(
      {required this.title, required this.subtitle, this.url, this.onTap});
  final String title;
  final String subtitle;
  final String? url;
  final VoidCallback? onTap;
}

class _Banner extends StatefulWidget {
  const _Banner({required this.slides});
  final List<_Slide> slides;

  @override
  State<_Banner> createState() => _BannerState();
}

class _BannerState extends State<_Banner> {
  /// Jeda antar slide otomatis.
  static const _every = Duration(seconds: 3);

  final _c = PageController();
  Timer? _timer;
  Timer? _resume;
  bool _paused = false;
  int _cur = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_every, (_) {
      final n = widget.slides.length;
      if (!mounted || _paused || n < 2 || !_c.hasClients) return;
      _c.animateToPage((_cur + 1) % n,
          duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _resume?.cancel();
    _c.dispose();
    super.dispose();
  }

  void _hold() {
    _paused = true;
    _resume?.cancel();
    _resume = Timer(const Duration(milliseconds: 2500), () => _paused = false);
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.slides.length;
    final cur = _cur.clamp(0, n - 1);
    return Container(
      height: 178,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
              color: Color(0x2E073F49), blurRadius: 24, offset: Offset(0, 10)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            Positioned.fill(
              child: Listener(
                onPointerDown: (_) {
                  _paused = true;
                  _resume?.cancel();
                },
                onPointerUp: (_) => _hold(),
                onPointerCancel: (_) => _hold(),
                child: _dragScroll(
                  context,
                  PageView.builder(
                    controller: _c,
                    itemCount: n,
                    onPageChanged: (i) => setState(() => _cur = i),
                    itemBuilder: (_, i) => _SlideView(widget.slides[i]),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 10,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < n; i++)
                    GestureDetector(
                      onTap: () {
                        _hold();
                        _c.animateToPage(i,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == cur ? 22 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(7),
                          color: i == cur ? kGold : const Color(0x8CFFFFFF),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView(this.s);
  final _Slide s;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: s.onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (s.url != null)
            CoverImage(s.url, radius: 0)
          else
            const CustomPaint(painter: _MotifPainter()),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 34, 16, 28),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0x9E000000), Color(0x00000000)],
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: serif(19, color: Colors.white)),
                  const SizedBox(height: 2),
                  Text(s.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13, color: Color(0xEBFFFFFF))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Slide hiasan: langit teal dengan matahari dan motif pucuk rebung Melayu.
class _MotifPainter extends CustomPainter {
  const _MotifPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF073F49), Color(0xFF0B6B78)],
        ).createShader(rect),
    );
    canvas.drawCircle(Offset(size.width * 0.8, size.height * 0.25), 22,
        Paint()..color = const Color(0xE6F0B04B));

    final s = size.width / 400;
    final tw = 44 * s;
    final top = size.height - 80 * s;
    final gold = Paint()..color = kGold;
    final clay = Paint()..color = kClay;
    final cream = Paint()..color = kPage;
    for (double x = 0; x < size.width; x += tw) {
      Path tri(double a, double apexX, double b, double apexY) => Path()
        ..moveTo(x + a * s, top + 80 * s)
        ..lineTo(x + apexX * s, top + apexY * s)
        ..lineTo(x + b * s, top + 80 * s)
        ..close();
      canvas.drawPath(tri(0, 22, 44, 14), gold);
      canvas.drawPath(tri(10, 22, 34, 36), clay);
      canvas.drawPath(tri(17, 22, 27, 56), cream);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ----------------------------------------------------------- kategori

class _CatChip extends StatelessWidget {
  const _CatChip(
      {required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: selected ? context.c.pill : context.c.line, width: 1.5),
    );
    return Material(
      color: selected ? context.c.pill : context.c.chipBg,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Icon(Icons.check, size: 18, color: context.c.ink),
                const SizedBox(width: 8),
              ],
              Text(label, style: TextStyle(fontSize: 15, color: context.c.ink)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Deretan segitiga kecil (pucuk rebung) di bawah judul bagian.
class _RebungPainter extends CustomPainter {
  const _RebungPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = kClay;
    for (var i = 0; i < 6; i++) {
      final x = i * 14.0;
      canvas.drawPath(
        Path()
          ..moveTo(x, 9)
          ..lineTo(x + 6, 0)
          ..lineTo(x + 12, 9)
          ..close(),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------- petak

class _Tile extends StatelessWidget {
  const _Tile({
    required this.d,
    required this.added,
    required this.onOpen,
    required this.onToggle,
  });
  final Destination d;
  final bool added;
  final VoidCallback onOpen;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final sub = d.category.isEmpty
        ? rupiah(d.price)
        : '${d.category} · ${rupiah(d.price)}';
    const pill = StadiumBorder();
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      decoration: BoxDecoration(
        color: context.c.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
              color: Color(0x14073F49), blurRadius: 14, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onOpen,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(
                  aspectRatio: 1,
                  child: CoverImage(d.cover, radius: 14),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 10, 4, 2),
                  child: Text(d.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w500)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
                  child: Text(sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: context.c.muted)),
                ),
              ],
            ),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: SizedBox(
              height: 38,
              child: added
                  ? OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(38),
                        padding: EdgeInsets.zero,
                        shape: pill,
                        foregroundColor: context.c.teal,
                        side: BorderSide(color: context.c.teal, width: 1.5),
                        textStyle: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w500),
                      ),
                      onPressed: onToggle,
                      child: const Text('Ditambahkan'),
                    )
                  : FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(38),
                        padding: EdgeInsets.zero,
                        shape: pill,
                        backgroundColor: context.c.btn,
                        foregroundColor: Colors.white,
                        textStyle: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w500),
                      ),
                      onPressed: onToggle,
                      child: const Text('Tambah'),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
