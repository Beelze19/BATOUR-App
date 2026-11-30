# Panduan: BATOUR di Chrome dengan XAMPP + phpMyAdmin

## A. Pasang (sekali saja)
1. **XAMPP** (apachefriends.org), pilih versi dengan **PHP 8.1 atau lebih baru**.
2. **Flutter SDK**, **Google Chrome**, **VS Code** + ekstensi **Flutter**. Cek `flutter doctor`
   (peringatan Android Studio boleh diabaikan).

## B. Siapkan server dan database
1. Buka **XAMPP Control Panel**, klik **Start** pada **Apache** dan **MySQL** (keduanya harus hijau).
2. Salin folder **`batour_api`** ke **`C:\xampp\htdocs\batour_api`**.
3. Buka **http://localhost/phpmyadmin**.
4. Klik tab **Import** > **Choose File** > pilih `C:\xampp\htdocs\batour_api\schema.sql` > **Import** (tombol paling bawah).
   Di kiri akan muncul database **batour** berisi 7 tabel: users, branches, destinations, homestays, photos, bookings, availability.
5. Tes server: buka **http://localhost/batour_api/index.php/ping** di Chrome.
   Harus muncul `{"ok":true,...}`.
6. Jika MySQL Anda memakai password (bawaan XAMPP kosong), ubah `DB_PASS` di `batour_api/config.php`.
   Ganti juga `JWT_SECRET` dengan teks acak panjang.

## C. Jalankan aplikasi
1. Di VS Code: **File > Open Folder** > folder **`batour_app`**.
2. Terminal VS Code (Ctrl + `), jalankan: `.\setup.bat` (hanya sekali).
3. Jika Apache bukan di port 80 (misal 8080), ubah `apiBase` di `lib/core/app_config.dart`.
4. Tekan **F5** (pilih **BATOUR (Chrome)**) atau `flutter run -d chrome --web-port 5000`.
5. Klik **Daftar**. **Akun pertama otomatis menjadi admin.** Akun berikutnya adalah pengguna biasa.
6. Di Dashboard admin, klik **Isi data contoh** (3 cabang, 6 kamar, 4 destinasi).
7. Untuk menguji sisi pengguna: Keluar, lalu Daftar akun kedua.

## D. Mengelola data lewat phpMyAdmin
- Tabel `users`: ubah kolom `role` menjadi `admin` / `user`.
- Tabel `bookings`: semua pesanan. `availability`: kunci tanggal kamar.
- Lupa password seorang pengguna, jalankan di terminal:
  `C:\xampp\php\php.exe C:\xampp\htdocs\batour_api\reset_password.php email@contoh.com PasswordBaru123`

## E. Masalah umum
| Gejala | Solusi |
|---|---|
| "Tidak bisa terhubung ke server" | Apache belum Start, atau `apiBase` di app_config.dart salah |
| `/ping` tidak tampil JSON | Folder harus bernama `batour_api` di `htdocs` |
| "Kesalahan database" | MySQL belum Start, schema.sql belum diimport, atau `DB_PASS` salah |
| Login lalu "Silakan login dulu" terus | Header Authorization terbuang: pastikan file `.htaccess` ikut tersalin (file tersembunyi) |
| Unggah foto gagal | Foto > 2 MB: naikkan `upload_max_filesize` dan `post_max_size` di `C:\xampp\php\php.ini`, lalu Restart Apache |
| Foto tidak tampil | Cek folder `batour_api/storage` bisa ditulis; buka alamat foto langsung di Chrome |
| `PHP parse error` | PHP di bawah 8.1, perbarui XAMPP |
| Layar putih | F12 di Chrome > tab Console, kirim pesan errornya |
