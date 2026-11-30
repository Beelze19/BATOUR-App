# BATOUR: Aplikasi Wisata Batam (Flutter Web + PHP + MySQL/phpMyAdmin)

Aplikasi berjalan di **Chrome** (Flutter Web). Datanya disimpan di **MySQL** (dikelola lewat **phpMyAdmin**
di XAMPP). Firebase tidak dipakai lagi.

```
Flutter (Chrome)  ->  API PHP (batour_api)  ->  MySQL (phpMyAdmin)
```

Isi paket:
```
batour_app/   <- aplikasi Flutter (buka folder ini di VS Code)
batour_api/   <- backend PHP + schema.sql (salin ke C:\xampp\htdocs\batour_api)
```

Langkah lengkap ada di **PANDUAN.md**.

> Kode ini belum pernah dikompilasi oleh pembuatnya. Jika ada error, kirim pesan error lengkapnya.

## Batasan
1. Virtual Account itu acak dan palsu (hanya tampilan, tidak bisa menerima uang). Untuk transaksi sungguhan pakai Midtrans/Xendit.
2. Tampilan diperbarui dengan polling (cek ulang tiap ~6 detik), bukan realtime murni.
3. Foto disimpan di folder `batour_api/storage`. Bukti bayar bisa dibuka siapa pun yang tahu alamat panjangnya (acak).
4. Password lupa tidak dikirim lewat email (versi lokal). Gunakan `reset_password.php`.
5. Belum ada: kuota tour per hari, harga weekend/anak-anak, paket gabungan, notifikasi push.
6. Harga/DP/biaya transport yang tampil di aplikasi (`app_config.dart`) harus sama dengan `batour_api/config.php`.
   Total harga selalu dihitung ulang oleh server.
