# AI Behavior: Monsoon Line

Status: versi 0.7 (PR 36, tingkat Unreal dan cara bertarung). Bagian 2, 3, 4a (semua benda lempar), 4b, dan 5 sudah berjalan di Training (`game/bots/`). Bagian 6 sudah berjalan, bagian 7 menyusul.

| File | Isi |
|---|---|
| `bot_squad.gd` | Siapa terlihat oleh siapa, suara, laporan rekan, granat di dekatnya, jalannya peluru, tempat hidup kembali |
| `bot.gd` | Ingatan, keputusan, langkah, bidikan, dan lemparan satu bot |
| `bot_plan.gd` | Apa yang dikerjakan saat tidak ada musuh di depan mata: rencana, jalan, menunggu, berjaga, dan ingatan tentang penembaknya |
| `bot_guess.gd` | Peta dugaan satu tim: di mana lawan mungkin berada |
| `bot_map.gd` | 238 tempat di map: jaraknya, mana yang saling terlihat, tepi tempat orang muncul, dan sisi setiap tempat yang terbuka ke arah markas lawan. Datanya `assets/ground.json` |
| `bot_throws.gd`, `bot_plays.gd` | Lemparan satu bot, dan lemparan satu tim yang direncanakan bersama |
| `bot_nav.gd` | Peta jalan setengah meter per kotak untuk lantai dasar dan loteng, rute, tempat berlindung, dan tempat berjaga |
| `bot_arms.gd` | Lengan, dada, dan kepala: senjata terangkat, membidik, tuas dan pompa, mengisi peluru, melempar |
| `bot_duel.gd` | Dengan musuh di depan mata: kapan memakai pembidik, langkah menyamping, kerja dari sudut, lompatan, lawan lebih dari satu, cara shotgun mendekat dan sniper keluar dari garis tembak |
| `../core/shoulder.gd` | Letak setiap senjata di tubuh: terangkat dan di pembidik |
| `../player/player.gd` | `wanted()` dan `driven()`: kecepatan dan percepatan, dipakai player dan bot |

Batas yang diketahui: bot belum memasang, membawa, atau mengambil C4 (rencananya di [Bomb_Mission.md](Bomb_Mission.md) bagian 6).

Jarak dengar, sama untuk pemain dan bot (`RULES` di `data/build_items.py`):

| Suara | Terdengar sampai |
|---|---|
| Tembakan | Seluruh map |
| Langkah berlari | 25 m |
| Isi ulang | 14 m |
| Ganti senjata, mencabut pin granat | 12 m |
| Langkah pelan (Shift atau jongkok) | 3,5 m, dan sering terlewat |
| Ledakan | 30 m |

Dinding di antaranya memotong jarak itu menjadi 60%, kecuali untuk tembakan dan ledakan. Yang terdengar hanya lokasi perkiraan.

Jenis kelima selain empat kepribadian di bagian 4 adalah penembak runduk: sabar, hati-hati, dan paling suka sniper.

Tingkat bot (Easy, Normal, Hard, Expert, Legend, Unreal) hanya dipilih di training ground. Di dunia Monsoon, kemampuan bot mengikuti pangkatnya.

## 1. Tujuan

Pemain merasa melawan orang: bisa ditebak dari kebiasaannya, bisa dikejutkan, dan bisa salah. Yang terpenting, bot terasa hidup.

Keahlian naik bersama pangkat, tetapi tidak ada bot yang bodoh:

| Naik bersama pangkat | Dimiliki semua bot |
|---|---|
| Waktu reaksi dan ketepatan bidikan | Berlindung saat tertembak atau mengisi peluru |
| Kontrol recoil | Mendengar langkah dan memeriksa sumbernya |
| Ketepatan lemparan granat dan utility | Tidak mengulang jalur yang baru gagal |
| Kerja sama dan pembacaan kebiasaan lawan | Memilih memutar, menahan, atau mundur sesuai keadaan |

## 2. Indra

