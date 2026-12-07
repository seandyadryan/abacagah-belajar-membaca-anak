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

## Audio versi 1.0.0

Empat klip sampel dibuat sebelum paket lengkap. Semua klip bisa dibuka sebagai stream Godot. Pemeriksaan fonem eSpeak membedakan `a`, `ba`, `bi`, `bu`, `buku`, `Ini buku`, `enak` dan `emas`. Status manifest menandai pelafalan dan kualitas intonasi untuk uji dengar penutur Indonesia. Suara pengajar dan vokal latihan memakai sintesis lokal.

## Aset Play Store

`tools/verify_store_media.py` memeriksa 21 tangkapan layar, format dan berat berkas, rasio, ikon 512 × 512, gambar fitur 1024 × 500, serta dekode video H.264/AAC 1080p berdurasi 33 detik. Materi 1.0.1 berisi judul 25 karakter, deskripsi singkat 76, deskripsi lengkap 1.505, dan catatan rilis 276 karakter.


## Pembaruan 1.0.1 · 4 Desember 2026

### Pilih Belajar

- Jalur dari tombol **Mulai Belajar** membuka satu deretan berisi 12 kategori. Uji adegan menyelesaikan 51 kegiatan kategori melalui pemutar dan alur aktivitas Godot.
- Uji membedakan geser dan ketuk lewat mouse serta layar sentuh, termasuk saat titik akhir geser baru diterima ketika jari dilepas. Uji juga memeriksa ketukan hati tanpa membuka latihan, jumlah favorit, posisi kembali dari Warna, data favorit antarprofil, dan posisi latihan setelah data lokal dibaca ulang.
- Dua tangkapan layar 1600 × 900 menampilkan enam kartu pertama dan enam kartu terakhir. Simulasi 720 × 405 memperlihatkan empat kartu dan sebagian tepi kartu lain. Referensi visual pada pekerjaan ini mengikuti deskripsi yang ada di lampiran teks.
- Godot 4.7.2 Compatibility dijalankan melalui Godot MCP. Uji headless meliputi 30 pelajaran asli, 139 aktivitas asli, dan 401 klip.

### Suara Giga

- F1 dan preset perempuan lainnya dibandingkan sebagai titik awal. F4 dipilih untuk suara Giga. Lima sampel awal berisi sapaan, instruksi pisang, bo–la–bola, bunga, dan nyamuk.
- Sapaan dan instruksi pisang cocok pada transkripsi otomatis. Kata bunga dan nyamuk juga dikenali sebagai klip tersendiri. Pelafalan suku kata pendek tetap ditandai untuk uji dengar penutur Indonesia.
- Sebanyak 401 klip Ogg Vorbis mono 24 kHz bisa didekode. Uji Godot memeriksa bahwa playback lokal bergerak setelah sapaan dan setelah menekan **Dengar ulang**. Pada bo–la–bola, tiga klip terpisah menggerakkan tiga sorotan dengan jeda 0,5 detik antarstream. Ketukan baru membatalkan antrean sebelumnya.

### Paket Android

- APK debug dan AAB rilis menggunakan ID aplikasi `com.deploydulupulangnanti.abacagal` dan versi 1.0.1 (kode 2). Tanda tangan APK diperiksa dengan apksigner. AAB diperiksa dengan jarsigner dan bundletool.
- Kedua paket memuat 401 klip narasi dan konfigurasi kategori. Model dan dependensi Python Supertonic digunakan pada tahap pembuatan audio.
- APK final diuji melalui sentuhan di emulator Android 16, dalam mode pesawat dengan Wi-Fi mati. Tiga geseran tetap berada di katalog. Pengujian menandai favorit, membuka Warna, mengetuk **Dengar ulang**, memilih jawaban tepat, dan kembali ke posisi kartu yang sama.
- Setelah aplikasi ditutup paksa dan dibuka ulang, posisi kartu, favorit, langkah latihan Warna, serta progres dan stiker dari versi sebelumnya tetap tersimpan. Uji pemutaran dengan sinyal audio dilakukan pada mixer Godot di komputer pengembangan.

