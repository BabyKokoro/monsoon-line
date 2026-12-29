# Tools: Monsoon Line

Alat untuk melanjutkan pengerjaan di komputer atau sesi baru. Diuji di Linux.

## Memasang

    sh tools/dev/setup.sh
    . tools/dev/env.sh

Semua alat masuk ke `/tmp/ml`. Tempat lain dapat dipilih dengan `WORK=/tempat/lain`. Jalankan `env.sh` di setiap shell baru. Untuk memasang sebagian saja, tulis `godot`, `characters`, `models`, atau `browser` di belakang perintah pertama.

| Bagian | Isi | Dipakai untuk |
|---|---|---|
| `godot` | Godot 4.8 dan template web | Tes, gambar, versi web |
| `characters` | Blender 5.3.1 sebagai modul Python (`bpy`), tubuh dasar MPFB2, dan bentuk wajah MakeHuman (CC0, versinya dikunci) | Membuat karakter dan lengan |
| `models` | `meshoptimizer` dan `@gltf-transform/core` | Membuang segitiga yang tidak terlihat dari lengan dan senjata |
| `browser` | `puppeteer-core`. Chrome dan `xvfb-run` harus sudah ada | Mengukur versi web |

Setelah itu impor proyek satu kali: `sh tools/dev/import.sh`. Ulangi setiap kali ada model atau gambar baru.

## Tes

| Perintah | Isi |
|---|---|
| `sh data/run_tests.sh` | Data, pustaka karakter, batas fps. Simpan data hasil generator ke commit lebih dulu |
| `$GODOT --headless --path game -s res://tests/run_tests.gd` | Tes dasar |
| `$GODOT --headless --fixed-fps 60 --path game -s res://tests/play_test.gd` | Tes bermain, beberapa menit |
| `$GODOT --headless --path game -s res://tests/sound_test.gd` | Suara |

## Gambar dan pengukuran

| Perintah | Hasil |
|---|---|
| `sh tools/dev/shoot.sh fighters elias_marlow` | Karakter dari depan, samping, belakang, dan wajah. Tulis `menu` untuk seluruh layar Fighters |
| `sh tools/dev/shoot.sh hands ironhorn` | Senjata di tangan saat diam dan saat inspect |
| `sh tools/dev/shoot.sh holds elias_marlow:-,tern` | Cara tubuh memegang senjata di Fighters. `-` berarti tangan kosong |
| `sh tools/dev/shoot.sh aim tern` | Senjata di tangan dari pinggul dan saat membidik |
| `sh tools/dev/shoot.sh cover` | Berapa persen layar yang tertutup tangan dan senjata |
| `sh tools/dev/shoot.sh reload tern` | Dua belas gambar isi ulang, dengan sudut tekuk pergelangan |
| `sh tools/dev/shoot.sh effects` | Kilat laras, lubang peluru pada empat bahan, dan darah searah tembakan |
| `sh tools/dev/shoot.sh wrists` | Sudut tekuk pergelangan untuk semua senjata |
| `sh tools/dev/shoot.sh walk straight` | Dua belas gambar dari satu langkah, dari depan, samping, dan belakang. Tulis `turn` untuk belokan, atau arah dan kecepatan seperti `90,2.65` |
| `sh tools/dev/shoot.sh weapon_cost ironhorn` | Waktu menggambar lengan dan senjata secara terpisah |
| `sh tools/dev/serve.sh` lalu `node tools/dev/browser/measure.cjs` | Menjalankan versi trial di Chrome, mencatat waktu per gambar dan error |

Gambar tersimpan di `$WORK/shots`. Tanpa kartu grafis, waktu yang tercatat hanya berguna untuk membandingkan sebelum dan sesudah. Ukuran sebenarnya tetap Graphics check di laptop acuan.

## Tangan dan senjata orang pertama

1. `python3 hands.py -p heron` di `tools/blender` menghitung pegangan dan menyimpan gambarnya di `/tmp/h`.
2. Setelah `export_hands.py` atau `export_viewmodels.py`, jalankan `sh tools/meshes/light_view.sh`. File yang sudah ringan dilewati. Selalu mulai dari hasil ekspor, bukan dari file yang sudah diringankan.

## Membuat karakter

Kerjakan dari `tools/blender`, setelah `env.sh`:

1. Ubah pakaian dan wajah di `outfits.py` dan `people.py`.
2. `python3 ../dev/character.py marlow front,back,face` menampilkan hasil sebelum bake dan melaporkan bagian yang mengawang.
3. `python3 export_people.py marlow 2048 ../../game/assets/starters` menjalankan bake. Prosesnya lama, jadi jalankan di latar belakang.
4. `python3 add_rest.py starters/char_reef`, `python3 far_model.py starters/char_reef`, lalu `python3 add_rest.py starters/char_reef_far`. Setelah itu `python3 mend_arms.py starters/char_reef starters/char_reef_far` merapatkan ujung lengan baju dan melepaskan titik yang terikat ke tangan sebelahnya.
5. `sh tools/dev/import.sh`, tes, lalu simpan ke pustaka dengan `tools/characters/library.py save`.

`ember` adalah Wei, `reef` adalah Reid, `luo` adalah Luo, dan `marlow` adalah Elias. Nama file mengikuti pihaknya, jadi satu folder berisi paling banyak satu karakter dari tiap pihak.

## Menayangkan versi trial

    sh tools/web/build.sh test
    sh tools/web/deploy.sh test

Versi utama diperbarui otomatis oleh workflow `web` setelah pemilik proyek melakukan merge.