| Indra | Aturan |
|---|---|
| Mata | Selebar layar player 16:9: 92 derajat tanpa pembidik, 71 derajat dengan pembidik, 23 derajat dengan scope sniper. Sejauh map, dengan garis pandang ke kepala dan dada. Musuh di tepi pandangan, di tempat jauh, atau di bawah atap tanpa lampu lebih lambat disadari |
| Insting | Orang yang berdiri tepat di belakang tanpa suara (1,7 m) hanya terasa dengan peluang 5, 8, 12, 16, 20, atau 22% menurut pangkat, dilempar sekali setiap kali ia mendekat. Hasilnya hanya curiga dan menoleh |
| Mata, kilat laras | Kilat yang masuk ke sudut pandang dan tidak terhalang memberi tahu arah penembak, juga jika orangnya sendiri belum dikenali |
| Telinga | Mendengar tembakan, langkah, dan isi ulang. Hanya memperoleh lokasi perkiraan |
| Laporan rekan | Datang setelah jeda 0,3 sampai 0,8 detik. Musuh yang dilihat pemain diberitahukan ke rekan bot dengan cara yang sama |

Bot tidak pernah membaca posisi pemain langsung dari data game.

### Smoke

- Smoke menutup persis seperti yang digambar di layar (`FxFire.smoke_between`). Aturan yang sama dipakai untuk bot, rekan, tanda rekan, dan nama di crosshair player.
- Seseorang terlihat bila lebih dari 15% tubuhnya tampak. Makin tertutup, makin lambat ia dikenali (sampai 2,5 kali) dan makin kurang tepat bidikannya (sampai 1,9 kali).
- Yang tertutup penuh ditembak dengan menebak: 3 sampai 5 peluru, paling banyak dua kali, ke tempat ia terakhir terlihat atau terdengar dalam 2,5 detik terakhir, paling jauh 25 m (shotgun 9 m). Peluangnya 23% untuk Easy sampai 70% untuk Legend. Sniper tidak melakukannya.
- Tanpa tanda, atau bila ada rekan di garisnya, bot tidak menembak.

### Flash

Satu rumus untuk player dan bot (`Blasts.dazzle`): penuh sampai sekitar 6 m, melemah sampai 20 m, tinggal 30% bila membelakanginya, dan paling lama 2,4 detik. Bot memalingkan muka hanya sejauh yang perlu, sekitar 120 derajat.

## 3. Ingatan

Bot menyimpan lokasi terakhir musuh beserta tingkat keyakinan yang menurun seiring waktu. Setelah keyakinan habis, bot berhenti mencari.

### Peta dugaan

Setiap tim punya satu peta dugaan yang dipakai bersama.

- Lawan dianggap mulai dari markasnya, lalu menyebar paling cepat secepat orang berlari.
- Tempat yang sedang dilihat seorang rekan dan ternyata kosong dicoret.
- Suara, tembakan, kilat laras, dan laporan rekan menaikkan dugaan di tempat itu.
- Lawan yang tumbang tidak dicari. Setelah waktunya hidup lagi, ia dianggap mulai dari markasnya.
- Posisi asli lawan tidak pernah masuk ke peta ini. Tes memindahkan lawan tanpa suara dan memastikan petanya tetap sama.

### Sisi yang terbuka

Setiap bot tahu dari sisi mana saja musuh bisa muncul di tempat ia berdiri (`BotMap.sides`). Sisi itu dihitung dari markas lawan lewat tempat yang tidak terlihat dari sana.

- Ia menghitung detik tercepat musuh bisa sampai ke sisi itu (`BotGuess.soonest`), dari markasnya atau dari tempat musuh terakhir terlihat, dengan kecepatan orang berlari. Posisi asli musuh tidak dipakai.
- Sisi yang sudah bisa didatangi dilirik bergantian. Makin lama tidak dilihat, makin dulu dilihat, juga saat ia sedang menjaga tempat lain.
- Sisi yang sedang dijaga rekan di dekatnya dibiarkan.
- Untuk menunggu, ia memilih tempat dengan paling banyak dua sisi terbuka. Kalau tempatnya terlalu terbuka, ia pindah dulu, paling jauh 9 m.

### Ingatan dari kehidupan sebelumnya

