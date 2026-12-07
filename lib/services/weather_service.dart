// Cuaca real-time dari Open-Meteo (https://open-meteo.com), gratis tanpa kunci API.
// Dipanggil langsung dari aplikasi, jadi backend PHP tidak terlibat.

import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/app_config.dart';

class WeatherDay {
  WeatherDay({
    required this.date,
    required this.code,
    required this.tMax,
    required this.tMin,
    required this.rainProb,
  });
  final DateTime date;
  final int code;
  final double tMax;
  final double tMin;
  final int? rainProb;
}

class WeatherNow {
  WeatherNow({
    required this.temp,
    required this.feelsLike,
    required this.humidity,
    required this.wind,
    required this.precipitation,
    required this.code,
    required this.isDay,
    required this.updated,
    required this.days,
  });

  final double temp;
  final double feelsLike;
  final int humidity;

  /// km/jam
  final double wind;

  /// mm pada jam ini
  final double precipitation;
  final int code;
  final bool isDay;

  /// Jam data diperbarui ("14:00"), waktu setempat Batam.
  final String updated;
  final List<WeatherDay> days;

  int? get rainProbToday => days.isEmpty ? null : days.first.rainProb;

  bool get isThunder => code >= 95;
  bool get isRainy =>
      (code >= 51 && code <= 67) || (code >= 80 && code <= 82) || isThunder;

  /// Saran singkat untuk wisatawan berdasarkan kondisi sekarang.
  String get advice {
    if (isThunder) {
      return 'Ada petir. Tunda wisata pantai atau pulau, pilih tempat dalam ruangan.';
    }
    if (isRainy) return 'Sedang hujan. Bawa payung atau jas hujan.';
    if ((rainProbToday ?? 0) >= 60) {
      return 'Kemungkinan hujan tinggi hari ini. Siapkan payung.';
    }
    if (!isDay) return 'Malam hari, cocok menikmati suasana kota dan kuliner.';
    if (temp >= 33) return 'Cukup panas. Pakai tabir surya dan bawa air minum.';
    return 'Cuaca bagus untuk jalan-jalan ke pantai dan jembatan.';
  }
}

/// Arti kode cuaca WMO yang dipakai Open-Meteo.
String weatherText(int code) => switch (code) {
      0 => 'Cerah',
      1 => 'Sebagian cerah',
      2 => 'Berawan sebagian',
      3 => 'Mendung',
      45 || 48 => 'Berkabut',
      51 || 53 || 55 => 'Gerimis',
      56 || 57 => 'Gerimis dingin',
      61 => 'Hujan ringan',
      63 => 'Hujan sedang',
      65 => 'Hujan lebat',
      66 || 67 => 'Hujan es',
      71 || 73 || 75 || 77 => 'Salju',
      80 => 'Hujan lokal ringan',
      81 => 'Hujan lokal sedang',
      82 => 'Hujan lokal lebat',
      85 || 86 => 'Hujan salju',
      95 => 'Badai petir',
      96 || 99 => 'Badai petir dan es',
      _ => 'Tidak diketahui',
    };

class WeatherService {
  static Uri _uri() => Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': '${AppConfig.weatherLat}',
        'longitude': '${AppConfig.weatherLon}',
        'current':
            'temperature_2m,relative_humidity_2m,apparent_temperature,precipitation,weather_code,wind_speed_10m,is_day',
        'daily':
            'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max',
        'timezone': 'Asia/Jakarta',
        'forecast_days': '3',
      });

  static double _d(dynamic v) => (v as num?)?.toDouble() ?? 0;

  static Future<WeatherNow> fetch() async {
    final r = await http.get(_uri()).timeout(const Duration(seconds: 12));
    if (r.statusCode != 200) {
      throw Exception('Layanan cuaca tidak merespons (${r.statusCode})');
    }
    final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    final c = Map<String, dynamic>.from(j['current'] as Map);
    final d = Map<String, dynamic>.from(j['daily'] as Map);

    final times = (d['time'] as List).cast<String>();
    final codes = d['weather_code'] as List;
    final maxs = d['temperature_2m_max'] as List;
    final mins = d['temperature_2m_min'] as List;
    final probs = d['precipitation_probability_max'] as List?;

    final days = <WeatherDay>[
      for (var i = 0; i < times.length; i++)
        WeatherDay(
          date: DateTime.parse(times[i]),
          code: (codes[i] as num?)?.toInt() ?? 0,
          tMax: _d(maxs[i]),
          tMin: _d(mins[i]),
          rainProb: probs == null ? null : (probs[i] as num?)?.toInt(),
        ),
    ];

    final time = (c['time'] as String?) ?? '';
    return WeatherNow(
      temp: _d(c['temperature_2m']),
      feelsLike: _d(c['apparent_temperature']),
      humidity: (c['relative_humidity_2m'] as num?)?.toInt() ?? 0,
      wind: _d(c['wind_speed_10m']),
      precipitation: _d(c['precipitation']),
      code: (c['weather_code'] as num?)?.toInt() ?? 0,
      isDay: ((c['is_day'] as num?)?.toInt() ?? 1) == 1,
      updated: time.length >= 16 ? time.substring(11, 16) : '',
      days: days,
    );
  }
}
