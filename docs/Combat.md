# Combat: Monsoon Line

Status: draf 0.2, recoil diringankan setelah uji pemilik proyek. Data: `data/items.json`. Model acuan: `data/ballistics.py`.

## 1. Prinsip

**Aturan utama:** saat pemain diam dan crosshair tepat di target, tembakan pertama harus kena, dengan atau tanpa membidik. Pengecualiannya sniper dan marksman rifle, yang perlu membidik.

**Pembidik:** klik kanan sekali untuk membidik, klik lagi untuk melepasnya. Mengisi peluru, berganti senjata, tumbang, dan membuka menu menurunkan pembidik, lalu tombolnya harus ditekan lagi. Pisau dan granat tetap memakai klik kanan seperti biasa.

Tembakan berikutnya tidak otomatis kena. Arah peluru ditentukan oleh dua hal terpisah:

| | Recoil | Spread |
|---|---|---|
| Artinya | Bidikan naik dan bergoyang | Peluru menyebar acak di dalam kerucut |
| Penyebab | Setiap tembakan | Bergerak, melompat, tidak membidik, menembak lama |
| Cara mengatasi | Tarik mouse berlawanan arah | Diam, jongkok, membidik, tembak pendek |
| Bisa dipelajari | Ya, jalurnya tetap untuk setiap senjata | Tidak, hanya bisa dikurangi |

## 2. Urutan satu tembakan

1. Hitung kerucut: dasar senjata, gerakan, dan panas dari tembakan beruntun.
2. Pilih arah acak di dalam kerucut, dimulai dari arah kamera saat itu.
3. Peluru mengenai benda pertama di jalurnya (hitscan). Pada map 60 meter, waktu tempuh peluru tidak terasa.
4. Kurangi kerusakan berdasarkan jarak. Kepala mendapat pengali.
5. Kamera naik mengikuti jalur recoil, dengan variasi 18% agar tidak terasa seperti mesin.
6. Panas bertambah, sehingga peluru berikutnya lebih menyebar.
7. Bidikan dan kerucut mulai kembali 0,2 detik setelah tembakan terakhir. Senjata lambat seperti Remington 700 sudah stabil saat peluru berikutnya siap.

## 3. Yang terlihat dan terdengar

- Senjata terdorong ke belakang, moncong terangkat, lalu kembali. Senapan runduk paling berat.
- Kilat moncong, selongsong keluar, debu di dinding, dan percikan pada logam.
- Crosshair melebar sesuai kerucut sebenarnya, jadi pemain dapat membaca ketepatannya.
- Gerak visual senjata terpisah dari arah peluru. Efek boleh ramai, tetapi peluru selalu mengikuti model.

- Bekas peluru mengikuti bahan: batu, bata, kayu, logam, kaca, kain. Tembakan ketiga yang berdekatan pada tembok membuka retakan besar.
- Darah menyemprot searah peluru. Noda di dinding memanjang bila pelurunya miring, sebagian menetes ke bawah, dan genangan basah melebar pelan di bawah tubuh. Dapat dimatikan di menu.
- Kaca jendela retak menjadi belahan runcing dari titik tembak. Tembakan pertama menjatuhkan bagian tengah, tembakan kedua di dekatnya meruntuhkan sebagian besar sisanya. Bilah besar dan serpihan jatuh ke lantai dengan suara rekaman kaca asli.
- Yang tumbang jatuh dengan simulasi fisika: arah, tempat kena, dan tenaga peluru menentukan jatuhnya. Senjatanya terlepas dan bisa diambil.
- Tubuh dan helm di lantai tetap menahan peluru: tubuh tersentak dan berdarah, helm terpental. Pisau dan ledakan juga menggerakkannya. Ini tidak dihitung sebagai kena.

### Isi ulang

| Senjata | Urutan | Peluru bertambah saat |
|---|---|---|
| AKM, MP5, Glock 17 | Lepas magazen, pasang yang baru, tarik kokang | Magazen baru terpasang, 60% dari waktu isi ulang |
| Remington 700 | Lepas magazen, pasang yang baru, gerakkan bolt | Sama. Bolt juga bergerak setelah setiap tembakan: 0,10 detik setelah menembak mata keluar dari scope, tangan menarik bolt, dan pada 1,06 detik kembali ke scope dengan sendirinya. Batal bila scope dimatikan atau senjata diganti |
| Remington 870 | Peluru dimasukkan satu per satu, lalu dipompa | Setiap peluru masuk. Boleh menembak sebelum penuh |