## Pembaruan 1.0.2 · 4 Desember 2026

- Uji Godot menyelesaikan 600 soal dan 13 pengenalan dari 12 kategori, serta memeriksa 139 aktivitas lama dan 585 klip. Setiap kategori memiliki 50 soal bernomor dengan target atau pilihan yang berbeda.
- Uji regresi mengetuk **bi** di layar pengenalan dan saat **bi** menjadi pilihan lain dalam soal. Antrean dan stream pengenalan menunjuk ke klip **bi**. Analisis formant berkas memisahkan bunyi vokal pada **ba**, **bi**, dan **bu**.
- Uji layar pembuka memeriksa keadaan pemuatan, sapaan lokal Giga, tombol **Ayo mulai**, dan penghentian sapaan saat beralih ke beranda. Tangkapan layar pembuka diambil dari Godot Compatibility pada resolusi 1280 × 720.
- APK versi 1.0.2 (kode 3) mencantumkan label `Abacagah : Belajar membaca anak`. Tanda tangan APK dan AAB serta struktur AAB lulus verifikasi. Skrip utama pada kedua paket identik dan kedua paket memuat 600 soal serta 585 klip lokal.
- Android 16 menerima pemasangan APK. Uji sentuhan Android terhenti setelah emulator melaporkan beberapa proses sistem tidak merespons. Uji pemutaran dan interaksi 1.0.2 diverifikasi di Godot.

## Pembaruan 1.0.3 · 4 Desember 2026

- Uji Godot mengirim ketukan layar sentuh beserta event mouse hasil emulasi untuk mengisi slot **bo** tepat sekali. Uji juga memeriksa bahwa pilihan salah tidak memindahkan **bo**, lalu ketukan **la** menyelesaikan **bola**.
- Uji berikutnya mengetuk **se**, menyeret **pe** ke papan atas, dan mengetuk **da** untuk menyelesaikan **sepeda**. Layar memuat tekstur sepeda dari aset yang sesuai.
- Sebanyak 104 kegiatan di kategori 2 dan 3 Suku Kata memakai ilustrasi sesuai kata sasaran, dengan 63 gambar berbeda termasuk 38 ilustrasi baru. Semua 613 kegiatan kategori dan 139 aktivitas Kampung Kata lulus uji bersama 586 klip.
- Tanda tangan APK dan AAB 1.0.3 (kode 4) serta struktur AAB lulus verifikasi. Kedua paket memuat 63 ilustrasi sasaran, petunjuk lokal baru, dan skrip utama yang identik.
- APK dipasang pada emulator Android 15. Dalam mode pesawat dengan Wi-Fi mati, ketukan pada **se**, **pe**, dan **da** mengisi slot atas satu per satu. Layar menampilkan gambar sepeda dan progres tersimpan ke soal berikutnya.

## Pembaruan 1.0.4 · 7 Desember 2026

- Kategori Hewan, Sayur, dan Buah masing-masing memiliki 50 nama jawaban berbeda. Semua nama memiliki ilustrasi dan klip pelafalan lokal yang cocok. Tiga kategori diuji bersama 12 kategori, 613 kegiatan kategori, 139 aktivitas Kampung Kata, dan 709 klip, tanpa kegagalan di Godot.
- Uji membuka kembali soal Buah dari posisi tersimpan. Tombol **Lanjut** sejajar dengan panel soal di bawah umpan balik. Sentuhan yang dimulai atau berakhir di luar tombol tidak memajukan soal. Ketukan yang seluruhnya di dalam tombol membuka tepat satu soal, termasuk saat event mouse emulasi ikut dikirim. Tangkapan layar Godot 1280 × 720 dan 720 × 405 menunjukkan tata letak baru.
- APK dan AAB 1.0.4 (kode 5) lulus verifikasi tanda tangan. Struktur AAB valid dan kedua paket memuat 150 nama, ilustrasi, serta klip lokal dengan skrip utama yang identik. Pengujian interaksi rilis ini menggunakan Godot.