Bot yang tertembak ingat dari mana tembakannya datang, paling lama 60 detik. Ia menghindari jalan yang terlihat dari sana dan datang dari sisi lain. Ingatan itu hilang setelah penembaknya tumbang atau setelah tempatnya diperiksa dan kosong. Ia tidak diberi tahu bila penembaknya sudah pindah.

## 4. Keputusan

Beberapa kali per detik bot menilai pilihan: menyerang, berlindung, memutar, menahan posisi, menolong rekan, melempar utilitas, atau mengisi peluru. Kepribadian mengubah bobotnya.

### Rencana saat tidak ada musuh di depan mata

Tidak ada jalur patroli. Bot melihat peta dugaan timnya dan memilih yang paling membantu:

| Rencana | Isi |
|---|---|
| Menyerang | Ke tempat yang melihat lawan dari jarak yang cocok dengan senjatanya |
| Memutar | Sama, tetapi lewat jalan yang jarang terlihat atau belum dipakai rekan |
| Menunggu | Beberapa detik di sudut yang akan dilewati lawan |
| Tempat penting | Disebutkan oleh mode permainan, nanti dipakai untuk lokasi bom dan C4 |

- Dua rekan ke tempat yang sama itu baik, tiga terlalu banyak. Yang lain memilih sasaran atau sisi lain.
- Keberanian datang dari mode (`MatchRules.orders()`), sifat bot, HP, dan jumlah rekan di dekatnya dibanding dugaan lawan. Tim yang tertinggal lebih berani, tim yang unggul di akhir waktu lebih hati-hati.

### Hasil pengukuran kesulitan

Pemain buatan yang selalu bermain sama melawan bot, 40 sampai 90 menit permainan per tingkat (`tools/dev/shots/match.gd`). Angkanya adalah kill pemain dibagi kematiannya.

| Tingkat | PR 33 | PR 34 | PR 35 |
|---|---|---|---|
| Normal | 1,99 | 1,27 | 1,31 |
| Hard | 1,14 | 0,73 | 0,80 |
| Expert | 0,89 | 0,55 | 0,56 |
| Legend | 0,63 | 0,40 | 0,47 |

Sejak PR 36 pemain buatan yang tersangkut di atas benda dikembalikan ke markas, jadi angkanya sedikit berbeda dari tabel di atas. Kedua versi diukur ulang dengan alat dan seed yang sama, 90 menit per tingkat:

| Tingkat | PR 35 | PR 36 |
|---|---|---|
| Normal | 1,46 | 1,36 |
| Hard | 0,89 | 0,68 |
| Expert | 0,58 | 0,44 |
| Legend | 0,52 | 0,42 |
| Unreal | | 0,20 |

Angka ini naik turun sekitar 20% dari satu pengukuran ke pengukuran berikutnya, dan pemain buatan tidak menghindari granat.

### Arah mata dan laras

- Laras selalu searah pandangan. Saat tidak ada musuh yang terlihat, bot membidik tepi tempat lawan akan muncul, setinggi kepala, bukan benda di depannya. Sesekali ia memeriksa tepi lain.
- Bot tahu semua jalan keluar dari tempat musuh bersembunyi (`BotMap.exits`). Ia paling lama melihat jalan yang terdekat dengan musuh itu, dan melirik yang lain sebentar setelah musuh sempat sampai ke sana.
- Jalan buntu tidak dilihat (`BotMap.openings`).
- Bot jarang menoleh jauh dua kali dalam 2 detik, tidak berputar ke arah yang sama terus, dan kembali lewat sisi ia datang. Pengecualiannya: tertembak, atau suara baru dalam 8 m.
- Mata tetap di tempat yang baru terdengar selama 3 detik, dan pada sesuatu yang bergerak di tepi pandangan sampai ia tahu siapa itu.
- Bot yang kena tembak langsung menoleh ke arah datangnya peluru.
- Mendengar langkah mendekat dalam 15 m, bot yang cerdik berhenti 1 sampai 2 detik dengan laras di tepi itu.
- Di markas sendiri bot tidak menoleh ke belakang tanpa tanda.

