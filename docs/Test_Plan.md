# Test Plan: Monsoon Line

| Lapis | Yang diuji | Kapan |
|---|---|---|
| Data | Pangkat, title, harga, id | Setiap pull request |
| Tembakan | Peluang kena, jalur recoil, jarak | Setiap pull request |
| Kesamaan | Model browser dan nanti Godot sama dengan acuan | Setiap pull request |
| Tata letak map | Spawn tidak saling terlihat, semua area terhubung | Saat map berubah |
| Inti Godot | Aturan permainan tanpa layar | Setiap pull request, mulai Tahap 2 |
| Pertandingan bot | 10 pertandingan otomatis tanpa crash atau bot tersangkut | Sebelum setiap rilis |
| Performa | fps, memori, waktu muat di laptop acuan | Tahap 1, lalu setiap rilis |
| Rasa main | Pemilik proyek bermain 3 pertandingan | Setiap rilis |

Perintah: `sh data/run_tests.sh`. Tes map: `python3 tools/blender/rmap.py -t`, perlu modul Python `bpy`.

Tes Godot: `godot --headless --path game --import`, lalu `godot --headless --path game -s res://tests/run_tests.gd`.

Versi web: `GODOT=/path/godot sh tools/web/build.sh`. Sebelum rilis, buka sekali, matikan server, lalu pastikan game tetap terbuka.

Tes pemain: `godot --headless --fixed-fps 60 --path game -s res://tests/play_test.gd`. Isinya ada di `play_walk.gd` (map dan gerak), `play_people.gd` (tubuh), dan `play_arms.gd` (senjata dan C4). Tes ini berlari di setiap jalur, naik ke loteng, menembakkan senjata sungguhan, mengisi ulang kelima senjata, memeriksa tubuh yang jatuh rata di tanah, melompat sambil jongkok, menebas dan menusuk dari depan, belakang, dan ke kepala dengan atau tanpa helm, menembak tubuh dan helm di lantai, membuang, mengambil, dan menukar senjata dengan E, menembus tiga orang sebaris dengan sniper, menembak teman, menggores enam bahan dengan pisau, memantulkan granat dari tubuh, mengukur guncangan granat dan lengan karakter saat flash, melempar granat dan senjata serta menembak melewati tepi map, menekan Enter dan membatalkan pilihan di inventory, memeriksa skor, daftar kill, minimap, helm di panel, dan tanda arah tembakan, menembak dari Loft ke Yard lewat jendela, melempar granat menembus jendela, meledakkan jendela, menumbangkan pemain dengan empat senjata, mengganti senjata selama menunggu, memecahkan lampu, mencoba terjepit di deretan tong, memastikan karakter tidak masuk ke benda, serta memeriksa efek granat dan flash ke teman, memastikan tidak ada bagian senjata yang tertinggal melayang, memecahkan jendela, menghitung langkah kaki, menghitung kedipan mata, mengukur apakah mata benar-benar mengarah ke titik yang dilihat, memeriksa rekan yang merunduk karena granat, serta membuka model viewer, memisahkan karakter per bagian, dan memastikan tidak ada pergelangan yang menekuk lebih dari 30 derajat. Pergelangan tangan pemain sendiri diukur saat diam dan selama isi ulang (paling banyak 40 derajat), dan kecepatan pemain diukur pada lima arah dan sikap, lalu dibandingkan dengan kecepatan bot. Untuk C4, tes ini memasangnya di kedua lokasi, membatalkannya dan menghitung apakah tangan berbalik arah, menjatuhkannya, mengambilnya lagi, tumbang sambil membawanya, dan menjatuhkannya ke laut. Setiap semprotan A dan B diperiksa: utuh di dinding, dan panahnya searah dengan jalan terpendek.

Tes bot: `godot --headless --fixed-fps 60 --path game -s res://tests/bot_test.gd`. Tes ini memastikan bot tidak tahu apa-apa di balik dinding, di balik smoke, dan di belakang punggungnya, mengukur waktu reaksi dan lama pemain bertahan pada empat tingkat, menguji pendengaran, laporan rekan, kilat laras, granat, dan flash, memeriksa jalan ke loteng, sniper yang berjaga dan menembak orang yang lewat, shotgun yang mendekat dulu, senjata yang diganti kalau tidak menghasilkan, dan lamanya memalingkan muka dari flash, lalu menjalankan pertempuran 150 detik untuk mencari bot yang macet, bergerombol, terlalu banyak diam, atau masuk ke benda.

Tes jari memastikan telunjuk ada di pelatuk, tidak ada jari di dalam senjata, dan jari kedua tangan pada pistol saling menempel tanpa menembus. Tes duel memeriksa kapan bot membidik, jarak waktu quick shot, dan apakah bot terus bergerak tanpa pola.

