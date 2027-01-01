# AI Behavior: Monsoon Line

Status: versi 0.4. Bagian 2, 3, 4a (semua benda lempar), 4b, dan 5 sudah berjalan di Training (`game/bots/`). Bagian 6 sudah berjalan, bagian 7 menyusul.

| File | Isi |
|---|---|
| `bot_squad.gd` | Siapa terlihat oleh siapa, suara, laporan rekan, granat di dekatnya, jalannya peluru, tempat hidup kembali |
| `bot.gd` | Ingatan, keputusan, langkah, bidikan, dan lemparan satu bot |
| `bot_nav.gd` | Peta jalan setengah meter per kotak untuk lantai dasar dan loteng, rute, tempat berlindung, dan tempat berjaga |
| `bot_arms.gd` | Lengan, dada, dan kepala: senjata terangkat, membidik, tuas dan pompa, mengisi peluru, melempar |
| `bot_duel.gd` | Dengan musuh di depan mata: kapan memakai pembidik, langkah menyamping, kerja dari sudut, cara shotgun mendekat dan sniper keluar dari garis tembak |
| `../core/shoulder.gd` | Letak setiap senjata di tubuh: terangkat dan di pembidik |
| `../player/player.gd` | `wanted()` dan `driven()`: kecepatan dan percepatan, dipakai player dan bot |

Batas yang diketahui: bot belum memasang, membawa, atau mengambil C4 (rencananya di [Bomb_Mission.md](Bomb_Mission.md) bagian 6), dan belum menembak ke dalam smoke dengan menebak.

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

Tingkat bot (Easy, Normal, Hard, Expert, Legend) hanya dipilih di training ground. Di dunia Monsoon, kemampuan bot mengikuti pangkatnya.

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
| Mata | Sudut 92 derajat, selebar layar 16:9, sejauh map, dengan garis pandang ke kepala dan dada. Musuh di tepi pandangan, di tempat jauh, atau di bawah atap tanpa lampu lebih lambat disadari |
| Insting | Orang yang berdiri tepat di belakang tanpa suara (1,7 m) hanya terasa dengan peluang 5, 8, 12, 16, atau 20% menurut pangkat, dilempar sekali setiap kali ia mendekat. Hasilnya hanya curiga dan menoleh |
| Mata, kilat laras | Kilat yang masuk ke sudut pandang dan tidak terhalang memberi tahu arah penembak, juga jika orangnya sendiri belum dikenali |
| Telinga | Mendengar tembakan, langkah, dan isi ulang. Hanya memperoleh lokasi perkiraan |
| Laporan rekan | Datang setelah jeda 0,3 sampai 0,8 detik. Musuh yang dilihat pemain diberitahukan ke rekan bot dengan cara yang sama |

Smoke menutup mata, juga mata rekan. Orang di dalam atau di balik smoke tidak terlihat. Bot tetap boleh menembak ke dalam smoke dengan menebak dari lokasi terakhir, suara, atau arah tembakan yang datang, dengan sebaran lebar dan peluru terbatas. Flashbang mematikan mata sementara. Bot tidak pernah membaca posisi pemain langsung dari data game.

## 3. Ingatan

Bot menyimpan lokasi terakhir musuh beserta tingkat keyakinan yang menurun seiring waktu. Setelah keyakinan habis, bot berhenti mencari.

## 4. Keputusan

Beberapa kali per detik bot menilai pilihan: menyerang, berlindung, memutar, menahan posisi, menolong rekan, melempar utilitas, atau mengisi peluru. Kepribadian mengubah bobotnya.

| Kepribadian | Kecenderungan |
|---|---|
| Rusher | Maju cepat, memilih SMG dan shotgun |
| Flanker | Memilih jalur sepi |
| Anchor | Menahan titik penting, sabar |
| Support | Dekat dengan rekan, sering memakai utilitas |

### Bergerak dalam pertarungan

