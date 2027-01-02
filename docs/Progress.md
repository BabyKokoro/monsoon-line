# Progress: Monsoon Line

Terakhir diperbarui: 2 Januari 2027

## Selesai

- Dokumen proyek dan data awal.
- Logo, 12 layar, dua karakter dasar, sembilan model senjata dan perlengkapan, map Spice Depot.
- Model recoil dan spread beserta lapangan tembak interaktif.
- Recoil diringankan dan Shop diisi 39 senjata.
- Proyek Godot untuk uji performa: map Spice Depot, 10 karakter, empat pengaturan grafik.
- Versi PWA: dapat dipasang, sudah diuji berjalan tanpa server, dan dikirim ke branch `gh-pages`.
- Tes otomatis untuk data dan model tembakan.
- Tahap 1: laptop acuan mencapai 60 fps di semua pengaturan, termasuk detail 1080p.
- Tahap 2: berlari, jongkok, melompat, lima senjata, recoil, isi ulang, bidik, suara, HUD, dan menu di Spice Depot.

- Perbaikan setelah uji main pertama: animasi isi ulang, cara jatuh, bekas peluru dan retakan, darah, suara rekaman, langkah kaki berarah, tekstur 2K, langit dan laut baru, ujung gudang diperbaiki, layar muat berlogo, layar penuh, dan tombol yang dapat diganti.

- Masukan uji main kedua: AKM dan MP5 dimodelkan ulang, nama asli, peluru terbatas, isi ulang otomatis, Glock satu tangan, pisau, granat, smoke, flash, decoy, helm yang bisa copot, inventory dengan gambar dan nilai n/100, cara jalan baru, tepi map ditutup, karakter tidak saling menembus, dan tanpa friendly fire.

- Masukan uji main ketiga: suara tembakan baru dari Free Firearm Sound Library, bunyi helm dipisah untuk pemakai dan penembak, dermaga dan kapal baru, gerak tangan dan isi ulang dibuat ulang, telunjuk menarik pelatuk, tusukan pisau di klik kanan, tubuh jatuh dengan simulasi fisika, darah dan kaca pecah baru, tombol G untuk membuang senjata, mengambil senjata di lantai, dan melompat sambil jongkok.

- Masukan uji main keempat: satu model lengan bertulang dengan genggaman yang dihitung untuk sepuluh senjata dan perlengkapan, semua isi ulang dibuat ulang, tuas Remington 700 yang melayang diperbaiki, pisau dan tarikan pin baru, kerusakan pisau baru, ambil dan tukar senjata dengan E, kaca pecah baru dengan rekaman asli, dek kapal tertutup, shotgun lebih kuat dari dekat, sumbu M67 1,8 detik, jongkok di udara tanpa melambat, serta tubuh dan helm di lantai yang bisa ditembak.

- Masukan uji main kelima, Bagian A: Glock dua tangan dengan slide lebih tinggi dan gagang lebih pendek, helm lepas yang punya bagian dalam, batang tuas sniper yang tidak lepas, scope berlensa, goresan dan suara pisau per bahan, suara tusukan ke badan, helm tergores atau lepas, luka yang menempel di tubuh, suara kesakitan, sniper menembus, teman tersentak, karakter menutup mata saat flash, guncangan granat, granat memantul di tubuh, tepi map yang ditembus peluru dan benda lempar, dan Enter di inventory.

- Masukan uji main keenam dan Bagian B: telapak kiri Glock menekan dasar magazen, gambar scope tegak, dua tebasan melepas helm, suara tusukan kepala baru, satu tombol Confirm di inventory, minimap, skor dan waktu di tengah atas, daftar kill dengan siluet senjata, panel HP, helm, dan peluru di kanan bawah, papan skor Tab, tanda arah tembakan, dan panel training.

- Masukan uji main ketujuh dan Bagian C: jendela dengan bukaan asli dan kaca tembus pandang yang bisa ditembus peluru, isi kantor pabean, pintu dan pintu geser baru, lampu bertudung dengan dudukan, tubuh pemain yang terlihat jatuh, panel pembunuh dan kerusakan, hidup lagi setelah 5 detik, angka fps, serta suara tusukan yang kering.

- Masukan uji main kedelapan: penghematan untuk Ultra, celah tong di dermaga dilebarkan dan pemain yang terjepit dilepas otomatis, karakter bertubuh padat, serpihan kaca dan selongsong jatuh ke benda di bawahnya, lampu bisa dipecahkan beserta cahayanya, granat mengguncang rekan, flash mengenai rekan, layar penuh yang diingat, link uji coba, dan rilis otomatis setelah merge.