| Kepribadian | Kecenderungan |
|---|---|
| Rusher | Maju cepat, memilih SMG dan shotgun |
| Flanker | Memilih jalur sepi |
| Anchor | Menahan titik penting, sabar |
| Support | Dekat dengan rekan, sering memakai utilitas |

### Cara pemain berpengalaman

Seberapa sering bot melakukan hal di bawah ini mengikuti angka `craft` di `data/build_items.py`: Easy 0, Normal 0,10, Hard 0,35, Expert 0,60, Legend 0,80, Unreal 1.

| Hal | Isi |
|---|---|
| Sudut yang berbeda | Setelah terlihat di satu sisi, ia keluar dari sisi lain, dari ketinggian lain, atau sambil melompat. Kalau tidak ada sisi lain, ia pergi dari sana |
| Memancing tembakan | Hanya bahunya yang keluar sebentar. Begitu lawan menembak, ia langsung keluar |
| Pindah setelah menang | Setelah menumbangkan orang, ia pindah beberapa meter ke balik benda dan mengisi peluru |
| Langkah dan berhenti | Rifle mulai sekitar 10 m: bergeser, berhenti 0,2 sampai 0,4 detik untuk menembak, lalu bergeser lagi |
| Lompat ke perlindungan | Berlari, melompat, menembak di udara, dan mendarat di balik benda. Titik mendaratnya dihitung sebelum melompat |
| Lompat mengintip | Dari balik benda ia melompat sebentar untuk melihat atau memancing tembakan, lalu kembali ke tempat semula |
| Menembak di udara | Shotgun sampai 9 m, SMG dan pistol sampai 8 m, rifle sampai 6 m. Sniper hanya mengintip. Sebarannya sama dengan player |
| Lawan dua orang | Ia bergeser ke tempat yang hanya terlihat oleh satu orang |
| Lawan tiga orang, atau dua saat HP rendah | Ia mundur ke balik benda |
| Ditembak dari samping | Ia keluar dari garis tembak kedua lawannya, atau berbalik ke penembak yang baru |
| HP di bawah 55 | Ia menunggu di sudut dan membiarkan lawan datang |
| Tempat terbuka | Ia menghindari halaman bila ada jalan di sampingnya |

### Bergerak dalam pertarungan

