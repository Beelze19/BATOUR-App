@echo off
REM Setup sekali saja. Jalankan dari folder batour_app (klik dua kali atau dari terminal VS Code).
echo [1/3] Membuat folder web...
call flutter create . --org com.batour --project-name batour --platforms=web
if errorlevel 1 goto gagal
if exist test\widget_test.dart del test\widget_test.dart
echo [2/3] Mengunduh paket...
call flutter pub get
if errorlevel 1 goto gagal
echo [3/3] Selesai. Isi lib\firebase_options.dart, lalu tekan F5 di VS Code.
goto :eof
:gagal
echo Gagal. Salin pesan error di atas dan kirim ke saya.
