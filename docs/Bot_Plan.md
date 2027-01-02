# Rencana PR 33 sampai 40: bot seperti player

Ditetapkan pemilik proyek, 1 Januari 2027. Prinsipnya: **perilaku dan tampilan bot sama dengan player.** Bot memakai tubuh, kecepatan, senjata, dan aturan yang sama. Yang berbeda hanya siapa yang memberi perintah.

Status: PR 33 selesai dan sudah di-merge (1 Januari 2027). PR 34 dan PR 35 selesai dan sudah di-merge (2 Januari 2027). PR 36 selesai dikerjakan dan menunggu uji main.

Urutan sejak uji main PR 35 (keputusan 260):

| PR | Isi |
|---|---|
| 36 | FPS awal, tingkat Unreal, sisi terbuka dan spawn, bidikan, duel, jump shot, strafe dan peek, shotgun menyerbu, lawan lebih dari satu |
| 37 | Granat, strategi utility, kerja sama tim |
| 38 | Naik objek, terjun, falling damage, kotak tambahan |
| 39 | Tampilan dan suara |
| 40 | Posisi pistol dan penghalusan tangan |
| 41 | Team Deathmatch (rencananya dijelaskan dulu) |

## PR 33: bug dan kesamaan dengan player

| No | Isi | Kriteria lulus |
|---|---|---|
| 1 | Setelah ghost mode, player tidak bisa bergerak. Penyebabnya baris terakhir `set_state` di `ghost.gd` | Tes masuk dan keluar ghost mode lewat semua keadaan, lalu menekan tombol maju, dan player benar-benar berjalan |
| 2 | Peluru bot berangkat dari matanya yang sebenarnya. Sebelumnya meleset sekitar 13 cm ke kiri dan 5 sampai 8 cm ke atas saat membidik | Asal peluru paling jauh 1 cm dari tulang mata, untuk kelima senjata |
| 3 | Gerak bot sama dengan player: lari, Shift, jongkok, dan percepatan (sebelumnya 17, player 52). Langkah khusus di tanjakan loteng dihapus | Tes pembanding: perintah yang sama memberi kecepatan yang sama pada setiap langkah fisika |
| 4 | Pose santai dan siaga dihapus (mengubah keputusan 196). Senjata selalu terangkat, lalu scoping, isi ulang, Q-Q, ganti senjata, pompa atau tuas, lempar, pisau, jongkok, dan lompat. Tangan yang menutup mata saat kena flash tetap ada | Laras tidak pernah turun saat berjalan, diam, atau mengisi peluru. Pergelangan paling banyak 30 derajat |
| 5 | Bot yang sudah membidik musuh segera menembak, dan bot tidak menembak bergantian. Shotgun di atas 15,5 m dan sniper yang menunggu tenang tidak diam: menembak, ganti pistol, mendekat, atau berlindung | Waktu dari bidikan tepat sampai tembakan diukur untuk kelima senjata. Dua bot di depan musuh yang sama menembak bersamaan |
| 6 | Sniper player dan bot tanpa Q-Q: setelah menembak keluar dari scope, menarik tuas, lalu otomatis kembali ke scope. Batal bila ganti senjata atau scope dimatikan. Jeda tembak tetap | Tes untuk player dan bot, termasuk kedua pembatalan |
| 7 | Catatan, kotak, dan jalur di POV bot hanya untuk Training, di trial dan di server utama. Ghost mode juga terbuka di Training server utama. Di mode sungguhan, spectate hanya POV rekan tanpa semua itu. Nama yang terlihat di POV hanya rekan bot itu | Tes dengan `Trial` dimatikan, dan tes dengan aturan mode sungguhan |
| 8 | Tambahan dari pemilik proyek saat PR 33: kaki tidak mengangkang dan badan tidak meliuk saat berlari dengan senjata terangkat, tangan di tuas sniper yang alami, dan wajah tanpa bercak dari jauh | Foto satu langkah penuh dari samping dan depan, tangan paling dalam 4 mm di senjata selama menarik tuas |
| 9 | Tambahan: POV bot memakai tangan dan senjata yang sama dengan player (dipindah dari PR 35) | Tes: letak senjata dan kedua tangan sama dengan milik player saat diam, membidik, mengisi peluru, dan di tuas |