- Bot menembak sambil melangkah: menyamping, mendekat, atau mundur. Satu langkah menyambung ke langkah berikutnya, panjangnya tidak sama, dan arahnya tidak selalu berganti. Yang berhenti hanya sniper dan orang yang menembak pendek dari jauh.
- Makin tinggi kecerdikannya, makin jarang bot berhenti untuk berpikir: mudah sekitar separuh langkah, legend 1 dari 20.
- Peek & shot: bila ada tempat satu langkah di samping yang tidak terlihat musuh, bot bekerja dari sana. Ia keluar, menembak, masuk lagi, dan mengisi peluru di dalam. Tempat keluarnya selalu sedikit berbeda. Bot yang cerdik kadang hanya memperlihatkan bahu untuk memancing tembakan.
- Quick shot: bot berganti ke pistol lalu kembali, sehingga tembakan berikutnya datang setelah 0,60 detik. Itu secepat yang bisa dilakukan pemain, tidak pernah lebih cepat. Dengan Remington 870 dilakukan mulai Normal (21% tembakan, Hard 53%, Expert 81%, Legend 97%). Dengan Remington 700 hanya mulai Hard (10%, Expert 72%, Legend 96%).
- Tembakan sambil melompat: bot shotgun yang sedang menyerbu kadang melompat di 5 m terakhir, makin sering makin tinggi pangkatnya. Tinggi, lama, dan sebaran tembakannya sama dengan pemain.
- Trade kill: saat rekan tumbang dalam 15 m, dua rekan terdekat langsung mengejar penembaknya. Peluangnya 24% untuk Easy sampai 95% untuk Legend.
- Crossfire: bila rekan sudah berhadapan dengan musuh di satu tempat, bot memilih jalan yang mendatanginya dari sisi lain.
- Mendekat diam-diam: karena langkah lari terdengar 25 m, bot yang cerdik sering berjalan tanpa suara di 24 m terakhir.
- Rekan yang berada dalam 4 m saling menjauh. Kalau ada yang sudah maju ke satu tempat, yang lain memutar atau menunggu sebentar.
- Bot yang pelurunya siap tidak lari jauh membelakangi musuh. Tempat berlindung harus dalam 4 m, kalau tidak ia bertarung sambil bergerak.
- Tujuan tidak pernah lebih penting daripada musuh di dekatnya. Suara, laporan, atau gerakan dalam jarak sekitar 16 sampai 24 m (bergantung kesabarannya) membuat bot berhenti dan mengurusnya dulu. Kabar dari jauh diserahkan kepada rekan yang lebih dekat.
- Sambil berjalan, mata melihat ke depan, ke satu sisi, lalu ke depan lagi, dan setiap pandangan ditahan sejenak. Bot hanya melihat ke arah yang ada lantainya, tidak ke laut, dan tidak menoleh ke belakang untuk suara yang sudah lama. Orang yang berlari di sampingnya ia ketahui dari langkahnya.
- Mengisi peluru: bot yang terlihat dari banyak arah pergi dulu ke sudut atau dinding yang hanya punya sedikit jalan masuk, tidak terlihat oleh semua musuh yang ia ketahui, dan tidak melewati mereka. Di sana ia membelakangi dinding dan menghadap jalan masuknya. Tanpa tempat seperti itu ia mengisi sambil terus bergerak, dengan muka ke arah musuh.
- Yang menunggu di balik dinding tidak menatap dinding itu. Ia melihat ke jalan terbuka tempat musuh akan muncul.
- Yang baru tertangkap mata ditatap terus sampai bot tahu siapa itu, juga sambil berjalan.
- Satu rencana pada satu waktu: tujuan lain harus jelas lebih baik (setara 14 m lebih dekat) sebelum bot meninggalkan yang sedang ia kerjakan.
- Jalan terlindung: bot yang cerdik memilih jalan yang jarang terlihat bila tidak lebih dari 35% lebih panjang, dan melihat ke dua sisi sebelum melangkah ke tempat terbuka.
- Bot shotgun yang ditembaki dari jauh mundur satu langkah ke balik benda dan mendekat dari sana, bila bendanya dalam 3,5 m.
- Badan berputar paling cepat 6,5 radian per detik.
- Gerak bot sama dengan player: lari, jalan pelan (Shift), jongkok, menyamping 90%, dan percepatan 52. Tidak ada langkah khusus di tanjakan loteng.

### Setiap senjata punya caranya

| Senjata | Cara |
|---|---|
| Sniper | Memilih satu dari 30 tempat berjaga (4 di loteng), membidik lewat scope ke tempat orang biasa keluar dari balik benda, dan menembak siapa pun yang lewat. Setelah menembak ia keluar dari scope dan bergeser ke balik benda selama tuas ditarik. Ia pindah setelah 12 sampai 24 detik, setelah kena tembak, atau setelah posisinya ketahuan |
| Shotgun | Menyusuri dinding dan gudang supaya tidak terlihat dari jauh, dan baru menembak setelah pola pelurunya tepat di badan. Ia menunggu di sudut hanya selama ada tanda musuh dalam 30 m, dan pergi setelah 3,5 sampai 6 detik yang sepi. Ia lebih sering mendatangi daripada menunggu, dan menyerbu lewat jalan sempit di balik lemparannya sendiri (lihat di bawah). Setelah menembak ia melangkah ke balik benda terdekat selama pompa ditarik dan keluar lagi di sisi lain, atau melangkah jauh ke samping bila tidak ada benda. Di loteng ia menunggu di samping ujung tanjakan. Peluru masuk satu per satu, dan pengisian dipotong begitu ada musuh yang bisa ditembak. Glock hanya dipakai saat ditembaki dari jauh dan tidak ada tempat berlindung |
| Rifle dan SMG | Bertarung di jaraknya, sambil bergerak |
| Pistol | Saat magazen habis dan musuh dalam 24 m, saat sniper didekati, atau saat shotgun tidak menjangkau |
| Pisau | Saat musuh dekat dan membelakangi, atau saat semua peluru habis |

