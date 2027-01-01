# Roadmap: Monsoon Line

| Tahap | Isi | Status |
|---|---|---|
| 0 | Dokumen, data, desain awal | Selesai |
| 1 | Uji performa: 10 karakter dan map di laptop acuan | Selesai, 60 fps di semua pengaturan |
| 2 | Gerak, senjata, recoil di Godot | Selesai |
| 2A | Senjata dan efek: Glock dua tangan, tuas dan scope sniper, pisau, helm, tembus, flash, guncangan, pantulan | Selesai |
| 2B | Tampilan layar: minimap, waktu dan skor, info kill, panel HP dan peluru, papan skor Tab, arah tembakan, panel training | Selesai |
| 2C | Bangunan: jendela dengan bukaan asli dan kaca tembus pandang, pintu, lampu dengan dudukan. Tampilan saat tumbang | Selesai |
| 2C+ | Perbaikan uji main kedelapan: fps Ultra, tidak tersangkut, karakter tidak menembus benda, serpihan kaca, lampu bisa ditembak, efek ke rekan, link uji coba, layar penuh | Selesai |
| 2D1 | Karakter: latar cerita dan nama, dua karakter dibuat ulang per bagian, kacamata tempur serba hitam (lensa dan rangka) untuk karakter CT, ban pangkat di lengan kanan, model viewer, mata yang hidup, lambang kedua kesatuan | Selesai |
| 2D1+ | Perbaikan uji main kesepuluh: fps Ultra, batas fps, bagian karakter yang mengawang, reaksi granat, bot memutari pemain, Exit Game, ghost mode, pilihan karakter, versi trial terpisah dari versi utama | Selesai |
| 2D1++ | Dua karakter awal dipertajam dan diberi nama, bagian Body di Fighters, pilihan senjata di Fighters, inspect dengan Alt | Selesai |
| 2D1+++ | Lengan dan senjata di tangan diringankan, dan pegangan di Fighters diperbaiki | Selesai, menunggu Graphics check di laptop acuan |
| 2D1a | Gerak dan efek: kecepatan bot dan pemain sama, menyamping 90%, langkah menyamping, kilat laras, bekas peluru, arah darah, rumah derek di minimap, genggaman pistol, isi ulang shotgun, dan ban pangkat | Selesai |
| 2D1b | Tata letak baru Spice Depot menurut denah (keputusan 124) | Selesai, menunggu uji main |
| 2D1c | File unduhan dipecah dalam potongan 8 MB yang bisa dilanjutkan (keputusan 140). Batas 100 MB per file tidak lagi berlaku. Paket per karakter, supaya unduhan pertama lebih kecil, bisa menyusul jika diperlukan | Selesai, menunggu uji main |
| 2D2a | Training: bot yang melihat, mendengar, menembak, mengisi peluru, melempar, berlindung, dan bergerak saat buta, dengan animasi seluruh tubuh | Selesai |
| 2D2a+ | Masukan uji main bot: kebal 1 detik yang berkedip, sniper, pistol, pisau, memungut senjata, menghindari flash sambil bergerak, mendengar isi ulang pemain, tingkat Expert, jumlah bot | Selesai |
| 2D2v | Suara: radio karakter dan komentator (keputusan 154, 155, 157), tembakan lebih tegas, tanda X di radar, kebal 1,5 detik | Selesai |
| 2D2L | Bot tingkat Legend dan taktik baru (keputusan 161 dan 162), termasuk bot di loteng, serta sepuluh masukan suara (keputusan 163 sampai 167) | Selesai |
| 2D2b | Training: pasang C4 di lokasi A dan B tanpa hitung mundur dan tanpa penjinakan, radio Luo dan Wei masuk ke kantongnya, bot memakai smoke dan decoy, bot memegang seluruh map, dan jangkauan shotgun ditambah | Selesai, menunggu uji main |
| 2D2b+ | C4 disempurnakan: B di E9, tanda arah A dan B, tulisan tombol, animasi memasang yang halus untuk pemain dan orang lain, C4 bisa dijatuhkan, dan suara peluru yang mengenai musuh | Selesai, menunggu uji main |
| 2D2c | Perapian kode tanpa perubahan yang terlihat: aturan pertandingan dipisah dari `practice.gd` supaya bisa dipakai Team Deathmatch, otak bot (`bot.gd`), senjata (`weapons.gd`), dan efek (`effects.gd`) dipecah per tugas, tes berulang disatukan, dan beban per frame diukur sebelum dan sesudahnya | Selesai |
| 2D2d | Scoping bot: pose membidik per senjata, gerak masuk dan keluar bidikan, keadaan santai, siaga, dan membidik, serta tombol Aim di Fighters. Gambaran posenya disetujui dulu (keputusan 190, 194 sampai 196) | Selesai |
| 2D2e | Gerak bertarung bot: strafe, mengintip dan menembak, berhenti sekejap saat menembak dari jauh, dan quick shot untuk shotgun dan sniper, mengikuti pangkat Ditambah tangan yang tidak menembus senjata dan aturan kapan membidik (keputusan 191, 192, 197, 199 sampai 203) | Selesai, menunggu merge |
| 2D2f | Bot yang membaca keadaan dan masukan uji main: pembidik sekali tekan, isi ulang di balik benda, tidak menoleh ke laut, shotgun menunggu atau menyerbu menurut tanda, bermain sebagai CT atau T di Training, senjata di ghost mode, sepatu dan pelindung lutut saat jongkok, jangkauan shotgun dan lemparan (keputusan 204 sampai 210 dan 213) | Selesai, menunggu uji main |
| 2D2g | Layar yang lebih mudah dibaca: nama dan lambang rekan, nama di crosshair, pengaturan crosshair, radar yang lengkap, muncul acak di markas, E untuk memasang C4, peluru menembus rekan, shotgun lebih kuat, langkah sendiri lebih terdengar, dan magazen Glock (keputusan 216 sampai 225) | Selesai, menunggu uji main |
| 2D2h | Kecerdasan bot: ghost mode dari mata bot beserta rencananya, jarak deteksi yang sama untuk pemain dan bot (keputusan 226), insting yang dikurangi, isi ulang yang aman dari segala arah, rencana yang tidak berubah tanpa alasan, Q-Q dan tembakan sambil melompat untuk shotgun, trade kill, dan crossfire | Selesai, menunggu uji main |
| 2D3 | Sesi menghaluskan gerakan. PR pertama: animasi lempar baru (klik kiri dan kanan), isi ulang kelima senjata yang terlihat pemain lain, kaki yang menapak di anak tangga, serta contoh suara "Fire in the Hole!" dan Remington yang lebih tegas untuk dipilih. Lalu: isi ulang, inspect yang berbeda untuk tiap senjata, ganti senjata, dan gerakan tangan lain yang masih patah. Beberapa pose Holds disesuaikan (keputusan 193 dan 198) | Berikutnya |
| 3 | Aturan Team Deathmatch: skor, waktu, muncul di markas, pilihan 60/120/240 eliminasi dan 8/15 menit, hasil | Setelah 2D3 |
| 4 | Bomb Mission: ronde, ledakan, penjinakan, Defuse Kit, komentator, serta Kapten dan peran bot ([aturannya](Bomb_Mission.md)) | Setelah 3 |
| R1 | **Rilis Match** | |
| 5 | Nickname, lobby, Points, Shop, pangkat, title 1 sampai 3, dan peluru shotgun buckshot atau slug di Inventory lobby (keputusan 211), dan nama bot yang mirip pemain sungguhan (keputusan 227) | |
| R2 | **Rilis Lobby** | |
| 6 | Dunia bot, clan, clan war, title 4 dan 5, baret | |
| R3 | **Rilis Living World** | |
| 7 | Aset akhir, suara, penyeimbangan | |

## Setelah versi pertama

Mode Deathmatch dengan titik muncul jauh dari musuh, map kedua, medkit, versi Android.

## Aset berikutnya

| Aset | Kapan |
|---|---|
| Karakter lebih beragam: perempuan, penembak runduk, perwira, dengan rincian kain dan perlengkapan setara gambar acuan pemilik proyek | Tahap 7, contoh pertama lebih awal untuk disetujui |
| Model senjata Shop | R2 |
