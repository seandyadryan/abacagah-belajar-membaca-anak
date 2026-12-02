# Kredit audio Abacagah

| Audio | Berkas | Asal dan status |
|---|---|---|
| Narasi pengajar, seluruh materi, petunjuk, dan respons | `game/assets/voice/*.ogg` | Naskah orisinal Abacagah. Disintesis secara lokal dalam bahasa Indonesia melalui eSpeak NG 1.52.0. Audio tersedia offline. Status uji dengar dicatat per klip. |
| Halo, Giga! | `jingle.ogg` | Komposisi bambu sintetis dan perkusi orisinal, 10 detik. |
| Ayo Baca Bersama | `singalong.ogg` + klip `song[]` | Iringan orisinal, 48 detik, dengan frasa panggil-jawab bahasa Indonesia dan jeda. Vokal berupa suara sintetis berirama. |
| Kampung Kata | `kampung.ogg` | Instrumental sintetis orisinal, 20 detik. Dirancang berulang untuk peta dan layar stiker. |
| Ketuk, sambung, balik halaman, stiker, benar, dan selesai | `tap.ogg`, `connect.ogg`, `page.ogg`, `sticker.ogg`, `correct.ogg`, `finish.ogg` | Efek orisinal dari sintesis lokal. |

Manifest `game/data/voice_manifest.json` mencatat ID, naskah, lokasi, dan status pemeriksaan setiap klip. Empat sampel `bunyi_a`, `sampel_ba`, `sampel_buku`, dan `sampel_ini_buku` dirender sebelum produksi paket. Pengujian otomatis memeriksa pembukaan berkas dan membandingkan fonem vokal. Seluruh klip masih perlu uji dengar oleh penutur Indonesia untuk menilai pelafalan, intonasi, dan tempo belajar.

Paket game dan video menggunakan keluaran audio lokal. Implementasi eSpeak NG tersedia berdasarkan GPL v3 atau lebih baru dan tidak disertakan sebagai program dalam paket game. Model suara, musik, dan efek berlisensi dari layanan Runway atau Suno tidak disertakan. [eSpeak NG](https://github.com/espeak-ng/espeak-ng) · [Hak paket Suno Free](https://help.suno.com/en/articles/9601601)