## PR 34: otak baru bot, tanpa patroli

1. Patroli di jalur tetap dihapus. Bot memilih tindakan yang paling membantu timnya menang: menyerang, memutar, membantu rekan, atau menunggu sebentar di sudut yang bagus. Kepribadian dan pangkat memengaruhi pilihan.
2. Tujuan ditentukan oleh mode.
   - Training dan Team Deathmatch: kill sebanyak mungkin tanpa mati sia-sia, lebih berani saat tertinggal, lebih hati-hati saat unggul di akhir waktu.
   - Kerangka untuk Bomb Mission (Terrorist: habisi musuh atau ledakkan bom. Counter Terrorist: habisi musuh atau gagalkan dan jinakkan bom) dan mode lain disiapkan, lalu diisi saat modenya dibuat.
3. Peta dugaan per tim. Musuh dianggap mulai dari markasnya dan menyebar secepat orang berlari. Tempat yang terlihat kosong dicoret. Suara, tembakan, dan laporan rekan menaikkan dugaan. Posisi musuh yang sebenarnya tidak pernah dipakai. Rekan berbagi tempat supaya tidak menumpuk.
4. Arah pandang dan bidikan mengikuti dugaan itu, dan senjata searah dengan pandangan.
   - Bot tidak membidik menembus benda (sekarang 68% waktu terhalang).
   - Saat musuh sembunyi, bot membidik tepi tempat ia terakhir hilang, setinggi kepala, dan sesekali memeriksa tepi lain.
   - Kalau lama sepi: granat, memutar, atau pindah. Ketepatannya mengikuti pangkat.
5. Bot tidak menoleh ke belakang di markas sendiri tanpa tanda musuh (sekarang 6 sampai 14% waktu).
6. Setelah hidup lagi, bot mengingat tempat asal tembakan yang membunuhnya. Boleh lebih dari 10 detik, selama penembaknya belum mati dan tempatnya belum diperiksa. Ia tidak tahu kalau penembaknya pindah. Ia keluar lewat sisi lain bila penembaknya mungkin menunggu.
7. Granat dan utility dikoordinasikan, bukan bergantian. Batas satu lemparan per tim setiap 5 detik dihapus.
   - Pola: sendiri, berurutan, serentak dari arah berbeda, atau kombinasi smoke, flash, lalu masuk bersama.
   - Rekan diberi tahu supaya tidak ikut buta, dan tidak ada lemparan ganda tanpa rencana.
   - Pangkat tinggi lebih sering memakai pola tim.
8. Shotgun dimaksimalkan.
   - Strafing shot: keluar, tembak, bergeser atau sembunyi selama memompa, lalu keluar dari sisi lain.
   - Menyerbu dengan pembuka (permintaan setelah uji main PR 33): lempar flash lalu langsung terjang, lempar M67 lalu terjang, atau lempar smoke, masuk ke dalam asapnya, dan menunggu kesempatan menembak dari sana.
9. Kesulitan dinaikkan. Setelah uji main PR 33 pemilik proyek menilai bot kurang menantang. Kenaikannya datang dari cara main: tempat, waktu, granat, dan kerja sama. Waktu reaksi dan kontrol recoil tetap (keputusan 233). Diukur dengan player buatan yang mainnya selalu sama, melawan versi lama dan baru.

## PR 35: mata dan bidikan bot

Dari uji main PR 34: bot berputar 360 derajat tanpa sebab, scope terus dipakai, dan smoke tidak sama untuk mata player dan bot.