Mengganti senjata membatalkan isi ulang. Magazen yang kosong diisi ulang sendiri setelah 0,3 detik, selama masih ada cadangan.

### Peluru dan slot

| Tombol | Slot | Isi |
|---|---|---|
| 1 | Senjata utama | AKM 30/90, MP5 30/90, Remington 870 6/24, Remington 700 5/25 |
| 2 | Senjata kedua | Glock 17 12/24 |
| 3 | Pisau | KA-BAR, lihat tabel Pisau |
| 4 | Granat | M67, satu tiap hidup |
| 5 | Utility | M18 smoke, M84 flash, atau decoy, satu tiap hidup |
| 6 | C4 | Satu. Di training dan di mode Bomb |

T membuka inventory dan Enter mengonfirmasi pilihan. Menutup tanpa Enter membatalkannya. Pilihan berlaku langsung di training, pada ronde berikutnya di Bomb, dan pada hidup berikutnya di mode lain.

### Kepala dan helm

- Peluru yang mengenai kepala tanpa helm langsung menumbangkan, dari jarak berapa pun.
- Helm punya peluang menahan peluru pertama: rifle 35%, SMG 50%, pistol 50%, shotgun 60%, sniper 0%.
- Saat helm menahan, target hanya menerima separuh kerusakan badan. Penembak mendengar benturan tumpul, dan hanya pemakai helm yang mendengar dengingnya.
- Helm selalu copot setelah terkena, jadi peluru kedua ke kepala pasti menumbangkan.
- Butir shotgun ke kepala memakai pengali biasa, bukan langsung menumbangkan.

### Pisau

| Tombol | Dari depan | Dari belakang |
|---|---|---|
| Klik kiri, tebasan | 25 | 40 |
| Klik kanan, tusukan lalu jeda 1 detik | 75 | 100 |

Kepala tanpa helm selalu menumbangkan, dengan kedua tombol. Bila kepalanya berhelm, HP tidak berkurang sama sekali: tebasan pertama menggores helm, tebasan kedua melepasnya, dan tusukan langsung melepasnya.

Pisau meninggalkan goresan pada batu, bata, kayu, besi, kaca, dan kain, bukan lubang peluru, dan setiap bahan punya suaranya sendiri. Tusukan ke kaca memecahkannya. Luka di tubuh tetap di tempatnya selama karakter bergerak sampai hidup kembali.

Angka pisau Shop berbeda dan ada di `data/build_items.py`.

### Mengambil senjata

Arahkan crosshair ke senjata di lantai dalam jarak 2,6 m sampai muncul "[E] Pick up", lalu tekan E. Bila slotnya terisi, senjata lama ditaruh sebagai gantinya bersama sisa pelurunya. Berjalan di atas senjata tidak mengambilnya. Senjata di lantai hilang setelah 45 detik.

### Sniper menembus

| Sniper | Orang pertama | Orang kedua | Orang ketiga |
|---|---|---|---|
| Remington 700, SV-98, SSG 3000 | 100% | 70% | Tidak kena |
| AX308, CheyTac M200 | 100% | 100% | 100% |

Dinding tetap menghentikan peluru. Senjata lain berhenti pada musuh pertama, tetapi menembus rekan (lihat Mengenai teman). Angkanya ada pada `pierce` dan `pierce_most` di `data/build_items.py`.

### Kaca jendela

Mata melihat menembus kaca, jadi teman dan bot juga bisa melihat lewat jendela. Peluru memecahkan kaca dan tetap terbang dengan kerusakan penuh. Granat dan senjata yang dilempar memecahkan kaca, lalu melambat. Ledakan memecahkan jendela di sekitarnya sampai 6,5 m, selama tidak terhalang tembok. Retakan berhenti di bingkai: setiap kaca kecil pecah sendiri.