- Masukan uji main kesembilan dan Bagian D1: kedua karakter dibuat ulang per bagian (16 bagian, kain dengan simulasi lipatan, wajah dan mata realistis, kacamata tempur serba hitam, ban pangkat di lengan kanan), nama dan latar cerita usulan, lambang 3D kedua kesatuan, mata yang berkedip dan melihat ke arah yang diperhatikan, model viewer di menu Training (tombol Fighters), reaksi rekan terhadap granat yang jelas terlihat, serta penghematan fps: bahan senjata dan karakter lebih ringan, animasi dan HUD lebih hemat, dan waktu CPU serta GPU di sebelah angka fps.

- Masukan uji main kesepuluh: penggambaran map dipecah menjadi tiga shader (720 menjadi 538 ms per gambar pada penggambar perangkat lunak, belum diukur di laptop acuan), batas fps yang dijadwalkan menurut waktu dan punya tes sendiri (`tools/web/test_limit.js`), bagian karakter yang mengawang ditempelkan dan diperiksa otomatis, granat hanya membuat goyah, telapak kaki terkunci di lantai saat melangkah, bot memutari pemain, Exit Game, ghost mode (tombol N), pilihan karakter di Fighters, Graphics check, dan versi trial yang isinya terpisah dari versi utama.

- Update 2: inspect dengan Alt untuk semua senjata, pilihan senjata dan tangan kosong di Fighters dengan pegangan yang dihitung untuk seluruh tubuh (`game/core/hold.gd`, nanti dipakai bot juga), bagian Body berkaus dan bercelana pendek, dua karakter awal dibuat ulang per bagian dengan nama Elias Marlow dan Luo Tieshan, bahan senjata dan karakter lebih ringan, dan Graphics check yang mengukur dua putaran.

- PR penutup setelah Update 2: Elias dan Luo masuk ke versi utama (`game/assets/starters`) sebagai karakter awal pemain baru dan bot hidup, keduanya disimpan di pustaka karakter, dan alat bantu pengembangan disimpan di `tools/dev`.

- Cara jalan ditulis ulang setelah laporan kaki pincang, patah-patah, dan merapat: kaki melangkah ke arah gerak yang sebenarnya (maju, mundur, menyamping), pinggul ikut berayun, telapak lebih renggang, kecepatan tetap pada jalur miring, dan kaki digerakkan pada setiap gambar sampai jarak 34 m. Play test memeriksanya untuk delapan arah dan kecepatan (`_gait`). Gambarnya diambil dengan `sh tools/dev/shoot.sh walk`.

- Bagian A dari revisi 30 Desember: lengan orang pertama turun dari 17.000 menjadi 6.000 segitiga dan setiap senjata menjadi 2.600 sampai 5.600, dengan gambar yang setara. Pada penggambar perangkat lunak, AKM beserta lengan turun dari 55 menjadi 30 ms, MP5 dari 68 menjadi 28 ms, dan sniper dari 70 menjadi 54 ms. Di Fighters: tangan kosong lurus, lepas dari badan, dan rileks, lengan baju meruncing halus dan rapat di ujungnya, siku pistol terbuka, grenade digenggam seperti flashbang, telunjuk kiri sniper melingkar, tangan pistol lebih tinggi di gagang, dan semua pergelangan paling banyak menekuk 29 derajat. Serpihan hitam di pergelangan kiri Elias dan Reid hilang. Pegangan ini juga dipakai tangan pemain. Graphics check punya baris terpisah untuk lengan dan senjata.

- Gerak dan efek (2D1a): bot dan pemain memakai kecepatan yang sama dari `data/build_items.py` (blok `move`), menyamping 90%, pinggul berputar paling banyak 29 derajat, kilat laras baru, lubang peluru yang lebih tebal, darah yang mengikuti arah tembakan, dan rumah derek di minimap. Masukan setelah Bagian A juga dikerjakan: genggaman dan posisi pistol, jempol pada poros yang benar, kelingking kanan MP5, isi ulang shotgun, lengan yang segaris dengan tangan, dan ban pangkat yang utuh.

- Tata letak Spice Depot (2D1b): kelompok peti di halaman timur dihapus, dan deretan tong dipindah ke sisi barat rumah derek. Cahaya map, cahaya setiap lampu, tabrakan, minimap, dan denah di `design/map` diperbarui. Bug lama ikut diperbaiki: di sudut tong, tepat di atas sambungan lantai, pemain yang jongkok bisa tersangkut dan tidak bisa bergerak sama sekali.