Tes otak bot: `godot --headless --fixed-fps 60 --path game -s res://tests/brain_test.gd`. Tes ini memastikan peta dugaan mulai dari markas lawan, menyebar tidak lebih cepat dari orang berlari, mencoret tempat yang kosong, dan tidak pernah memakai posisi asli. Tes ini juga memeriksa laras di tepi tempat musuh akan muncul, tidak menoleh ke belakang di markas, ingatan tentang penembak, lemparan bersama, tiga serbuan shotgun, langkah selama pompa ditarik, dan tujuan dari aturan mode.

Tes mata bot (`game/tests/eyes_test.gd`) ikut berjalan bersama tes otak: lebar pandangan dengan dan tanpa pembidik, kapan pembidik naik dan turun, smoke yang menutup sebagian atau penuh, tembakan ke dalam smoke, lama buta karena flash dibanding player, semua jalan keluar musuh, dan putaran penuh. Aturan smoke dibandingkan dengan gambarnya oleh `sh tools/dev/shoot.sh smoke_rule "" 480x360`.

Tes cara bertarung (`game/tests/craft_test.gd`) juga berjalan bersama tes otak: semua sisi tempat musuh bisa muncul dan detik tercepatnya, kejadian CT di dekat box, tempat menunggu dengan paling banyak dua sisi terbuka, intipan dari sudut yang berbeda, lompatan yang berakhir di balik benda, tembakan di udara, isi ulang shotgun satu per satu, dua dan tiga musuh sekaligus, dan pindah setelah menumbangkan orang.

Ukuran kesulitan dan kebiasaan bot ada di `tools/dev/measure` (lihat README di sana). Detik-detik pertama setelah START di Chrome diukur dengan `node tools/dev/browser/start.cjs`.

Tes bot memakai nasib yang ditetapkan di awal, jadi hasilnya sama setiap kali dijalankan di komputer yang sama. Di GitHub pertandingannya berbeda sedikit. `LUCK=6` di depan perintah mencoba pertandingan lain. Tes yang hanya lulus dengan satu nasib dianggap belum benar.

Tes keadaan memastikan bot tidak menunggu sambil melihat ke laut, mengisi peluru di balik benda atau sambil bergerak, meninggalkan sudut yang sepi, dan lebih sering menyerbu bila cerdik dan ditemani rekan. Tes pemain memeriksa tombol bidik, jarak lemparan, senjata di ghost mode, sepatu dan lutut saat jongkok, serta bermain sebagai CT dan T.

Tes kecerdasan bot (`_minds`) memeriksa jarak dengar yang sama dengan pemain di sekitar 100 tempat, lebar pandangan, insting, laporan dari pemain, tempat isi ulang, rencana yang tetap, quick shot, lompatan, dan trade kill. Tes suara memeriksa langkah kaki lewat tiruan speaker kecil (tanpa nada di bawah 300 Hz).

Tes layar (`_readable`) memeriksa lambang dan nama, nama di crosshair yang tidak menembus dinding dan smoke, radar, crosshair yang tersimpan, 24 titik muncul di dalam markas, peluru yang menembus rekan, dan tombol E untuk C4 atau senjata.

Tes yang berjalan lebih cepat dari waktu nyata tidak memutar suara di dalam map (`SoundBank.muted`). Tanpa itu, utas suara Godot di Linux kadang berhenti mendadak dan menghentikan tesnya.

Tes pose membidik ada di tes bot dan tes pemain: mata paling jauh 1 cm dari garis pembidik, pergelangan paling banyak 30 derajat, laras selalu terangkat, dan tangan, kepala, serta arah badan tidak melompat saat senjata diangkat atau diganti.

Tes kesamaan dengan player (`_like_the_player`, `_always_up`, `_no_waiting`, `_his_hands`, `_ghost_rules`): kecepatan di setiap langkah fisika, tinggi mata, asal peluru, laras yang selalu terangkat, menembak tanpa menunggu, letak tangan di POV bot, dan player yang bisa berjalan lagi setelah ghost mode.

Tes isi ulang (`_loads_as_before`) membandingkan kedua tangan pada 120 saat dengan `game/tests/reload_poses.json`. Bila pemilik proyek meminta isi ulang diubah, jalankan play test sekali dengan `KEEP_RELOADS=1` dan sebutkan di pull request.

Tes suara: `godot --headless --path game -s res://tests/sound_test.gd`. Tes ini mendengarkan hasil campuran suara: langkah di kiri harus lebih keras di telinga kiri, dan langkah yang jauh lebih pelan.