Bagian depan Loft dan Yard bisa saling menembak lewat jendela gudang.

### Lampu

Peluru yang mengenai bohlam atau tudungnya memecahkan bohlam. Cahayanya di dinding dan lantai ikut hilang. Ledakan dalam 5 m juga memadamkannya. Lampu menyala lagi pada ronde baru, atau setelah 60 detik di training.

### Saat pemain tumbang

- Kamera keluar dari kepala, ke belakang atas tubuh pemain, dan tidak pernah masuk ke tembok. Kamera tidak menoleh ke pembunuh, supaya posisinya tidak bocor.
- Tubuh jatuh dengan simulasi yang sama seperti karakter lain. Arah dan dorongannya mengikuti senjata: peluru mendorong searah tembakan, headshot menyentak kepala, granat melempar, pisau merobohkan.
- Panel menampilkan pembunuh, senjata, headshot, dan semua kerusakan yang diterima pada hidup itu per orang dan senjata.
- Hidup lagi setelah 5 detik. T membuka inventory selama menunggu. Hanya pilihan yang dikonfirmasi yang dipakai, dan inventory yang masih terbuka ditutup sendiri.

### Tepi map

Tepi map menahan karakter, tubuh, dan helm. Peluru, granat, utility, dan senjata yang dibuang menembusnya, lalu jatuh ke laut dengan cipratan. Yang sudah tenggelam hilang, dan granatnya tidak meledak.

### Mengenai teman

Teman tersentak, dengan debu dan percikan kecil. Tidak ada darah dan HP tidak berkurang. Peluru rifle, SMG, shotgun, dan pistol terus melaju menembusnya dengan tenaga penuh. Peluru sniper kehilangan tenaga menurut tabel Sniper menembus.

### Shotgun

Sembilan butir, masing-masing 15.

| Jarak | Kerusakan rata-rata ke dada, dibidik | Langsung tumbang | Tanpa bidik | Langsung tumbang |
|---|---|---|---|---|
| 3 m | 135 | 100% | 135 | 100% |
| 5 m | 135 | 100% | 134 | 100% |
| 6 m | 135 | 100% | 119 | 92% |
| 8 m | 110 | 78% | 88 | 33% |
| 10 m | 86 | 30% | 67 | 8% |
| 12 m | 62 | 3% | 48 | 0% |
| 15 m | 39 | 0% | 29 | 0% |
| 18 m | 25 | 0% | 19 | 0% |
| 25 m | 7 | 0% | 6 | 0% |

### C4

- Tombol 6 mengambilnya. Tahan tombol tembak selama 3,2 detik di lokasi A atau B. Pemain berlutut dan menunduk, dan tidak bisa berjalan. Yang membatalkannya hanya melepas tombol atau tumbang. Terkena tembakan tidak membatalkannya.
- Lokasi A di lorong rak gudang barat, lokasi B di dermaga tengah (kotak E9) dengan dua pasang peti rendah. Hurufnya dicat di lantai dan tertulis di minimap. Huruf dan panah semprotan di 10 tempat menunjukkan arahnya.
- Tombolnya bertulisan 1 2 3, 4 5 6, 7 8 9, dan * 0 #, dihitung dari baris yang paling jauh dari pemain.
- Kodenya empat angka acak. Telunjuk menekan tombol angka itu, dan angkanya muncul satu per satu di layar C4. Kode yang sama tetap menyala di C4 yang terpasang.
- Bunyi tombolnya terdengar oleh bot dalam 12 m.
- Di training tidak ada hitung mundur, ledakan, atau penjinakan. C4 yang terpasang berkedip dan berbunyi pelan, dan bisa diambil lagi dengan E. Hanya ada satu: selama masih terpasang, kehidupan baru tidak membawa yang kedua.
- Di lokasi bom muncul "[E] Plant Bomb". Menahan E mengeluarkan C4 dan memasangnya, melepasnya membatalkan. Bila crosshair tepat di senjata yang tergeletak, E mengambil senjata itu.
- G menjatuhkannya, E mengambilnya. C4 yang jatuh tidak pernah hilang dan terlihat di minimap. Kalau pembawanya tumbang, C4 tertinggal di situ. Bot tidak mengambilnya. Yang jatuh ke laut kembali ke tas.
- Di Fighters, tombol Plant C4 memperlihatkan seluruh tubuh yang memasangnya.
- Aturan lengkap modenya ada di [Bomb_Mission.md](Bomb_Mission.md).