- Pembaruan dan unduhan web (2D1c): file besar dikirim dalam potongan 8 MB, unduhan yang terputus dilanjutkan, versi baru selalu masuk dan diberitahukan saat game terbuka, dan nomor versi tampil di layar awal dan di menu.

- Bot yang bertarung (2D2a): bot melihat, mendengar, mengingat, memberi tahu rekan, menembak dengan recoil yang sama, mengisi peluru di balik tempat berlindung, melempar M67 dan flash, lari dari granat, memalingkan muka dari flash, dan bergerak dari ingatan saat buta. Badannya ikut membidik, berlutut, mengisi peluru, dan melempar. Di menu Training ada pilihan Enemies shoot, Friends shoot, dan Bot skill.

- Masukan uji main bot (2D2a+): kebal 1 detik dengan badan tembus pandang yang berkedip, satu sniper per tim, pistol saat magazen habis, pisau, memungut senjata, menghindari flash sambil berjalan ke balik benda, mendengar isi ulang pemain, tingkat Expert, dan jumlah bot di menu. Tangan bot di magazen dan di tuas sniper memakai genggaman yang sama dengan tangan pemain.

- Suara (2D2v): 15 ucapan komentator dan 20 ucapan radio dengan empat suara karakter, panggilan bantuan yang dijawab rekan, tembakan yang lebih tegas daripada teriakan, tanda X merah di radar, kebal 1,5 detik, serta pengatur Voices dan Commentator di menu.

- Bot Legend (2D2L): tingkat Legend, bot yang bergerak sambil menembak dan menjaga jarak, sniper yang memilih tempat berjaga dan terus membidik, shotgun yang menyusuri dinding dan menunggu di sudut, bot di loteng, memilih senjata menurut hasilnya, serta pistol dan pisau yang lebih sering dipakai. Suara: bunyi helm baru dengan telinga berdenging, "Helmet Protection!", Monsoon, Unstoppable, dan Mass Kill yang lebih dahsyat, radio lebih keras dan jelas, dan sniper tanpa crosshair di pinggang. Bug lama ikut diperbaiki: lima petak di dalam dinding tipis dianggap bisa dilewati, sehingga bot sesekali menembusnya.

- C4 di Training (2D2b): pasang di lokasi A atau B, berlutut, mengetik empat tombol, dan bisa diambil lagi. Bot memegang empat wilayah map, semua jenis bot naik ke loteng, menoleh dan bereaksi pada musuh di dekatnya, serta memakai smoke dan decoy. Shotgun menjangkau sedikit lebih jauh. Radio Luo Tieshan dan Wei Zhentao tidak lagi melayang.

- Penyempurnaan C4 (2D2b+): lokasi B pindah ke E9 dengan peti rendah, tanda arah A dan B di dinding, tulisan tombol, animasi memasang yang mengalir untuk pemain dan seluruh tubuh (tombol Plant C4 di Fighters), tangan yang tidak bergetar saat batal, C4 yang bisa dijatuhkan dan diambil, serta suara peluru yang mengenai badan dan kepala. Aturan Bomb Mission dicatat lengkap di [Bomb_Mission.md](Bomb_Mission.md).

- Perapian kode (2D2c): otak bot, senjata, dan efek dipecah menjadi lapisan, `practice.gd` dibagi menurut tugas, aturan mode dipisah untuk Team Deathmatch, dan tes memakai satu dasar. Perilakunya sama persis dengan versi sebelumnya. Enam semprotan arah dihapus.

- Scoping bot (2D2d): bot menempelkan popor ke bahu dan pipi ke popor, dengan mata tepat di garis pembidik, untuk kelima senjata. Ada keadaan santai, siaga, dan membidik. Badannya bernapas, sniper mengangkat mata dari scope saat menarik tuas, dan lengan berpindah halus saat ganti senjata. Tombol Aim di Fighters memperlihatkannya dari semua sisi. Kesulitan bot tidak berubah.

- Gerak bertarung bot (2D2e): bot terus melangkah di depan musuh, bekerja dari sudut, menembak tanpa membidik dari dekat, dan bot tingkat tinggi memakai quick shot 0,60 detik. Semua jari karakter dihitung ulang: telunjuk di pelatuk dan tidak ada yang menembus senjata. Game tidak lagi tertutup saat jongkok sambil maju di tab biasa.