Tiga cara shotgun menyerbu:

1. Flash dilempar, bot menunggu di balik sudut terakhir, lalu masuk begitu flash meledak.
2. M67 dilempar, lalu bot masuk begitu meledak.
3. Smoke dilempar beberapa langkah di depan lawan. Bot masuk ke dalamnya, menunggu di dekat tepinya 6 sampai 9 detik, keluar sebentar di sisi yang berbeda-beda, dan menerkam yang ada dalam 10 m.

Tempat berjaga dihitung dari map oleh `tools/dev/nav_trim.gd`, bukan ditulis tangan.

### Memilih senjata

Setiap kali hidup lagi, bot memilih sendiri senjata utamanya. Yang dinilai: senjata kesukaan kepribadiannya, jumlah kill per kehidupan dengan senjata itu, dan berapa rekan yang sudah membawanya. Senjata yang tidak menghasilkan ditinggalkan. Kalau menemukan senjata yang nilainya jelas lebih baik di lantai, bot mengambilnya.

## 4a. Granat dan utility

Bot tidak perlu melihat musuh untuk melempar. Cukup ada alasan, misalnya mau masuk ke tempat yang mungkin dijaga.

| Benda | Cara memakai |
|---|---|
| Flashbang | Dilempar ke balik sudut, ditunggu meledak, lalu bot langsung mengintip. Rekan di dekatnya diberi tahu supaya memalingkan muka. Boleh mengenai rekan bila musuh ikut terkena |
| M67 | Dilempar ke tempat yang biasa dipakai bersembunyi, lalu bot maju setelah meledak. Rekan hanya terguncang, jadi arah yang ada rekannya tetap boleh |
| Smoke | Dilempar di antara dirinya dan musuh sebelum menyeberangi tempat terbuka, atau saat terdesak di balik benda. Tidak pernah di depan rekan yang sedang menembak |
| Decoy | Jatuh sekitar 7 m di samping musuh, lalu bot masuk dari sisi lain. Decoy meniru senjata pelemparnya dan hanya menipu lawannya |
| Medkit (nanti) | Bisa dipakai untuk rekan |

- Titik jatuh dihitung dulu dengan lengkung lemparan yang sama seperti pemain. Pangkat tinggi lebih tepat.
- Bekal setiap bot sama dengan pemain: satu M67 dan satu benda lain. Shotgun hanya membawa flash atau smoke.
- Lemparan hanya direncanakan bila lengkungnya benar-benar sampai: ke tempat musuh, atau ke bukaan di depannya.

### Lemparan bersama

Jeda 5 detik per tim dihapus. Dua sampai empat bot dalam 27 m bisa memakai satu rencana, makin sering makin tinggi pangkatnya:

| Rencana | Isi |
|---|---|
| Smoke lalu flash | Smoke menutup pandangan, 1,5 detik kemudian flash, lalu masuk bersama |
| Dari dua sisi | Dua atau tiga M67 dilempar pada saat yang sama dari arah berbeda |
| Flash lalu M67 | M67 meledak selagi lawan masih buta |
| Berurutan | M67 menyusul setiap 1,1 detik |
| Flash lalu masuk | Satu flash, semua masuk begitu meledak |

Tanpa rencana, tidak ada smoke kedua dalam 9 m selama 12 detik, M67 kedua dalam 7 m selama 2,8 detik, atau flash kedua dalam 14 m selama 2,5 detik.

Menghadapi lemparan lawan:

- Melihat atau mendengar granat jatuh di dekatnya, bot lari menjauh atau ke balik dinding. Waktu reaksinya sama seperti reaksi lain, jadi bisa terlambat.
- Melihat flashbang datang, bot langsung lari ke balik benda. Mukanya baru dipalingkan pada setengah detik terakhir sebelum flash meledak, lalu ia langsung kembali siap. Kalau terlambat, bot buta seperti pemain.
- Flash yang dilempar bot sendiri diikuti serbuan, dan bot yang cerdik mengajak rekannya.
- Setelah flash atau smoke lawan, bot menduga serangan akan datang dan berpindah atau menjaga sudutnya.

