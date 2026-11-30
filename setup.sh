#!/usr/bin/env bash
set -e
flutter create . --org com.batour --project-name batour --platforms=web
rm -f test/widget_test.dart
flutter pub get
echo "Selesai. Isi lib/firebase_options.dart, lalu jalankan: flutter run -d chrome"
