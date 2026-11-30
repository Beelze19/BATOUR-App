import '../data/api.dart';

class AuthService {
  Future<void> signIn(String email, String password) =>
      Api.instance.login(email, password);

  /// Daftar akun baru. Akun pertama di database otomatis menjadi admin;
  /// akun berikutnya 'user'. Role juga bisa diubah lewat phpMyAdmin (tabel users).
  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) =>
      Api.instance.register(
          name: name, email: email, phone: phone, password: password);

  Future<void> changePassword(String oldPassword, String newPassword) =>
      Api.instance.changePassword(oldPassword, newPassword);

  Future<void> signOut() => Session.instance.clear();

  static String errorText(Object e) {
    final s = e.toString();
    return s.startsWith('Exception: ') ? s.substring(11) : s;
  }
}
