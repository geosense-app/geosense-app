# GeoSense

Flutter menampilkan data gempa MAGMA dari endpoint Korelasi NestJS.
Tab Panduan memuat skenario offline dari `assets/panduan.json`; langkah dan
atribusi masih berupa TODO karena teks sumber resmi belum diberikan.
Pencarian titik kumpul meminta lokasi foreground dan memakai data
OpenStreetMap melalui endpoint backend. Aplikasi tidak mengarang isi panduan
atau titik kumpul.

## Menjalankan Flutter

```sh
flutter pub get
# Chrome
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:3000
# Android emulator
# Start the emulator first; use 10.0.2.2 to reach the laptop host.
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
# HP asli di jaringan yang sama dengan laptop
# Ganti dengan IP laptop pada jaringan lokal.
flutter run --dart-define=API_BASE_URL=http://<IP-LAPTOP>:3000
```

Jalankan tes dan analisis dengan:

```sh
flutter analyze
flutter test
```

## Package Flutter tambahan

| Package | Versi | Sumber | Lisensi |
| --- | --- | --- | --- |
| `http` | `1.6.0` (constraint `^1.2.2`) | [pub.dev](https://pub.dev/packages/http) | BSD-3-Clause |
| `geolocator` | `^14.2.0` | [pub.dev](https://pub.dev/packages/geolocator) | MIT |
| `url_launcher` | `6.3.3` (constraint `^6.3.3`) | [pub.dev](https://pub.dev/packages/url_launcher) | BSD-3-Clause |

Keluarga font Inter dibundel lokal di `assets/fonts`; lisensinya SIL Open Font
License 1.1. Lokasi perkiraan hanya diminta saat layar Korelasi atau Panduan
digunakan, dan hanya selama aplikasi berjalan di foreground. Tanpa izin, query
curah hujan dikirim tanpa koordinat dan jarak tidak ditampilkan.

Lihat [Repository Backend](https://github.com/geosense-app/geosense-backend) untuk menjalankan API dan
penjelasan konfigurasi backend.
