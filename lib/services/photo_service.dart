// Foto disimpan di folder storage/ pada server PHP, daftarnya di tabel `photos`.
// Halaman user memuat ulang data otomatis, jadi perubahan dari admin muncul
// di aplikasi user dalam beberapa detik.

import 'package:image_picker/image_picker.dart' show XFile;

import '../data/api.dart';

class PhotoService {
  final _api = Api.instance;

  Future<void> addPhotos(String col, String docId, List<XFile> files) =>
      _api.addPhotos(col, docId, files);

  Future<void> removePhoto(int photoId) => _api.removePhoto(photoId);

  Future<void> setCover(int photoId) => _api.setCover(photoId);

  /// Hapus data beserta semua fotonya.
  Future<void> deleteAll(String col, String docId) => _api.remove(col, docId);
}