### 4b. Saat bot terkena flash

Bot tidak berdiri diam. Urutannya:

1. **Ingatan sebelum flash.** Setiap bot terus menyimpan keadaan sekitarnya selama 3 detik terakhir: dinding dan tempat berlindung terdekat, jalan mundur, serta tempat terakhir musuh dan rekan terlihat.
2. **Seberapa buta.** Lama buta bergantung pada jarak dan arah pandang. Membelakangi flash hanya sedikit terganggu.
3. **Bergerak dari ingatan.** Bot melangkah ke tempat berlindung yang diingat. Ia bisa salah: menyenggol benda, berhenti terlalu cepat, atau memilih sisi yang keliru. Bot berpangkat tinggi lebih jarang salah.
4. **Menembak atau tidak.** Jika musuh baru saja terlihat dekat, bot boleh menembak pendek ke tempat terakhir itu. Jika rekan ada di arah yang sama, bot tidak menembak.
5. **Memberi tahu rekan.** Rekan yang tidak buta menjaga arah datangnya flash.
6. **Pulih bertahap.** Penglihatan kembali sedikit demi sedikit. Selama itu bot hanya mengenali benda dekat.
- Ledakan di dekatnya membuat bidikan bot goyah sebentar.

## 5. Menembak seperti manusia

- Waktu reaksi awal: mudah 420 ms, normal 300 ms, sulit 220 ms, expert 180 ms, legend 155 ms, unreal 145 ms, dengan variasi.
- Musuh yang memang diduga ada di sana dikenali lebih cepat, hanya bila bot sedang melihat ke arah itu: 40% mulai Normal, sekitar 15% untuk Easy.
- Orang di tepi pandangan dikenali lebih lambat, dan begitu bot menatapnya lurus keterlambatan itu hilang.
- Di atas 11 m, rifle dan SMG mengangkat pembidik dulu sebelum tembakan pertama, kecuali sedang ditembaki.
- Bidikan bergerak ke sasaran, melewatinya sedikit, lalu dikoreksi.
- Bot memakai model recoil yang sama. Kontrol recoil: mudah 0,25, normal 0,50, sulit 0,75, expert 0,88, legend 0,94, unreal 0,98.
- Bidikan ke kepala: mudah 12% pertarungan, normal 20%, sulit 33%, expert 42%, legend 45%, unreal 66%. Goyangan bidikan: normal 1,2 derajat, sulit 0,64, expert 0,46, legend 0,39, unreal 0,25.
- Pada jarak jauh bot menembak pendek. Saat panik, bot cenderung menahan pelatuk.
- Tangan bot ikut arah lari sasaran, lalu tertipu sebentar setiap kali arah itu berganti. Itu sebabnya orang yang bergerak ke kiri dan kanan lebih sulit kena.
- Kecerdikan (`wits`): mudah 0,15, normal 0,60, sulit 0,82, expert 0,94, legend 1, unreal 1,03 (dinaikkan di PR 34). Makin tinggi, makin sering bot berhenti dulu untuk menembak, memutar lewat jalur lain, menyerbu orang yang mengisi peluru, dan memeriksa tempat musuh biasa menembak.
- Bot tidak berjaga dua kali berturut-turut di titik yang sama, dan tidak berjaga di dalam markasnya sendiri.
- Bot menembak melewati rekan, karena pelurunya menembus rekan. Ia menahan tembakan bila rekan tepat di depan larasnya (1,4 m). Bot sniper selalu menunggu garisnya kosong.
- Kesulitan tidak mengubah kesehatan atau kerusakan.

### Kapan bot menembak

- Peluru berangkat dari mata kanan bot yang sebenarnya, dan mata itu juga yang dipakai untuk melihat.
- Bot yang bidikannya sudah tepat segera menembak. Ia tidak menunggu rekannya selesai.
- Shotgun di atas 15,5 m dan sniper yang bidikannya belum tenang tidak diam: ganti pistol, mendekat, bergeser, atau berlindung.

