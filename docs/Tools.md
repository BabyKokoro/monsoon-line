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
| `$GODOT --headless --fixed-fps 60 --path game -s res://tests/bot_test.gd` | Bot: apa yang boleh diketahui, ketepatan, granat, saat buta, dan pertempuran 90 detik. Sekitar empat menit |
| `$GODOT --headless --fixed-fps 60 --path game -s res://tests/brain_test.gd` | Otak bot: peta dugaan, arah mata, rencana, lemparan bersama, dan serbuan shotgun. Sekitar satu menit |
| `$GODOT --headless --path game -s res://tests/sound_test.gd` | Suara |
| `sh tools/dev/same.sh [versi lama] ["1 2 3"] [detik]` | Memainkan pertarungan yang sama di versi lama dan versi ini, lalu membandingkan semua angkanya. Untuk perubahan yang tidak boleh mengubah perilaku |

## Gambar dan pengukuran

| Perintah | Hasil |
|---|---|
| `python3 tools/audio/build_voices.py` | Suara komentator dan radio. Pasang dulu: `sh tools/dev/setup.sh voices` |
| `python3 tools/audio/build_helmet.py` | Bunyi helm sendiri yang tertembak, dan telinga yang berdenging |
| `python3 tools/audio/build_charge.py` | Tombol, tanda siap, dan bunyi pelan C4 |
| `python3 tools/textures/build_sites.py` | Huruf A dan B di lantai |
| `python3 tools/audio/build_hits.py` | Suara peluru yang mengenai badan dan kepala, untuk telinga penembak, beserta ukurannya terhadap tembakan |
| `python3 tools/textures/build_signs.py` | Semprotan A dan B dengan panah, dan tulisan tombol C4 |
| `sh tools/dev/shoot.sh signs` | Semua tanda arah di dinding |
| `sh tools/dev/shoot.sh plant` | Tubuh yang memasang C4, dari samping dan depan, beserta sudut pergelangan |
| `sh tools/dev/shoot.sh charge` | C4 di tangan, saat dipasang, dan di lantai kedua lokasi, beserta sudut pergelangan |
| `sh tools/dev/catalog.sh` | Gambar setiap karakter, senjata, dan tempat dari semua arah ke `design/assets`. Beri satu id untuk membuat satu saja |
| `python3 tools/characters/limbs.py` | Membuat leher sepatu, ujung sepatu, dan pelindung lutut mengikuti kaki pada semua karakter di `game/assets`. Jalankan setelah karakter diekspor. `library.py use` menjalankannya sendiri |
| `python3 tools/characters/sleeves.py` | Lengan baju yang lurus dan bahu yang sama tinggi saat lengan menggantung. Jalankan setelah `limbs.py`. `library.py use` menjalankannya sendiri |
| `python3 tools/textures/sleeve_ember.py` | Lengan baju dan sarung tangan pemain sebagai Terrorist |
| `python3 tools/characters/seat_radio.py <file.glb>` | Memasukkan radio ke kantongnya pada model karakter Terrorist yang sudah jadi |
| `python3 tools/audio/check_voices.py` | Pengenal suara memeriksa apakah setiap ucapan masih terdengar benar |
| `python3 tools/audio/master_shots.py` | Memperkuat rekaman tembakan, selalu dari rekaman aslinya |
| `sh tools/dev/shoot.sh bots` | Pose bertarung: membidik, jongkok, mengisi peluru, melempar. Tulis `throw` untuk lemparan saja |
| `sh tools/dev/shoot.sh shoulder tern` | Bot dengan senjata dibawa, siaga, membidik, berlutut, dan menyamping. Mencatat jarak mata dari garis pembidik dan sudut pergelangan |
| `sh tools/dev/shoot.sh grip tern` | Kedua tangan dari dekat dan dari tujuh sisi, saat santai dan membidik |
| `sh tools/dev/shoot.sh stances elias_marlow:swiftlet,tern` | Tombol Aim di Fighters dari empat sisi |
| `sh tools/dev/shoot.sh pose_sights`, lalu `pose_ready` | Mencari angka pose membidik dan siaga untuk `game/core/shoulder.gd`. Dipakai saat ada senjata baru |
| `LEVEL=normal SEED=1 sh tools/dev/measure.sh match "" 10` | Mengukur kesulitan: pemain buatan yang selalu bermain sama melawan bot selama 10 menit. Mencatat kill, mati, kerusakan per menit, granat, dan arah laras |
| `sh tools/dev/shoot.sh rush` | Tiga serbuan shotgun dari atas, dan peta dugaan pada detik 0, 4, 9, dan 14 |
| `sh tools/dev/shoot.sh fight` | Pertarungan dari mata pemain |
| `sh tools/dev/shoot.sh tactics` | Tempat yang dipilih bot: sniper di loteng, shotgun di sudut, dan tulisan komentator |
| `sh tools/dev/shoot.sh fighters elias_marlow` | Karakter dari depan, samping, belakang, dan wajah. Tulis `menu` untuk seluruh layar Fighters |
| `sh tools/dev/shoot.sh hands ironhorn` | Senjata di tangan saat diam dan saat inspect |
| `sh tools/dev/shoot.sh holds elias_marlow:-,tern` | Cara tubuh memegang senjata di Fighters. `-` berarti tangan kosong |
| `sh tools/dev/shoot.sh aim tern` | Senjata di tangan dari pinggul dan saat membidik |
| `sh tools/dev/shoot.sh cover` | Berapa persen layar yang tertutup tangan dan senjata |
| `sh tools/dev/shoot.sh reload tern` | Dua belas gambar isi ulang, dengan sudut tekuk pergelangan |
| `sh tools/dev/shoot.sh work heron:shot` | 24 gambar tangan di tuas atau pompa setelah menembak, dengan sudut pergelangan dan seberapa dalam tangan masuk ke senjata. Tanpa `:shot`: akhir isi ulang |
| `sh tools/dev/shoot.sh bolt` | Tuas sniper dari mata player, lalu POV bot. `bolt hands` hanya tangannya |
| `sh tools/dev/shoot.sh right heron` | Tangan kanan di badan dari dekat, termasuk setiap tahap tuas |
| `sh tools/dev/shoot.sh shoulder heron:run,level` | Karakter dengan senjata terangkat: diam, membidik, berlari, menyamping, jongkok, mengisi peluru |
| `sh tools/dev/shoot.sh run heron` | Satu langkah lari penuh dari samping dan depan. `heron:aside` untuk lari menyamping |
| `sh tools/dev/shoot.sh faces` | Kepala dan badan setiap karakter, model lengkap dan model ringan |
| `sh tools/dev/measure.sh trigger survive` | Lama player bertahan, waktu sampai menembak, dan asal peluru. `SEED` dan `LEVEL` bisa diatur |
| `sh tools/dev/shoot.sh effects` | Kilat laras, lubang peluru pada empat bahan, dan darah searah tembakan |
| `sh tools/dev/shoot.sh spot "-6.5,1.65,16.5,130,-8"` | Tempat di map dilihat dari x, y, z, dengan arah dan kemiringan. Beberapa tempat dipisah titik koma |
| `sh tools/dev/shoot.sh wrists` | Sudut tekuk pergelangan untuk semua senjata |
| `sh tools/dev/shoot.sh walk straight` | Dua belas gambar dari satu langkah, dari depan, samping, dan belakang. Tulis `turn` untuk belokan, atau arah dan kecepatan seperti `90,2.65` |
| `sh tools/dev/shoot.sh weapon_cost ironhorn` | Waktu menggambar lengan dan senjata secara terpisah |
| `sh tools/dev/serve.sh` lalu `node tools/dev/browser/measure.cjs` | Menjalankan versi trial di Chrome, mencatat waktu per gambar dan error |
| `sh tools/dev/serve.sh` lalu `sh tools/dev/browser/keys.sh` | Menekan Shift dan Ctrl dengan WASD di jendela Chrome sungguhan: tab biasa, layar penuh, dan versi terpasang. Perlu `xdotool` dan `openbox` |
| `node tools/dev/browser/update.cjs [folder versi trial lama]` | Membuktikan di Chrome bahwa pembaruan selalu sampai: perangkat yang tertahan, unduhan terputus, tanpa internet, dan saat game terbuka |

