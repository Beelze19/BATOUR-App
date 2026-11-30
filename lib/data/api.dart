// Penghubung aplikasi ke server PHP + MySQL (XAMPP).
// Semua layar memanggil server lewat file ini.

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_config.dart';
import '../core/format.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.status, this.data});
  final String message;
  final int? status;
  final Map<String, dynamic>? data;

  @override
  String toString() => message;
}

/// Diberi tahu setiap ada perubahan data (tambah/ubah/hapus) agar layar
/// yang sedang terbuka langsung mengambil data terbaru.
class Refresh extends ChangeNotifier {
  Refresh._();
  static final instance = Refresh._();
  void bump() => notifyListeners();
}

/// Pengguna yang sedang login.
class Session extends ChangeNotifier {
  Session._();
  static final instance = Session._();

  static const _tokenKey = 'batour_token';

  String? token;
  Map<String, dynamic>? user;
  bool ready = false;

  bool get loggedIn => token != null && user != null;
  bool get isAdmin => user?['role'] == 'admin';
  String get userId => '${user?['id'] ?? ''}';
  String get name => (user?['name'] as String?) ?? '';
  String get email => (user?['email'] as String?) ?? '';
  String get phone => (user?['phone'] as String?) ?? '';

  /// Dipanggil sekali saat aplikasi dibuka: pulihkan login terakhir.
  Future<void> restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final t = prefs.getString(_tokenKey);
      if (t != null) {
        token = t;
        final res = await Api.instance.get('auth/me');
        user = Map<String, dynamic>.from(res['user'] as Map);
      }
    } on ApiException catch (e) {
      // Token ditolak server: anggap belum login. Gangguan jaringan: tetap coba lagi nanti.
      if (e.status == 401) await clear();
    } catch (_) {
      await clear();
    }
    ready = true;
    notifyListeners();
  }

  Future<void> set(String t, Map<String, dynamic> u) async {
    token = t;
    user = u;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, t);
    notifyListeners();
  }

  void updateUser(Map<String, dynamic> u) {
    user = u;
    notifyListeners();
  }

  Future<void> clear() async {
    token = null;
    user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    notifyListeners();
  }
}

class Api {
  Api._();
  static final instance = Api._();

  Uri _uri(String path, [Map<String, String>? query]) {
    final u = Uri.parse('${AppConfig.apiBase}/$path');
    return (query == null || query.isEmpty) ? u : u.replace(queryParameters: query);
  }

  Map<String, String> _headers({bool json = false}) {
    final t = Session.instance.token;
    return {
      if (json) 'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (t != null) 'Authorization': 'Bearer $t',
      if (t != null) 'X-Token': t,
    };
  }

  dynamic _decode(http.Response r) {
    dynamic data;
    try {
      data = r.body.isEmpty ? null : jsonDecode(utf8.decode(r.bodyBytes));
    } catch (_) {
      throw ApiException(
          'Server mengirim balasan yang tidak dikenal. Pastikan alamat API di app_config.dart benar dan Apache aktif.',
          status: r.statusCode);
    }
    if (r.statusCode >= 200 && r.statusCode < 300) return data;
    final map = data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
    throw ApiException((map['error'] as String?) ?? 'Terjadi kesalahan (${r.statusCode})',
        status: r.statusCode, data: map);
  }

  Future<dynamic> _send(Future<http.Response> Function() call, {required bool mutating}) async {
    try {
      final res = await call().timeout(const Duration(seconds: 30));
      final data = _decode(res);
      if (mutating) Refresh.instance.bump();
      return data;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(
          'Tidak bisa terhubung ke server. Pastikan XAMPP (Apache dan MySQL) sedang berjalan.');
    }
  }

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send(() => http.get(_uri(path, query), headers: _headers()), mutating: false);

  Future<dynamic> post(String path, [Map<String, dynamic>? body]) => _send(
      () => http.post(_uri(path), headers: _headers(json: true), body: jsonEncode(body ?? {})),
      mutating: true);

  Future<dynamic> put(String path, Map<String, dynamic> body) => _send(
      () => http.put(_uri(path), headers: _headers(json: true), body: jsonEncode(body)),
      mutating: true);

  Future<dynamic> delete(String path) =>
      _send(() => http.delete(_uri(path), headers: _headers()), mutating: true);

  Future<dynamic> upload(String path,
      {required String field,
      required List<MapEntry<String, Uint8List>> files,
      Map<String, String> fields = const {}}) {
    return _send(() async {
      final req = http.MultipartRequest('POST', _uri(path))
        ..headers.addAll(_headers())
        ..fields.addAll(fields);
      for (final f in files) {
        req.files.add(http.MultipartFile.fromBytes(field, f.value, filename: f.key));
      }
      return http.Response.fromStream(await req.send());
    }, mutating: true);
  }

  // ------------------------------------------------------------- akun

  Future<void> login(String email, String password) async {
    final r = await post('auth/login', {'email': email.trim(), 'password': password});
    await Session.instance.set(r['token'] as String, Map<String, dynamic>.from(r['user'] as Map));
  }

