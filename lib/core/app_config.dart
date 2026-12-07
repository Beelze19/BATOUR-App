/// Pengaturan aplikasi. Ubah nilai di sini sesuai kebutuhan.
class AppConfig {
  /// Alamat API PHP (XAMPP). Tanpa garis miring di akhir.
  /// Folder batour_api harus ada di C:\xampp\htdocs\batour_api
  static const apiBase = 'http://localhost/batour_api/index.php';

  /// Batas waktu pembayaran setelah memesan.
  /// Harus SAMA dengan PAYMENT_WINDOW_MINUTES di batour_api/config.php.
  static const paymentWindow = Duration(minutes: 30);

  /// Persentase DP dari total (samakan dengan DP_PERCENT di config.php).
  static const dpPercent = 30;

  /// CONTOH: biaya transport dan guide per tour (samakan dengan config.php).
  /// Harga final dihitung ulang oleh server, jadi angka di sini hanya tampilan.
  static const num transportFee = 150000;
  static const num guideFee = 200000;

  /// Awalan nomor Virtual Account acak (hanya tampilan, bukan VA asli).
  static const vaPrefix = '88';

  /// Nomor WhatsApp admin yang ditampilkan di halaman Profil.
  static const adminWhatsapp = '08xxxxxxxxxx';

  /// Seberapa sering data di layar diperbarui dari server.
  static const pollInterval = Duration(seconds: 6);

  /// Lokasi cuaca di Beranda (pusat Kota Batam) dan seberapa sering diperbarui.
  /// Sumber data: Open-Meteo.com (gratis, tanpa kunci API).
  static const weatherCity = 'Batam';
  static const weatherLat = 1.1301;
  static const weatherLon = 104.0529;
  static const weatherRefresh = Duration(minutes: 10);
}