### Granat

- Tahan tombol tembak untuk bersiap, lepas untuk melempar jauh. Tombol bidik melempar pelan dari bawah. Dilempar lurus ke depan, M67 meledak sekitar 17 m dari pelempar, dan 7 m dengan tombol bidik.
- M67: meledak 1,8 detik setelah lepas dari tangan, 140 di pusat, turun sampai nol di 5 m. Dinding melindungi. Pelempar ikut terluka. Teman tidak kehilangan HP, tetapi terguncang sampai sekitar 14 m. Flashbang, smoke, dan decoy memengaruhi teman sama seperti lawan. Layar berguncang sampai sekitar 22 m, makin dekat makin kuat, lalu mereda dalam satu detik.
- Granat dan utility memantul saat mengenai tubuh siapa pun dan tidak berhenti di atas kepala.
- M18: asap 14 detik dengan radius 5 m, menutup pandangan pemain dan bot.
- M84: layar putih sesuai jarak dan arah pandang. Pemain yang terkena hanya melihat layar putih. Dari luar, karakter yang terkena terlihat menutup mata dengan lengan, berhenti, dan menunduk.
- Decoy: meniru suara senjata utama selama 12 detik.

### Kecepatan

Sama untuk pemain dan bot. Angkanya ada di `data/build_items.py` (blok `move`), lalu dikalikan `move_speed` dari senjata di tangan.

| Gerak | Meter per detik |
|---|---|
| Berlari | 4,8 |
| Pelan (Shift) | 2,4 |
| Jongkok | 2,0 |
| Menyamping | 90% dari maju. Mundur tetap 100% |
| Membidik | 62% |

### Langkah kaki

Mendengar langkah adalah cara utama menebak posisi lawan. Tidak ada penunjuk arah di layar.

| Hal | Aturan |
|---|---|
| Berlari (di atas 3,25 m/detik) | Satu langkah tiap 2,05 m, terdengar sampai 36 m |
| Berjalan pelan, jongkok, atau membidik | Kerasnya 22% dari berlari. Berlaku juga untuk bot |
| Terhalang dinding | Lebih pelan 6 dB |
| Lantai | Kayu dan batu berbeda bunyinya |
| Arah | Terdengar di telinga kiri atau kanan. Sebaiknya memakai headset |

Bot memakai sinyal langkah yang sama, dengan lokasi perkiraan seperti di `docs/AI_Behavior.md`.

## 4. Hasil uji model

| Situasi | Peluru kena |
|---|---|
| AKM 25 m, diam, tanpa membidik, tembakan pertama | 100% |
| AKM 25 m, diam, tanpa membidik, 5 peluru | 81% |
| AKM 25 m, diam, membidik, 5 peluru | 89% |
| AKM 25 m, 20 peluru tanpa menahan recoil | 25% |
| AKM 25 m, 20 peluru dengan recoil ditahan | 100% |
| AKM 25 m sambil berjalan | 59% |
| AKM 25 m sambil berlari | 32% |
| AKM 25 m sambil melompat | 12% |
| AKM 45 m, ditembak satu per satu | 100% |
| AKM 45 m, 20 peluru tanpa menahan recoil | 15% |
| MP5 15 m sambil berlari | 97% |
| Remington 700 45 m memakai teropong | 100% |
| Remington 700 25 m tanpa teropong | 10% |

Target uji setinggi 1,8 meter dan tidak bergerak. Bidikan awal selalu tepat di dada, jadi hasil pemain sungguhan akan lebih rendah.

## 5. Karakter tiap jenis

| Jenis | Kuat | Lemah |
|---|---|---|
| Rifle | Serbaguna sampai 45 m | Buruk sambil berlari |
| LMG | Magazen sangat besar | Berat, isi ulang lama |
| SMG | Akurat sambil bergerak | Kerusakan turun setelah 10 m |
| Shotgun | Satu tembakan sampai 8 m, dua tembakan sampai 12 m | Lemah dari 18 m, hampir tidak berguna dari 25 m |
| Marksman rifle | Tembakan berulang jarak jauh | Lambat dari dekat |
| Sniper | Tepat di semua jarak | Harus membidik, jeda antartembakan lama |
| Pistol | Cepat diambil | Magazen kecil |