### Cara bot memegang senjata

Senjata selalu terangkat, sama seperti player. Tidak ada pose santai atau siaga.

| Keadaan | Kapan | Wujudnya |
|---|---|---|
| Terangkat | Berjalan, berlari, diam, dan menembak tanpa pembidik | Popor di bahu, laras lurus ke arah pandang, kepala dekat popor, punggung tegak |
| Membidik | Menembak dari jauh atau menjaga sudut yang jauh | Pipi di popor, mata kanan tepat di garis pembidik |

- Pembidik baru dipakai di atas batas ini: AKM 10 m, MP5 12 m, Glock 8 m, Remington 870 13 m. Batasnya berubah sampai 30% untuk setiap duel. Bot yang bertahan lebih dari 1,3 detik di depan musuh memakainya lebih awal, dan selama musuhnya terlihat ia tidak menurunkannya. Remington 700 dibidik di atas 4 m, setelah larasnya mengarah ke musuh. Tanpa pembidik, sebaran pelurunya sama dengan milik pemain.
- Tanpa musuh yang terlihat, pembidik hanya dipakai saat berdiri menjaga sudut yang jauh: 2,2 sampai 4,5 detik (sniper 3 sampai 6), lalu 0,5 sampai 1 detik melihat tanpa pembidik. Shotgun tidak melakukannya. Pembidik turun saat berjalan atau saat ada suara dekat di luar pandangannya.
- Glock dan MP5 paling cepat sampai di pembidik, Remington 700 paling lambat.
- Saat berlari, telapak kaki menghadap arah lari dan pinggul ikut separuhnya, jadi pinggang tidak terpuntir. Lari menyamping memakai langkah pendek dan cepat.
- Saat membidik, badan bernapas, tembakan mendorong bahu, dan hanya mata yang bergerak. Sniper paling tenang.
- Setelah menembak dengan Remington 700, bot keluar dari scope, menarik tuas, lalu kembali ke scope, dengan waktu yang sama seperti player. Tuas dan pompa di badan bot ikut bergerak bersama tangannya.
- Saat kena flash, bot tetap menutup mata dengan lengannya.

### Melihat lewat mata bot

- Ghost mode terbuka di Training, di trial dan di server utama. Di mode sungguhan, yang sudah tumbang hanya bisa melihat lewat mata rekannya.
- Di POV bot tampak tangan, senjata, kilat laras, crosshair, dan scope yang sama dengan milik player (`game/player/mimic_view.gd`).
- Catatan rencana, kotak, dan jalur hanya tampil di Training. Nama yang terlihat hanya rekan bot itu.

## 6. Senjata di lantai

- Bot yang tumbang menjatuhkan senjatanya beserta sisa peluru, sama seperti pemain.
- Bot yang slot senjatanya kosong atau kehabisan peluru mencari senjata di lantai yang pernah ia lihat, paling jauh 12 m, dan hanya bila jalannya tidak terlihat musuh.
- Bot tidak membuang senjata yang masih berpeluru, kecuali menemukan senjata yang nilainya jelas lebih baik baginya saat keadaan aman.

## 7. Kehidupan di luar pertandingan

Bot memiliki pangkat, Points, title, senjata, clan, jadwal online, dan pendapat tentang pemain lain. Kejadian dihitung saat pemain berada di lobby, tidak dengan pertandingan 3D sungguhan.

## 8. Batas beban

Terukur di mesin pengembangan: sekitar 1,85 ms per frame untuk sembilan bot beserta animasinya (PR 33). Tes bot PR 34 mencatat 0,94 ms untuk seluruh pikiran bot, dan 2,38 ms pada 5% frame terberat. Laptop acuan belum diukur.

Perangkat acuan hanya memiliki 2 inti CPU. Penglihatan dihitung bergiliran, paling banyak 3 bot per frame. Paling banyak 2 bot mengambil keputusan baru dalam satu langkah fisika (PR 35). Sasaran waktu untuk seluruh AI adalah di bawah 3 ms per frame.