Gambar tersimpan di `$WORK/shots`. Tanpa kartu grafis, waktu yang tercatat hanya berguna untuk membandingkan sebelum dan sesudah. Ukuran sebenarnya tetap Graphics check di laptop acuan.

## Tangan dan senjata orang pertama

1. `python3 hands.py -p heron` di `tools/blender` menghitung pegangan dan menyimpan gambarnya di `/tmp/h`. Dengan `+knob`, hanya pegangan itu yang dihitung ulang dan yang lain tidak berubah.
2. `python3 body_hands.py heron` menghitung pegangan untuk tubuh yang dilihat orang lain. Jalankan setelah `hands.py`, lalu `pose_sights` dan `pose_ready`.
3. Setelah `export_hands.py` atau `export_viewmodels.py`, jalankan `sh tools/meshes/light_view.sh`. File yang sudah ringan dilewati. Selalu mulai dari hasil ekspor, bukan dari file yang sudah diringankan.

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

## Mengubah tata letak map

1. Ubah `tools/blender/rmap.py`, lalu jalankan `python3 rmap.py -t`: spawn tidak boleh saling terlihat, tidak ada celah lantai, dan semua area terhubung.
2. Sesuaikan tabrakan tambahan di `game/maps/spice_depot.gd` (`BARRELS` dan `_add_ramps`).
3. `python3 export_game.py map` memanggang cahaya dan mengekspor map (sekitar 13 menit dengan dua inti prosesor). Setelah itu `python3 export_game.py map -r -b` dan `python3 export_game.py map -r -l` untuk cahaya tanpa lampu dan cahaya setiap lampu. Ketiganya wajib, karena susunan gambar cahayanya ikut berubah.
4. `python3 rmap.py -m` menyimpan `map_spice_depot.blend`, lalu `python3 minimap.py` menggambar minimap.
5. Rute bot (`export_paths.py`) hanya dibuat ulang jika rute lama terhalang.
6. Peta jalan bot selalu dibuat ulang jika ada benda yang pindah: `python3 tools/blender/export_nav.py`, lalu saring dengan benda padat di game: `cp tools/dev/nav_trim.gd game/_trim.gd; $GODOT --headless --path game -s res://_trim.gd; rm game/_trim.gd*`. Langkah kedua juga menambahkan loteng, tempat berjaga sniper, sudut untuk shotgun, dan seberapa terbuka setiap kotak. Setelah itu buat ulang peta tempat untuk otak bot: `cp tools/dev/ground.gd game/_ground.gd; $GODOT --headless --path game -s res://_ground.gd; rm game/_ground.gd*`. Tes bot gagal jika langkah ini terlewat.
7. Perbarui denah di `design/map` dan jalankan tes bermain.
