import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/app_config.dart';
import '../core/app_theme.dart';
import '../services/weather_service.dart';

/// Kartu cuaca real-time Batam untuk Beranda. Data diperbarui otomatis.
class WeatherCard extends StatefulWidget {
  const WeatherCard({super.key});

  @override
  State<WeatherCard> createState() => _WeatherCardState();
}

class _WeatherCardState extends State<WeatherCard> {
  WeatherNow? _w;
  bool _loading = true;
  bool _failed = false; // gagal memuat dan belum ada data lama
  bool _stale = false; // data lama masih ditampilkan, pembaruan terakhir gagal
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(AppConfig.weatherRefresh, (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = _w == null);
    try {
      final w = await WeatherService.fetch();
      if (!mounted) return;
      setState(() {
        _w = w;
        _loading = false;
        _failed = false;
        _stale = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = _w == null;
        _stale = _w != null;
      });
    }
  }

  static IconData _icon(int code, bool day) {
    if (code == 0 || code == 1) return day ? Icons.wb_sunny : Icons.nightlight_round;
    if (code == 2) return Icons.wb_cloudy;
    if (code == 3) return Icons.cloud;
    if (code == 45 || code == 48) return Icons.foggy;
    if (code >= 51 && code <= 57) return Icons.grain;
    if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) {
      return Icons.water_drop;
    }
    if ((code >= 71 && code <= 77) || code == 85 || code == 86) {
      return Icons.ac_unit;
    }
    if (code >= 95) return Icons.thunderstorm;
    return Icons.cloud;
  }

  static List<Color> _colors(WeatherNow w) {
    if (w.isRainy) return const [Color(0xFF3D5A66), Color(0xFF1F323A)];
    if (!w.isDay) return const [Color(0xFF1F2F52), Color(0xFF0D1626)];
    return const [Color(0xFF0B6B78), Color(0xFF073F49)];
  }

  static String _deg(double v) => '${v.round()}°';

  String _dayLabel(int i, DateTime d) {
    if (i == 0) return 'Hari ini';
    if (i == 1) return 'Besok';
    return DateFormat('EEEE', 'id_ID').format(d);
  }

  BoxDecoration _box(List<Color> colors) => BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        boxShadow: const [
          BoxShadow(
              color: Color(0x2E073F49), blurRadius: 24, offset: Offset(0, 10)),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final w = _w;

    if (w == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: _box(const [Color(0xFF0B6B78), Color(0xFF073F49)]),
        child: _loading
            ? const SizedBox(
                height: 64,
                child: Center(
                  child: SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(
                        strokeWidth: 3, color: Colors.white),
                  ),
                ),
              )
            : Row(
                children: [
                  const Icon(Icons.cloud_off, color: Colors.white70, size: 30),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                        'Cuaca belum bisa dimuat. Periksa koneksi internet.',
                        style: TextStyle(color: Colors.white, fontSize: 14)),
                  ),
                  TextButton(
                    onPressed: _failed ? _load : null,
                    style: TextButton.styleFrom(foregroundColor: kGold),
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      decoration: _box(_colors(w)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_icon(w.code, w.isDay),
                  size: 46, color: w.isDay && !w.isRainy ? kGold : Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${AppConfig.weatherCity} · sekarang',
                        style: const TextStyle(
                            fontSize: 13, color: Color(0xCCFFFFFF))),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(_deg(w.temp),
                            style: serif(38, color: Colors.white, height: 1.1)),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(weatherText(w.code),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white)),
                        ),
                      ],
                    ),
                    Text('Terasa ${_deg(w.feelsLike)}',
                        style: const TextStyle(
                            fontSize: 13, color: Color(0xCCFFFFFF))),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Perbarui cuaca',
                onPressed: _load,
                icon: const Icon(Icons.refresh, color: Colors.white70),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _Info(Icons.water_drop_outlined, '${w.humidity}%', 'Kelembapan'),
              _Info(Icons.air, '${w.wind.round()} km/j', 'Angin'),
              _Info(Icons.umbrella_outlined,
                  w.rainProbToday == null ? '-' : '${w.rainProbToday}%', 'Hujan hari ini'),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: Color(0x33FFFFFF)),
          ),
          Row(
            children: [
              for (var i = 0; i < w.days.length; i++)
                Expanded(
                  child: Column(
                    children: [
                      Text(_dayLabel(i, w.days[i].date),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12, color: Color(0xCCFFFFFF))),
                      const SizedBox(height: 4),
                      Icon(_icon(w.days[i].code, true),
                          size: 22, color: Colors.white),
                      const SizedBox(height: 4),
                      Text('${_deg(w.days[i].tMax)} / ${_deg(w.days[i].tMin)}',
                          style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: Colors.white)),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0x26FFFFFF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(w.advice,
                style: const TextStyle(fontSize: 13, color: Colors.white)),
          ),
          const SizedBox(height: 8),
          Text(
            _stale
                ? 'Pembaruan gagal, menampilkan data pukul ${w.updated} · Open-Meteo.com'
                : 'Diperbarui pukul ${w.updated} · Data: Open-Meteo.com',
            style: const TextStyle(fontSize: 11, color: Color(0x99FFFFFF)),
          ),
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info(this.icon, this.value, this.label);
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.white70),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white)),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11, color: Color(0xB3FFFFFF))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
