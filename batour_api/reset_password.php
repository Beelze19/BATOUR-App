<?php
// Atur ulang password seorang pengguna (untuk "Lupa password").
// Jalankan di terminal (bukan lewat browser):
//   C:\xampp\php\php.exe reset_password.php email@contoh.com PasswordBaru123
if (PHP_SAPI !== 'cli') {
    exit("Jalankan lewat terminal.\n");
}
require __DIR__ . '/lib.php';

$email = strtolower($argv[1] ?? '');
$pass = $argv[2] ?? '';
if ($email === '' || strlen($pass) < 6) {
    exit("Pemakaian: php reset_password.php email password_baru (min. 6 karakter)\n");
}
$n = q('UPDATE users SET password_hash = ? WHERE email = ?', [password_hash($pass, PASSWORD_DEFAULT), $email])->rowCount();
echo $n > 0 ? "Password untuk $email berhasil diubah.\n" : "Email tidak ditemukan.\n";