- Bot yang membaca keadaan (2D2f): bot mengisi peluru di balik benda atau sambil bergerak, melihat hanya ke arah yang bisa didatangi orang, dan tidak berbalik tanpa alasan. Bot shotgun menunggu hanya bila ada tanda musuh dan bisa menyerbu bersama rekan. Klik kanan sekali untuk membidik, sekali lagi untuk melepas. Shotgun lebih kuat sampai 12 m, lemparan lebih jauh, pemain bisa memilih CT atau T di menu Training, dan karakter di ghost mode memegang senjata terakhir. Saat jongkok, leher sepatu dan pelindung lutut mengikuti kaki, dan kaki belakang bertumpu pada jari. Lengan yang menggantung tampak lurus dan kedua bahu sama tinggi. Bug lama ikut diperbaiki: bot yang diam berpikir beberapa kali terlalu sering, sehingga sniper memindahkan bidikannya jauh lebih cepat dari rencana.

- Katalog gambar di `design/assets`: karakter dan senjata dari 8 arah dengan latar transparan, serta pemandangan map.

- Layar yang lebih mudah dibaca (2D2g): nama rekan menembus benda dari jarak berapa pun, lambang jenis senjata utama selama 3 detik setelah muncul, nama merah atau biru di crosshair, crosshair yang bisa diatur dari menu, dan musuh yang menembak atau terlihat tampil di radar. Pemain dan bot muncul di titik acak di dalam markas. Menahan E di lokasi bom memasang C4. Peluru selain Sniper menembus rekan. Shotgun lebih kuat di 8 sampai 18 m, langkah lari sendiri lebih terdengar, dan magazen Glock rapat dengan gagangnya.

- Kecerdasan bot (2D2h): mendengar dan melihat sejauh pemain, tidak lebih. Mengisi peluru di sudut yang aman dari semua musuh yang diketahui, memegang satu rencana, memilih jalan terlindung, mendekat diam-diam, membalas rekan yang tumbang, dan datang dari sisi lain. Bot shotgun memakai quick shot dan kadang melompat. Ghost mode bisa melihat lewat mata bot beserta rencananya. Suara langkah dibuat ulang supaya terdengar di speaker laptop.

- Bot sama dengan player (PR 33): setelah ghost mode player bisa berjalan lagi, peluru bot berangkat dari matanya, gerak dan percepatannya satu rumus dengan player, senjata selalu terangkat, dan bot tidak menunggu saat bidikannya sudah tepat. Sniper keluar dari scope untuk menarik tuas lalu kembali sendiri. Ghost mode terbuka di Training server utama, dan POV bot menampilkan tangan, senjata, dan crosshair yang sama dengan player. Badan tidak lagi meliuk saat berlari dengan senjata terangkat, tangan di tuas sniper dibuat ulang, dan bercak di wajah karakter dari jauh hilang. Animasi isi ulang tidak berubah dan sekarang dijaga tes.

- Otak baru bot (PR 34): tidak ada lagi patroli. Setiap tim punya peta dugaan tentang posisi lawan, dan bot memilih menyerang, memutar, atau menunggu dari peta itu. Laras menunjuk ke tepi tempat musuh akan muncul. Bot ingat dari mana ia ditembak, melempar granat bersama dalam lima pola, dan shotgun menyerbu di balik flash, M67, atau smoke. Tujuan tim datang dari aturan mode, siap dipakai Team Deathmatch dan Bomb Mission. Pemain buatan yang selalu bermain sama turun dari 1,99 menjadi 1,27 kill per kematian di Normal, dan dari 0,63 menjadi 0,40 di Legend.

- Mata dan bidikan bot (PR 35): pandangan bot menyempit saat membidik, sama dengan layar player. Pembidik tidak ditahan terus (rifle dan SMG dari hampir 50% menjadi sekitar 12% waktu tanpa musuh yang terlihat). Smoke menutup seperti yang digambar di layar, flash memakai satu rumus untuk player dan bot, dan bot menembak pendek ke dalam smoke di tempat tanda terakhir. Semua jalan keluar musuh dilihat bergantian. Putaran penuh tanpa musuh terlihat turun dari 5,5 menjadi sekitar 1 per menit untuk sembilan bot. Kesulitannya setara PR 34. Sudah di-merge. Hasil uji main pemilik proyek: putaran, scoping, reaksi di tepi smoke, flash, jalan keluar, dan tembakan ke dalam smoke sudah bagus. Legend masih terlalu mudah.