- Bot menembak sambil melangkah: menyamping, mendekat, atau mundur. Satu langkah menyambung ke langkah berikutnya, panjangnya tidak sama, dan arahnya tidak selalu berganti. Yang berhenti hanya sniper dan orang yang menembak pendek dari jauh.
- Makin tinggi kecerdikannya, makin jarang bot berhenti untuk berpikir: mudah sekitar separuh langkah, legend 1 dari 20.
- Peek & shot: bila ada tempat satu langkah di samping yang tidak terlihat musuh, bot bekerja dari sana. Ia keluar, menembak, masuk lagi, dan mengisi peluru di dalam. Tempat keluarnya selalu sedikit berbeda. Bot yang cerdik kadang hanya memperlihatkan bahu untuk memancing tembakan.
- Quick shot: bot berganti ke pistol lalu kembali, sehingga tembakan berikutnya datang setelah 0,60 detik. Itu secepat yang bisa dilakukan pemain, tidak pernah lebih cepat. Dengan Remington 870 dilakukan mulai Normal (20% tembakan, Hard 57%, Expert 77%, Legend 97%). Dengan Remington 700 hanya mulai Hard (9%, Expert 59%, Legend 96%).
- Tembakan sambil melompat: bot shotgun yang sedang menyerbu kadang melompat di 5 m terakhir, makin sering makin tinggi pangkatnya. Tinggi, lama, dan sebaran tembakannya sama dengan pemain.
- Trade kill: saat rekan tumbang dalam 15 m, dua rekan terdekat langsung mengejar penembaknya. Peluangnya 24% untuk Easy sampai 95% untuk Legend.
- Crossfire: bila rekan sudah berhadapan dengan musuh di satu tempat, bot memilih jalan yang mendatanginya dari sisi lain.
- Mendekat diam-diam: karena langkah lari terdengar 25 m, bot yang cerdik sering berjalan tanpa suara di 24 m terakhir.
- Rekan yang berada dalam 4 m saling menjauh. Kalau ada yang sudah maju ke satu tempat, yang lain memutar atau menunggu sebentar.
- Map dibagi menjadi empat wilayah: gudang, halaman, dermaga, dan loteng. Setiap bot memegang satu wilayah selama 18 sampai 34 detik, dan lebih suka wilayah yang belum dijaga rekan. Semua jenis senjata bisa naik ke loteng.
- Tujuan tidak pernah lebih penting daripada musuh di dekatnya. Suara, laporan, atau gerakan dalam jarak sekitar 16 sampai 24 m (bergantung kesabarannya) membuat bot berhenti dan mengurusnya dulu. Kabar dari jauh diserahkan kepada rekan yang lebih dekat.
- Sambil berjalan, mata melihat ke depan, ke satu sisi, lalu ke depan lagi, dan setiap pandangan ditahan sejenak. Bot hanya melihat ke arah yang ada lantainya, tidak ke laut, dan tidak menoleh ke belakang untuk suara yang sudah lama. Orang yang berlari di sampingnya ia ketahui dari langkahnya.
- Mengisi peluru: bot yang terlihat dari banyak arah pergi dulu ke sudut atau dinding yang hanya punya sedikit jalan masuk, tidak terlihat oleh semua musuh yang ia ketahui, dan tidak melewati mereka. Di sana ia membelakangi dinding dan menghadap jalan masuknya. Tanpa tempat seperti itu ia mengisi sambil terus bergerak, dengan muka ke arah musuh.
- Yang menunggu di balik dinding tidak menatap dinding itu. Ia melihat ke jalan terbuka tempat musuh akan muncul.
- Yang baru tertangkap mata ditatap terus sampai bot tahu siapa itu, juga sambil berjalan.
- Satu rencana pada satu waktu: tujuan lain harus jelas lebih baik (setara 14 m lebih dekat) sebelum bot meninggalkan yang sedang ia kerjakan.
- Jalan terlindung: bot yang cerdik memilih jalan yang jarang terlihat bila tidak lebih dari 35% lebih panjang, dan melihat ke dua sisi sebelum melangkah ke tempat terbuka.
- Bot shotgun yang ditembaki dari jauh mundur satu langkah ke balik benda dan mendekat dari sana, bila bendanya dalam 3,5 m.
- Di jalurnya bot terus maju dan berbalik di ujungnya. Badan berputar paling cepat 6,5 radian per detik.
- Gerak bot sama dengan player: lari, jalan pelan (Shift), jongkok, menyamping 90%, dan percepatan 52. Tidak ada langkah khusus di tanjakan loteng.

