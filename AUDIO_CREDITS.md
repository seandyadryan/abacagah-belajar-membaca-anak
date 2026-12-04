# Kredit audio Abacagah

| Audio | Berkas | Asal |
|---|---|---|
| Narasi Giga, petunjuk, bacaan, dan umpan balik | `game/assets/voice/*.ogg` | Naskah orisinal Abacagah, dibuat dengan sintesis AI Supertonic 3, preset perempuan F4, bahasa Indonesia. |
| Halo, Giga! | `jingle.ogg` | Komposisi bambu sintetis dan perkusi orisinal, 10 detik. |
| Ayo Baca Bersama | `singalong.ogg` + klip `song[]` | Iringan orisinal 48 detik dengan frasa panggil-jawab berbahasa Indonesia yang dibacakan oleh Giga. |
| Kampung Kata | `kampung.ogg` | Instrumental sintetis orisinal 20 detik untuk pengulangan di peta dan layar stiker. |
| Ketuk, sambung, balik halaman, stiker, benar, dan selesai | `tap.ogg`, `connect.ogg`, `page.ogg`, `sticker.ogg`, `correct.ogg`, `finish.ogg` | Efek orisinal dari sintesis lokal. |

Supertonic 3 © 2026 Supertone Inc. Bobot model tersedia dengan lisensi BigScience Open RAIL-M. Pasal 6 menyatakan bahwa pemberi lisensi tidak mengklaim hak atas keluaran yang dihasilkan, dengan ketentuan penggunaan dalam lisensi tetap berlaku. Narasi dihasilkan oleh AI dan diproses untuk tempo belajar, perataan level, dan format Ogg Vorbis. Paket game hanya membawa hasil render audio. [Model Supertonic 3](https://huggingface.co/supertone-oss-archive/supertonic-3) · [Teks lisensi](https://huggingface.co/supertone-oss-archive/supertonic-3/raw/main/LICENSE)

Manifest `game/data/voice_manifest.json` mencatat preset, revisi model, naskah, lokasi, serta status setiap klip. Pemeriksaan mesin mencakup dekode berkas, level audio, pembacaan dalam Godot, dan sampel transkripsi. Entri tetap ditandai untuk uji dengar penutur Indonesia sebelum penilaian akhir pelafalan. Video promosi rilis awal menggunakan narasi eSpeak NG.

## Membuat ulang narasi lokal

Unduh bobot publik yang dipatok ke revisi yang tercatat. Setelah unduhan ini, sintesis berjalan offline.

~~~powershell
uv pip install supertonic==1.3.1 imageio-ffmpeg
hf download supertone-oss-archive/supertonic-3 --revision aafc6e32416a594460b32413efc49d7fe4ce6d46 --local-dir .tools/supertonic-3
python tools/build_audio.py --model-dir .tools/supertonic-3 --output .tools/narasi-baru
~~~

Ubah preset pada `voice_profile` di sumber `tools/build_curriculum.py`, lalu jalankan generator tersebut untuk memperbarui manifest. Opsi `--samples` membuat klip sapaan, vokal, dan sampel pelafalan saja. Opsi `--only-new` merender nama berkas yang belum ada di tujuan. Opsi `--music` juga membuat ulang musik dan efek. Jalankan tanpa `--output` untuk memasang hasil lengkap ke direktori suara Godot.