| No | Isi | Kriteria lulus |
|---|---|---|
| 1 | Pandangan bot menyempit saat scoping, sama dengan player: 92 derajat tanpa pembidik, 71 dengan pembidik, 23 dengan scope sniper. Suara tetap terdengar dari segala arah | Tes: orang 2 derajat di dalam tepi layar player terlihat bot, 2 derajat di luarnya tidak, untuk lima senjata |
| 2 | Scope tidak ditahan terus. Turun saat berjalan atau saat ada suara di luar pandangan scope. Naik saat musuh jauh atau saat menjaga satu sudut, diselingi melihat tanpa scope | Tanpa musuh yang terlihat, rifle dan SMG di bawah 20% waktu (sebelumnya hampir 50%), shotgun di bawah 10% |
| 3 | Smoke menutup persis seperti yang tampak di layar, untuk bot, rekan, dan nama di crosshair player | Aturan dibandingkan dengan gambar: rata-rata beda paling banyak 0,05 |
| 4 | Musuh yang masih terlihat sebagian di smoke tetap ditembak. Makin tertutup, makin lambat dikenali dan makin kurang tepat | Tes: setengah tertutup terlihat tetapi lebih lambat, tertutup penuh tidak terlihat |
| 5 | Menembak pendek ke dalam smoke di tempat dugaan: tempat terakhir terlihat atau suara yang baru. Tanpa tanda tidak menembak, tidak pernah memakai posisi asli, tidak saat rekan di garis tembak | Tes ketiganya |
| 6 | Flash memakai satu aturan untuk player dan bot: sampai sekitar 20 m, melemah dengan jarak, paling lama 2,4 detik | Tes: lama buta player dan bot sama pada empat jarak, dari depan dan belakang |
| 7 | Semua jalan keluar musuh yang bersembunyi dilihat bergantian, dan jalan buntu diabaikan | Tes di 60 tempat: paling sedikit 80% jalan keluar dilihat dalam lima detik |
| 8 | Tidak berputar 360 derajat tanpa sebab | Tes: suara acak dari segala arah selama enam menit, paling banyak 16 putaran penuh (versi lama sekitar 24) |
| 9 | Tes yang bergantung keberuntungan dirapikan | Dua kali dijalankan hasilnya sama. Tes juga dicoba dengan nasib lain (`LUCK=6`) |

## PR 36: bot Unreal dan cara bertarung

Dari uji main PR 35 di Legend: Legend masih terlalu mudah, FPS turun sampai sekitar 40 di awal, bot CT di dekat box membidik warehouse padahal sisi kanannya terbuka ke arah spawn T, dan jump shot baru berupa tembak lalu lompat.

Target pemilik proyek di Unreal: rata-rata 1 kill tiap 3 sampai 4 kali mati. Pemain buatan lebih lemah darinya, jadi targetnya di alat ukur lebih rendah. Angka di bawah adalah kill dibagi mati pemain buatan, 90 menit per tingkat, seed yang sama untuk versi lama dan baru.

