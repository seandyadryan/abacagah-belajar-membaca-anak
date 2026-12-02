# Abacagah

Game edukasi membaca bahasa Indonesia untuk anak sekitar usia lima tahun. Giga mengajak anak bermain di Kampung Kata melalui 5 dunia, 30 pelajaran, 139 aktivitas, dan 6 cerita mini. Godot 4.7.2 Standard, GDScript, dan renderer Compatibility.

- **Nama Android** Abacagah : Belajar Membaca Anank
- **Application ID** `com.deploydulupulangnanti.abacagal`
- **Developer** PT Deploy Dulu Pulang Nanti
- **Dukungan** seandyadryan2@gmail.com

## Coba di HP

1. Pasang `dist/Abacagah-debug.apk` di perangkat Android. Izinkan pemasangan dari sumber tepercaya yang Anda gunakan untuk membuka APK bila Android menanyakannya.
2. Buka Abacagah. Ketuk **Mulai**, dengarkan Giga, lalu ketuk kartu **a**. Gunakan **Dengar ulang** kapan pun diperlukan.
3. Ketuk **Lanjut** setelah setiap jawaban benar. Selesaikan empat aktivitas untuk mendapat stiker pertama.
4. Untuk mencoba dunia lain, masuk melalui **Orang Tua**, jawab pertanyaan gerbang, lalu pilih **Pilih titik awal belajar**. Progres tersimpan untuk tiap profil.

Di latihan kereta, ketuk gerbong dan tempatnya atau seret gerbong ke tempatnya. Bacaan bisa diputar bersama Giga, dan kata dapat diketuk satu per satu. Area Orang Tua juga memuat kelola profil, opsi suara, mode minim gerak, jeda sesi, dan kebijakan privasi.

## Proyek dan rilis

Buka `game/project.godot` dengan Godot 4.7.2 Standard. Jalankan scene utama dengan **F6** setelah membuka `main.tscn`, atau **F5** dari proyek.

Untuk mengekspor di Windows, pasang Godot 4.7.2 dan template ekspornya, lalu atur JDK dan Android SDK di Editor Settings. AAB menargetkan API 36 dengan Gradle dan memerlukan SDK 36.

```powershell
./tools/build-android.ps1 -Godot 'C:/path/Godot_v4.7.2-stable_win64_console.exe'
```

Keluaran ada di `dist/`. Skrip akan meminta kata sandi keystore rilis bila variabel lingkungannya belum disetel. Gunakan `-DebugOnly` untuk hanya membuat APK debug. Simpan keystore dan kata sandi secara terpisah dari Git.

Materi daftar aplikasi, tangkapan layar dan video tersedia di [play-store](play-store/README.md). Kebijakan privasi tersedia di [index.html](index.html), ringkasan pengujian di [PENGUJIAN.md](PENGUJIAN.md), serta kredit di [AUDIO_CREDITS.md](AUDIO_CREDITS.md) dan [CREDITS_VISUAL.md](CREDITS_VISUAL.md).
