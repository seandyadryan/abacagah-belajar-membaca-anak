# Pengujian Abacagah 1.0.0

Pengujian dilakukan pada 2 Desember 2026 dengan Godot 4.7.2 Standard dan Android SDK 36.

## Godot dan materi

- Uji otomatis memuat 5 dunia, 30 pelajaran, 139 aktivitas, dan 280 klip narasi dengan 0 kegagalan. Prasyarat, ID pelajaran, jawaban, gambar dan audio setiap aktivitas diperiksa.
- Uji adegan memeriksa Mulai, pengulangan bunyi, jawaban benar dan salah, pencegahan hadiah ganda, buka pelajaran, stiker, pengaturan suara, gerakan minimal, pemisahan profil, pilihan titik awal, kereta dengan ketukan, sorot kata, pertanyaan bergambar, dan reset progres.
- UI dijalankan pada Godot Compatibility dengan GPU Intel UHD. Tangkapan diambil pada rasio 16:9, 1:1, 4:3, dan 10:16. Pemeriksaan visual memperbaiki teks petunjuk yang tertutup oleh kartu.

```powershell
& $godot --headless --path game --editor --quit
& $godot --headless --path game --audio-driver Dummy --script res://qa/validate.gd
```

## Build dan Android

- APK debug dan AAB rilis memuat `com.deploydulupulangnanti.abacagal`, versi 1.0.0, minSdk 24 dan targetSdk 36. ABI disertakan untuk arm64-v8a, armeabi-v7a, dan x86_64. Manifest mematikan cadangan dan tidak meminta izin jaringan, mikrofon, atau kamera.
- `apksigner` memverifikasi APK debug. `jarsigner` dan `bundletool` memverifikasi AAB di `dist/`. AAB mendeklarasikan penyelarasan 16 KiB, dengan sertifikat upload alias `abacagah`, SHA-256 `C1:AB:2A:EE:24:17:2A:C8:BB:94:2A:C2:C3:1B:96:C8:CE:85:1B:C5:03:B4:30:E8:9F:B1:FD:F2:66:D3:7B:DD`.
- APK dipasang di emulator Android 16 x86_64. Emulator SwiftShader menampilkan kesalahan penautan shader yang diketahui Godot. Uji dilanjutkan dengan GPU host Intel UHD. Pengukuran peluncuran dingin yang berhasil di emulator adalah 11,9 detik. [Isu renderer Godot #109550](https://github.com/godotengine/godot/issues/109550)
- Uji lewat sentuhan ADB dalam mode pesawat dengan Wi-Fi mati menyelesaikan Kenalan dengan a sampai stiker padi muncul. Uji mencakup dua ketukan Dengar ulang, respons atas jawaban keliru, dan empat jawaban benar. Sesudah ditutup paksa dan dibuka kembali, Lanjutkan masuk ke Kenalan dengan i dan stiker sebelumnya tetap tersimpan.
- Tangkapan tablet dan foldable berasal dari layar game pada simulasi rasio. Cakupan perangkat fisik masih perlu diuji.

## Audio

Empat klip sampel dibuat sebelum paket lengkap. Semua klip bisa dibuka sebagai stream Godot. Pemeriksaan fonem eSpeak membedakan `a`, `ba`, `bi`, `bu`, `buku`, `Ini buku`, `enak` dan `emas`. Status manifest menandai pelafalan dan kualitas intonasi untuk uji dengar penutur Indonesia. Suara pengajar dan vokal latihan memakai sintesis lokal.

## Aset Play Store

`tools/verify_store_media.py` memeriksa 21 tangkapan layar, format dan berat berkas, rasio, ikon 512 × 512, gambar fitur 1024 × 500, serta dekode video H.264/AAC 1080p berdurasi 33 detik. Judul Play Store berisi 25 karakter, deskripsi singkat 76, deskripsi lengkap 1.273 dan catatan rilis 322 karakter.