  Future<void> register(
      {required String name,
      required String email,
      required String phone,
      required String password}) async {
    final r = await post('auth/register', {
      'name': name.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'password': password,
    });
    await Session.instance.set(r['token'] as String, Map<String, dynamic>.from(r['user'] as Map));
  }

  Future<void> updateProfile({String? name, String? phone}) async {
    final r = await put('auth/me', {
      if (name != null) 'name': name,
      if (phone != null) 'phone': phone,
    });
    Session.instance.updateUser(Map<String, dynamic>.from(r['user'] as Map));
  }

  Future<void> changePassword(String oldPassword, String newPassword) =>
      post('auth/password', {'oldPassword': oldPassword, 'newPassword': newPassword});

  // ---------------------------------------------------------- katalog

  Future<List<Map<String, dynamic>>> _list(String path, {Map<String, String>? query}) async {
    final r = await get(path, query: query);
    return (r as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<List<Map<String, dynamic>>> branches() => _list('branches');
  Future<void> updateBranch(String id, String name, String address) =>
      put('branches/$id', {'name': name, 'address': address});

  Future<List<Map<String, dynamic>>> destinations() => _list('destinations');
  Future<List<Map<String, dynamic>>> homestays({String? branchId}) =>
      _list('homestays', query: branchId == null ? null : {'branchId': branchId});

  /// Satu destinasi / homestay. [collection] = 'destinations' atau 'homestays'.
  Future<Map<String, dynamic>> item(String collection, String id) async =>
      Map<String, dynamic>.from(await get('$collection/$id') as Map);

  Future<String> create(String collection, Map<String, dynamic> data) async {
    final r = await post(collection, data);
    return (r as Map)['id'] as String;
  }

  Future<void> update(String collection, String id, Map<String, dynamic> data) =>
      put('$collection/$id', data);

  Future<void> remove(String collection, String id) => delete('$collection/$id');

  // ------------------------------------------------------------- foto

  Future<void> addPhotos(String collection, String id, List<XFile> files) async {
    final list = <MapEntry<String, Uint8List>>[];
    for (var i = 0; i < files.length; i++) {
      final name = files[i].name.isEmpty ? 'foto$i.jpg' : files[i].name;
      list.add(MapEntry(name, await files[i].readAsBytes()));
    }
    await upload('photos/$collection/$id', field: 'files[]', files: list);
  }

  Future<void> removePhoto(int photoId) => delete('photos/$photoId');
  Future<void> setCover(int photoId) => post('photos/$photoId/cover');

  // ---------------------------------------------------- ketersediaan

  Future<Set<DateTime>> bookedDates(String homestayId) async {
    final r = await get('availability', query: {'homestayId': homestayId});
    return ((r['dates'] as List?) ?? const [])
        .map((e) => toDate(e))
        .whereType<DateTime>()
        .map(dateOnly)
        .toSet();
  }

  Future<List<Map<String, dynamic>>> locksOn(DateTime day) =>
      _list('availability/day', query: {'date': ymd(day)});

  Future<void> block(String homestayId, DateTime from, DateTime to, String note) =>
      post('availability/block',
          {'homestayId': homestayId, 'from': ymd(from), 'to': ymd(to), 'note': note});

  Future<void> unblock(String homestayId, DateTime day) =>
      post('availability/unblock', {'homestayId': homestayId, 'date': ymd(day)});

  // ---------------------------------------------------------- pesanan

  Future<List<Map<String, dynamic>>> bookings() => _list('bookings');

  Future<Map<String, dynamic>> booking(String id) async =>
      Map<String, dynamic>.from(await get('bookings/$id') as Map);

  Future<String> createHomestayBooking({
    required String homestayId,
    required DateTime checkIn,
    required DateTime checkOut,
    required int guests,
  }) async {
    final r = await post('bookings/homestay', {
      'homestayId': homestayId,
      'checkIn': ymd(checkIn),
      'checkOut': ymd(checkOut),
      'guests': guests,
    });
    return (r as Map)['id'] as String;
  }

  Future<String> createTourBooking({
    required List<String> destinationIds,
    required int participants,
    required DateTime tourDate,
    required bool withGuide,
  }) async {
    final r = await post('bookings/tour', {
      'destinationIds': destinationIds,
      'participants': participants,
      'tourDate': ymd(tourDate),
      'withGuide': withGuide,
    });
    return (r as Map)['id'] as String;
  }

  Future<void> pay(String bookingId, Uint8List proof, String type) => upload(
        'bookings/$bookingId/pay',
        field: 'proof',
        files: [MapEntry('bukti.jpg', proof)],
        fields: {'type': type},
      );

  Future<void> cancel(String id, {String? reason}) =>
      post('bookings/$id/cancel', {if (reason != null) 'reason': reason});
  Future<void> confirm(String id) => post('bookings/$id/confirm');
  Future<void> reject(String id, {String? reason}) =>
      post('bookings/$id/reject', {if (reason != null) 'reason': reason});
  Future<void> complete(String id) => post('bookings/$id/complete');
  Future<int> sweep() async => ((await post('bookings/sweep')) as Map)['released'] as int? ?? 0;

  Future<void> seed() => post('admin/seed');
}
