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
| 2D2e | Gerak bertarung bot: strafe, mengintip dan menembak, berhenti sekejap saat menembak dari jauh, dan quick shot untuk shotgun dan sniper, mengikuti pangkat. Ditambah tangan yang tidak menembus senjata dan aturan kapan membidik (keputusan 191, 192, 197, 199 sampai 203) | Selesai |
| 2D2f | Bot yang membaca keadaan dan masukan uji main: pembidik sekali tekan, isi ulang di balik benda, tidak menoleh ke laut, shotgun menunggu atau menyerbu menurut tanda, bermain sebagai CT atau T di Training, senjata di ghost mode, sepatu dan pelindung lutut saat jongkok, jangkauan shotgun dan lemparan (keputusan 204 sampai 210 dan 213) | Selesai, menunggu uji main |
| 2D2g | Layar yang lebih mudah dibaca: nama dan lambang rekan, nama di crosshair, pengaturan crosshair, radar yang lengkap, muncul acak di markas, E untuk memasang C4, peluru menembus rekan, shotgun lebih kuat, langkah sendiri lebih terdengar, dan magazen Glock (keputusan 216 sampai 225) | Selesai, menunggu uji main |
| 2D2h | Kecerdasan bot: ghost mode dari mata bot beserta rencananya, jarak deteksi yang sama untuk pemain dan bot (keputusan 226), insting yang dikurangi, isi ulang yang aman dari segala arah, rencana yang tidak berubah tanpa alasan, Q-Q dan tembakan sambil melompat untuk shotgun, trade kill, dan crossfire | Selesai |
| PR 33 | Bot sama dengan player: bug setelah ghost mode, asal peluru, gerak, pose senjata, menembak tanpa menunggu, sniper keluar dari scope saat menarik tuas, ghost mode di Training server utama, dan POV bot dengan tangan player ([rencana](Bot_Plan.md)) | Selesai |
| PR 34 | Otak baru bot, tanpa patroli: tujuan menurut mode, peta dugaan per tim, arah bidikan, ingatan setelah hidup lagi, granat bersama, shotgun yang menyerbu dengan flash, M67, atau smoke, dan bot yang lebih menantang ([rencana](Bot_Plan.md)) | Selesai |
| PR 35 | Mata dan bidikan bot: pandangan menyempit saat scoping, smoke dan flash dengan aturan player, menembak ke dalam smoke, semua jalan keluar musuh, tanpa putaran 360 derajat, dan tes yang tidak bergantung keberuntungan ([rencana](Bot_Plan.md)) | Selesai |
| PR 36 | Bot Unreal dan cara bertarung: FPS awal, tingkat Unreal, sisi terbuka dan spawn, bidikan, duel, jump shot, strafe dan peek, shotgun menyerbu, dan lawan lebih dari satu ([rencana](Bot_Plan.md)) | Sedang dikerjakan |
| PR 37 | Granat, strategi utility, dan kerja sama tim: lemparan yang aman untuk rekan dan dipilih menurut tujuan ([rencana](Bot_Plan.md)) | Setelah PR 36 |
| PR 38 | Bot naik ke benda dan turun dari atas, falling damage, dan kotak tambahan ke atap 39 dan 31 ([rencana](Bot_Plan.md)) | Setelah PR 37 |
| PR 39 | Tampilan dan suara: suara di POV bot, animasi lempar, isi ulang yang terlihat orang lain, kaki di anak tangga, dan contoh suara ([rencana](Bot_Plan.md)) | Setelah PR 38 |
| PR 40 | Posisi memegang pistol dan sisa penghalusan gerakan (2D3): isi ulang, ganti senjata, dan inspect yang berbeda untuk tiap senjata, gerak tangan di tuas sniper, dan beberapa pose Holds (keputusan 193 dan 198) | Setelah PR 39 |
| PR 41 | Team Deathmatch: skor, waktu 8 atau 15 menit, target 60, 120, atau 240 eliminasi, muncul di markas, dan layar hasil | Rencana dijelaskan dan disetujui dulu |
| PR 42 | Bomb Mission 1: ronde, tukar sisi, overtime, ledakan, penjinakan, Defuse Kit, dan komentator ([aturannya](Bomb_Mission.md)) | Rencana dijelaskan dan disetujui dulu |
| PR 43 | Bomb Mission 2: bot bermain misi dengan Kapten dan peran, serta spectate POV rekan tanpa catatan, kotak, dan jalur | Setelah PR 42 |
| R1 | **Rilis Match** | |
| PR 44 | Lobby 1: nickname, lobby, pilih mode, dan pembahasan nama bot yang mirip pemain sungguhan (keputusan 227) | Rencana dijelaskan dan disetujui dulu |
| PR 45 | Lobby 2: Points, pangkat, dan title 1 sampai 3 | Setelah PR 44 |
| PR 46 | Lobby 3: Shop, Inventory, peluru shotgun buckshot atau slug (keputusan 211), dan model senjata baru | Setelah PR 45 |
| R2 | **Rilis Lobby** | |
| PR 47 dan seterusnya | Dunia bot, clan, clan war, title 4 dan 5, dan baret | Rencana dijelaskan dan disetujui dulu |
| R3 | **Rilis Living World** | |
| Terakhir | Aset akhir, karakter yang lebih beragam, suara, dan penyeimbangan | |

Nomor PR masih perkiraan. Sebelum setiap tahap besar (Team Deathmatch, Bomb Mission, Lobby, dan dunia bot), rencananya dijelaskan dulu dan menunggu persetujuan pemilik proyek.

## Setelah versi pertama

Mode Deathmatch dengan titik muncul jauh dari musuh, map kedua, medkit, versi Android.

## Aset berikutnya

| Aset | Kapan |
|---|---|
| Karakter lebih beragam: perempuan, penembak runduk, perwira, dengan rincian kain dan perlengkapan setara gambar acuan pemilik proyek | Tahap terakhir, contoh pertama lebih awal untuk disetujui |
| Model senjata Shop | R2 |