## 6. Bot

Bot memakai fungsi tembakan yang sama. Mereka mengalami recoil, menahannya sesuai kemampuan, dan ikut meleset. Rinciannya di AI_Behavior.md.

## 7. Suara

### Radio karakter

Bahasa Inggris, hanya terdengar oleh tim sendiri, dan tertulis di bawah radar. Setiap karakter punya suara sendiri (`voice` di `game/core/people.gd`). Karakter perempuan mendapat suara perempuan.

| Kejadian | Ucapan |
|---|---|
| M67 | "Grenade out!", "Fire in the hole!" |
| Flashbang | "Throwing flashbang!", "Flashbang out!" |
| Smoke | "Throwing smoke!", "Smoke grenade out!" |
| Decoy | "Throwing decoy!", "Decoy grenade out!" |
| Kill | "Enemy down!", "Enemy has fallen!", "Target down!" |
| Terluka parah (42 HP ke bawah) dan tidak ada rekan dalam 6 m | "Help at the Pier!", Yard, Warehouse, Loft, CT Base, atau T Base |
| Menjawab panggilan | "On my way!", "Hold on, coming!" |
| Mengisi peluru | "Reloading!", "Cover me, reloading!" |
| Awal ronde Bomb | "Go go go!" (suaranya sudah ada, dipakai saat mode Bomb dibuat) |

Teriakan saat kena dan saat tumbang terdengar oleh siapa pun di dekatnya.

### Komentator

Perempuan, tegas seperti militer, dan hanya untuk kill pemain. "Beruntun" berarti tanpa mati, tanpa batas waktu. Yang paling langka diucapkan, sisanya hanya tertulis. Urutannya dari yang paling langka (`game/core/praise.gd`):

| Ucapan | Syarat |
|---|---|
| "Monsoon!" | 10 kill beruntun |
| "Unstoppable!" | 7 kill beruntun |
| "Mass Kill!" | Satu granat menewaskan lebih dari satu orang |
| "Piercing Shot!" | Satu peluru sniper menewaskan lebih dari satu orang |
| "Chain Stopper!" | Menewaskan musuh yang sudah lebih dari 3 kill beruntun |
| "Chain Slugger!" | Kill pisau beruntun, mulai yang kedua |
| "First Blood!" | Kill pertama di pertandingan |
| "Revenge!" | Membalas orang yang terakhir membunuh pemain |
| "Long Shot!" | Dari 34 m ke atas |
| "Last Round!" | Dengan peluru terakhir di magazen |
| "Chain Headshot!", "Headshot!" | Kill kepala beruntun, dan satu kill kepala |
| "Chain Killer!" | Kill beruntun keempat dan seterusnya |
| "Triple Kill!", "Double Kill!" | Kill beruntun ketiga dan kedua |

Di luar kill, ada satu ucapan lagi: "Helmet Protection!", saat helm pemain menahan peluru yang seharusnya menumbangkannya. Pemain mendengar pelat baja dipukul peluru, lalu telinganya berdenging sebentar.

### Peluru yang mengenai musuh

Penembak mendengar pelurunya masuk ke badan (tumpul, dengan tepukan kain) atau ke kepala (pendek, keras, dan lebih tajam). Helm yang menahan peluru tetap berbunyi baja. Suaranya sama keras pada jarak berapa pun, dan bunyinya 0,045 detik setelah tembakan, saat suara tembakan sendiri sudah turun. Satu tembakan hanya berbunyi sekali, juga untuk shotgun. Orang lain mendengar suara benturan biasa dari tempat kejadian.

### Keras suara

Angkanya ada di `game/core/sound_bank.gd`. Tembakan paling menonjol, lalu komentator, lalu radio, lalu teriakan. Rekaman tembakan diperkuat oleh `tools/audio/master_shots.py`. Volume suara orang dan komentator bisa diatur di menu.