- Bot Unreal dan cara bertarung (PR 36): tingkat keenam di atas Legend. Bot tahu semua sisi tempat musuh bisa muncul dan detik tercepatnya, menunggu di tempat dengan paling banyak dua sisi terbuka, mengintip dari sudut yang berbeda, memancing tembakan, pindah setelah menang, melompat sambil menembak ke balik benda, melompat untuk mengintip, menghadapi dua lawan satu per satu, dan mundur dari tiga. Shotgun lebih sering menyerbu dan mengisi peluru satu per satu. Pemain buatan turun dari 0,52 menjadi 0,42 kill per kematian di Legend, dan 0,20 di Unreal. FPS awal diperbaiki: gambar mulai dari ketajaman yang terakhir sanggup dipakai laptop, dan 19 shader yang dulu dibuat di tengah permainan sekarang dibuat di layar loading. Belum diukur di laptop acuan.

## Belum ada

- Batas skor dan layar hasil. Pencatat skornya sudah ada.
- Model untuk senjata Shop.

## Berikutnya

Urutannya ada di [Roadmap](Roadmap.md), dan rincian PR 33 sampai 40 di [Bot_Plan](Bot_Plan.md).

1. PR 36: bot Unreal dan cara bertarung (menunggu uji main dan merge).
2. PR 37: granat, strategi utility, dan kerja sama tim.
3. PR 38: bot naik ke benda dan terjun, falling damage, dan kotak tambahan.
4. PR 39: tampilan dan suara.
5. PR 40: posisi pistol dan penghalusan tangan.
6. PR 41: Team Deathmatch, setelah rencananya dijelaskan dan disetujui.

Graphics check di laptop acuan perlu diulang untuk melihat hasil Bagian A.

Hasil uji main Update 2: karakter, bagian Body, nama, cerita, dan durasi inspect diterima. Holds diterima untuk sementara. Gerak inspect belum alami karena lengannya masih meliuk.

Sebelum bekerja di tempat baru, pasang alat menurut [Tools](Tools.md).

Patokan fps mulai sekarang adalah pengaturan Ultra. Pemilik proyek mencatat 50 sampai 57 fps di Ultra pada versi a3be3296666b, lalu 37 sampai 50 fps pada versi ac3907329c3c, dan 28 sampai 61 fps dengan gambar 70 sampai 80% pada versi 5f9652c3caea, dan 38 sampai 62 fps (CPU 6 sampai 11 ms, GPU 11 sampai 19 ms) dengan gambar 60 sampai 90% pada versi bb35d9820995. Penyebabnya GPU.

Graphics check pertama di laptop acuan (27 Desember 2026, 1365 x 768, Ultra, versi a67562a93f1c), waktu GPU per gambar:

| Isi gambar | GPU |
|---|---|
| Semua | 16,4 ms |
| Tepi 2x | 15,6 ms |
| Tepi mati | 12,7 ms |
| Gambar 70% | 13,6 ms |
| Tanpa karakter | 13,4 ms |
| Tanpa senjata | 9,9 ms |
| Tanpa map | 21,3 ms (tidak masuk akal, laptop sedang menurunkan kecepatan GPU) |
| Tanpa HUD | 22,9 ms (sama) |
| Hanya langit | 7,1 ms |

Yang termahal adalah senjata di tangan. FPS saat main 40 sampai 61 tanpa batas.

Graphics check kedua (29 Desember 2026, laptop dan pengaturan yang sama, Update 2, versi b85dab47f2d2):

| Isi gambar | GPU | FPS |
|---|---|---|
| Semua | 20,6 ms | 45 |
| Tepi 2x | 15,6 ms | 48 |
| Tepi mati | 15,3 ms | 61 |
| Gambar 70% | 15,9 ms | 60 |
| Tanpa karakter | 14,8 ms | 61 |
| Tanpa senjata | 9,8 ms | 61 |
| Tanpa map | 15,7 ms | 61 |
| Tanpa HUD | 20,7 ms | 46 |
| Hanya langit | 7,2 ms | 61 |

FPS saat main 40 sampai 61 tanpa batas dan 38 sampai 60 dengan batas 60. Penyaring tekstur biasa (keputusan 111) tidak terbukti membantu di laptop acuan. Senjata di tangan masih yang termahal.

## Uji performa laptop acuan, 26 Desember 2026

Ryzen 3 3250U, Chrome. Angka dalam kurung adalah 1% terendah.

| Versi | Low | Medium | High | Detail 1080p |
|---|---|---|---|---|
| Sebelum penghematan CPU | 56 (28) | 55 (30) | 53 (32) | 57 (31) |
| Setelah penghematan CPU | 60 (60) | 60 (60) | 58 (34) | 44 (33) |

Pada pengukuran kedua: 38 draw call, animasi 1,11 ms, penglihatan bot 1,25 ms, memori video 126 MB. Low dan Medium stabil penuh. Pengaturan 1080p sekarang dibatasi GPU. Versi dengan lengan baru belum diukur di laptop acuan.