| No | Isi | Kriteria lulus |
|---|---|---|
| 1 | FPS awal | Di Chrome, tidak ada shader yang dibuat dalam 20 detik setelah START (versi lama 19). Ketajaman gambar mulai dari yang terakhir sanggup dipakai laptop itu. Tempat di map dihitung di layar loading |
| 2 | Tingkat Unreal dan bidikan | Unreal 0,12 sampai 0,20. Legend paling tinggi 0,42, Expert 0,52, Hard 0,76. Normal tetap di 1,0 sampai 1,6. Setiap tingkat lebih sulit dari yang sebelumnya. Waktu reaksi Unreal tidak di bawah 0,14 detik, dan HP, damage, gerak, recoil, serta sebaran tidak berubah |
| 3 | Sisi terbuka dan spawn | Tes: semua sisi tempat musuh bisa muncul dari spawn diketahui, beserta detik tercepatnya. Tempat untuk menunggu punya paling banyak dua sisi terbuka yang tidak dijaga rekan, kecuali tidak ada tempat lain. Kejadian CT dekat box: paling sedikit 8 dari 10 musuh yang datang dari sisi spawn T dilihat bot sebelum atau saat ia muncul |
| 4 | Duel, strafe, dan peek | Tes: dua intipan berturut-turut tidak dari sudut yang sama (paling sedikit 75%), pindah setelah menumbangkan orang, sebagian intipan hanya memancing tembakan, dan rekan membalas. Diam di depan musuh tetap di bawah 35% waktu |
| 5 | Jump shot | Tes: melompat keluar, menembak atau melihat, lalu mendarat di balik perlindungan yang dihitung sebelum melompat (paling sedikit 80%). Shotgun, SMG, dan pistol menembak di udara dari dekat. Sebarannya sama dengan player |
| 6 | Shotgun | Menyerbu lebih sering daripada menunggu, scoping di bawah 5% waktu, pistol hanya saat terdesak. Isi ulang satu per satu dan dipotong begitu perlu menembak |
| 7 | Lawan lebih dari satu | Tes: dengan dua musuh di depannya ia berpindah ke tempat yang hanya terlihat oleh satu. Dengan tiga musuh ia mundur |
| 8 | Yang tidak boleh memburuk | Putaran penuh sekitar 1 per menit untuk sembilan bot, scoping tanpa musuh terlihat sekitar 12% (rifle) dan 5% (shotgun), waktu berpikir di bawah 3 ms di persentil 95 |

## PR 37: granat, strategi utility, kerja sama tim

1. Lemparan: dipilih menurut tujuan, bukan acak. Ganti ke granat makan waktu sama dengan player, lalu ditahan, diarahkan, dan jalurnya diperiksa dari rekan, termasuk rekan yang sedang masuk ke jalur itu. Kalau terhalang: geser, lempar melambung, tunggu, atau batal. Tidak pernah ke badan rekan.
2. Lemparan parabola tinggi, sambil mengintip, strafe, atau melompat. Kecepatan badan ikut terbawa, sama dengan player. Granat memantul di badan player juga.
3. Strategi utility: M67 ke balik dinding lalu menyerbu dari sisi lain sebelum meledak, M67 untuk mengusir, flash yang dipantulkan, smoke untuk memotong bantuan, decoy lalu datang dari sisi lain. Jumlah granat mengikuti mode.
4. Kerja sama tim: saling menjaga sisi terbuka, masuk bersama, dan menutup jalan mundur lawan.

## PR 38: naik, terjun, dan kotak tambahan

1. Bot naik ke benda dengan lompat sambil jongkok, dan turun dari loteng atau benda bila berguna. Sebelum turun ia menghitung kerusakannya.
2. Falling damage, sama untuk player dan bot, dihitung dari titik tertinggi sampai mendarat: sampai 4,5 m 0, 5 m 13, 6 m 37, 7 m 60, 8 m 81, mulai 9 m 100. Helm tidak menolong, tidak ada yang mendapat kill, dan mendaratnya terdengar. Loteng aman, juga sambil melompat.
3. Kotak tambahan sebagai pijakan ke atap 39 dan 31. Atap 30 dan 32 tidak mendapat pijakan dari tanah, tetapi tetap bisa dicapai dengan melompat dari 31.

## PR 39: tampilan dan suara

- Suara di POV bot sama dengan suara yang didengar player dari tangannya sendiri. Tangan, senjata, dan animasinya sudah selesai di PR 33.
- Animasi lempar lebih halus dan realistis.
- Isi ulang kelima senjata terlihat oleh orang lain.
- Kaki menapak di anak tangga.
- Contoh suara Remington 870, Remington 700, dan "Fire in the Hole!" yang lebih tegas untuk dipilih pemilik proyek.

## PR 40: posisi pistol dan penghalusan tangan

Pistol lebih ke kiri mendekati tengah, kedua siku terangkat dan sedikit keluar, sama di layar sendiri, POV bot, menu Fighters, dan karakter lain. Dua atau tiga gambar pose dikirim dulu. Gerak tangan di tuas sniper hanya dihaluskan.
