import '../data/api.dart';

/// Mengisi data CONTOH (3 cabang, 6 kamar, 4 destinasi) agar aplikasi
/// langsung bisa dicoba. Semua harga hanya contoh: ubah lewat panel admin.
class Seed {
  static Future<void> run() => Api.instance.seed();
}
