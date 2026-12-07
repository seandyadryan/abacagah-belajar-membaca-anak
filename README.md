# Abacagah

Game edukasi membaca bahasa Indonesia untuk anak sekitar usia lima tahun. Giga menyambut anak sebelum mengajak bermain di Kampung Kata melalui 5 dunia, 30 pelajaran, 139 aktivitas, dan 6 cerita mini. Pilih Belajar berisi 50 soal di setiap kategori, dengan 12 kategori dan latihan pengenalan. Godot 4.7.2 Standard, GDScript, dan renderer Compatibility.

- **Nama Android** Abacagah : Belajar membaca anak
- **Application ID** `com.deploydulupulangnanti.abacagal`
- **Developer** PT Deploy Dulu Pulang Nanti
- **Dukungan** seandyadryan2@gmail.com

## Coba di HP

1. Pasang `dist/Abacagah-v1.0.4-debug.apk` di perangkat Android. Izinkan pemasangan dari sumber tepercaya yang Anda gunakan untuk membuka APK bila Android menanyakannya.
2. Buka Abacagah. Ketuk **Mulai Belajar**, geser deretan kartu, lalu buka kategori. Gunakan **Dengar ulang** untuk mengulang instruksi atau ketuk hati untuk menyimpan favorit.
3. Ketuk **Jelajahi Kampung** dari layar utama untuk membuka lima dunia, pelajaran berurutan, cerita, lagu, dan Buku Stiker. Gunakan **Lanjutkan Pelajaran** untuk meneruskan posisi terakhir di Kampung Kata.
4. Area **Orang Tua** menyediakan pengaturan narasi, musik, efek, serta pilihan titik awal. Setiap profil menyimpan favorit dan progresnya sendiri.

Di latihan kereta, ketuk suku kata supaya langsung masuk ke slot berikutnya, atau seret ke papan atas. Latihan dua dan tiga suku kata menampilkan ilustrasi kata yang sedang dirangkai. Bacaan bisa diputar bersama Giga, dan kata dapat diketuk satu per satu. Area Orang Tua juga memuat kelola profil, opsi suara, mode minim gerak, jeda sesi, dan kebijakan privasi.

## Pilih Belajar dan suara Giga

Scene [Pilih Belajar](game/ui/pilih_belajar.tscn) memakai [scene kartu kategori](game/ui/category_card.tscn). Urutan, palet, ilustrasi, kegiatan, dan ID instruksi tersedia di [categories.json](game/data/categories.json). Sumber data yang dapat disunting ada di [tools/build_categories.py](tools/build_categories.py).

Kategori Hewan, Sayur, dan Buah masing-masing memiliki 50 nama berbeda. Daftar kosakata diatur di [build_picture_vocab.py](tools/build_picture_vocab.py). Tombol **Lanjut** berada di tengah panel soal di bawah umpan balik.

[Manifest narasi](game/data/voice_manifest.json) memuat 709 naskah, ID aset, preset Supertonic 3, dan lokasi berkas. Audio Ogg diputar langsung dari `game/assets/voice/`. [Panduan pembuatan ulang audio](AUDIO_CREDITS.md).

## Proyek dan rilis

Buka `game/project.godot` dengan Godot 4.7.2 Standard. Jalankan scene utama dengan **F6** setelah membuka `main.tscn`, atau **F5** dari proyek.

Untuk mengekspor di Windows, pasang Godot 4.7.2 dan template ekspornya, lalu atur JDK dan Android SDK di Editor Settings. AAB menargetkan API 36 dengan Gradle dan memerlukan SDK 36.

```powershell
./tools/build-android.ps1 -Godot 'C:/path/Godot_v4.7.2-stable_win64_console.exe'
```

Keluaran ada di `dist/`. Skrip akan meminta kata sandi keystore rilis bila variabel lingkungannya belum disetel. Gunakan `-DebugOnly` untuk hanya membuat APK debug. Simpan keystore dan kata sandi secara terpisah dari Git.

Materi daftar aplikasi, tangkapan layar dan video tersedia di [play-store](play-store/README.md). Kebijakan privasi tersedia di [index.html](index.html), ringkasan pengujian di [PENGUJIAN.md](PENGUJIAN.md), serta kredit di [AUDIO_CREDITS.md](AUDIO_CREDITS.md) dan [CREDITS_VISUAL.md](CREDITS_VISUAL.md).