### Setiap senjata punya caranya

| Senjata | Cara |
|---|---|
| Sniper | Memilih satu dari 30 tempat berjaga (4 di loteng), membidik lewat scope ke tempat orang biasa keluar dari balik benda, dan menembak siapa pun yang lewat. Setelah menembak ia keluar dari scope dan bergeser ke balik benda selama tuas ditarik. Ia pindah setelah 12 sampai 24 detik, setelah kena tembak, atau setelah posisinya ketahuan |
| Shotgun | Menyusuri dinding dan gudang supaya tidak terlihat dari jauh, dan baru menembak setelah pola pelurunya tepat di badan. Ia menunggu di sudut hanya selama ada tanda musuh dalam 30 m, dan pergi setelah 3,5 sampai 6 detik yang sepi. Ia juga menyerbu lewat jalan sempit, lebih sering bila ada rekan dalam 9 m, dan melempar flash dulu bila punya. Makin cerdik botnya, makin tepat ia memilih waktunya. Di loteng ia menunggu di samping ujung tanjakan. Musuh yang lebih jauh dari 14 m dihadapi dengan Glock |
| Rifle dan SMG | Bertarung di jaraknya, sambil bergerak |
| Pistol | Saat magazen habis dan musuh dalam 24 m, saat sniper didekati, atau saat shotgun tidak menjangkau |
| Pisau | Saat musuh dekat dan membelakangi, atau saat semua peluru habis |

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
- Jumlahnya terbatas, jadi bot memilih waktu dan tidak melempar di setiap sudut.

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

- Waktu reaksi awal: mudah 420 ms, normal 300 ms, sulit 220 ms, expert 180 ms, legend 155 ms, dengan variasi.
- Bidikan bergerak ke sasaran, melewatinya sedikit, lalu dikoreksi.
- Bot memakai model recoil yang sama. Kontrol recoil: mudah 0,25, normal 0,50, sulit 0,75, expert 0,86, legend 0,94.
- Pada jarak jauh bot menembak pendek. Saat panik, bot cenderung menahan pelatuk.
- Tangan bot ikut arah lari sasaran, lalu tertipu sebentar setiap kali arah itu berganti. Itu sebabnya orang yang bergerak ke kiri dan kanan lebih sulit kena.
- Kecerdikan (`wits`): mudah 0,05, normal 0,35, sulit 0,7, expert 0,86, legend 1. Makin tinggi, makin sering bot berhenti dulu untuk menembak, memutar lewat jalur lain, menyerbu orang yang mengisi peluru, dan memeriksa tempat musuh biasa menembak.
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

- Pembidik baru dipakai di atas batas ini: AKM 10 m, MP5 12 m, Glock 8 m, Remington 870 10 m. Batasnya berubah sampai 30% untuk setiap duel. Bot yang bertahan lebih dari 1,3 detik di depan musuh memakainya lebih awal, dan yang sudah membidik tidak menurunkannya. Remington 700 selalu dibidik. Tanpa pembidik, sebaran pelurunya sama dengan milik pemain.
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

Terukur di mesin pengembangan: sekitar 1,85 ms per frame untuk sembilan bot beserta animasinya (sebelum PR 33 1,70 ms, diukur dengan cara yang sama). Laptop acuan belum diukur.

Perangkat acuan hanya memiliki 2 inti CPU. Penglihatan dihitung bergiliran, paling banyak 3 bot per frame. Sasaran waktu untuk seluruh AI adalah di bawah 3 ms per frame.
