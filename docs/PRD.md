# PRD: Monsoon Line (nama kerja)

Status: 0.5. Arah umum disetujui 25 Desember 2026
Tanggal: 25 Desember 2026

## 1. Ringkasan

Monsoon Line adalah FPS taktis offline untuk PC. Pemain bertarung bersama dan melawan bot dalam pertandingan singkat. Daya tarik utamanya adalah bot yang tampak berpikir: melihat, mendengar, mengingat, berkomunikasi, dan bisa salah.

Game ini orisinal. Genre dan rasa mainnya sejalan dengan FPS taktis arcade era 2000-an, tetapi nama, map, karakter, senjata, antarmuka, suara, dan musiknya dibuat sendiri. Tangkapan layar game lain hanya dipakai untuk mendaftar fungsi yang dibutuhkan, bukan untuk meniru tata letak atau grafiknya.

Semua teks di dalam game memakai bahasa Inggris. Dokumen proyek memakai bahasa Indonesia.

## 2. Pengguna dan tujuan

- Pengguna: pemilik proyek, dapat dibuka publik lewat alamat web, tidak diperjualbelikan.
- Tujuan pengalaman: pertandingan cepat, tembakan responsif, dan lawan yang tidak terasa seperti sasaran diam.
- Tujuan proyek: satu irisan kecil yang selesai dan layak dimainkan sebelum menambah konten.

## 3. Rasa main yang dituju

| Unsur | Arah |
|---|---|
| Tempo | Cepat, kontak pertama kurang dari 15 detik setelah muncul |
| Gerak | Jalan, lari, jongkok, lompat |
| Tembakan | Hitscan, recoil yang dapat dipelajari, peluru menyebar saat bergerak. Rincian di Combat.md |
| Daya tahan | Rendah. Headshot langsung menumbangkan, kecuali ditahan helm |
| Muncul kembali | Jeda 5 detik dengan tampilan tubuh yang jatuh, lalu kebal 1,5 detik penuh dengan badan tembus pandang yang berkedip, juga kalau menembak. Titik muncul di markas sendiri |
| Umpan balik | Penanda kena, suara kena, daftar eliminasi, skor tim |

## 4. Scope versi pertama (MVP)

### Termasuk

- Platform: PWA. Dibuka di Chrome atau Edge pada PC, dapat dipasang seperti aplikasi, keyboard dan mouse, dan berjalan offline setelah pembukaan pertama.
- Mode: Team Deathmatch 5 lawan 5 (1 pemain dan 9 bot).
- Akhir pertandingan: 60, 120, atau 240 eliminasi tim, atau 8 atau 15 menit, mana yang lebih dahulu. Dipilih di pra-pertandingan, bawaannya 60 dan 8 menit.
- Map: Spice Depot (bagian 5).
- Senjata utama: AKM (rifle), MP5 (SMG), Remington 870 (shotgun), Remington 700 (sniper).
- Perlengkapan: pistol Glock 17, KA-BAR, granat M67, smoke M18, flashbang M84, dan decoy.
- Tim: Terrorist (kelompok Ember) dan Counter-Terrorist (satuan Reef).
- Tiga tingkat kesulitan bot.
- Layar muat, pengisian nickname, lobby, HUD, papan skor, dan layar hasil.
- Points, Shop, dan Inventory permanen.
- Dunia bot persisten, clan, dan clan war.

Scope ini besar, jadi dibagi menjadi tiga rilis yang masing-masing harus bisa dimainkan:

| Rilis | Isi |
|---|---|
| R1: Match | Satu pertandingan utuh dengan bot di Spice Depot |
| R2: Lobby | Nickname, lobby, Points, Shop, Inventory, penyimpanan, pangkat, title 1 sampai 3, item tingkat 1 dan 2 |
| R3: Living World | Bot persisten, clan, clan war, title 4 dan 5, baret, Eye of the Storm, item tingkat 3 dan 4 |

### Tidak termasuk

- Multiplayer daring, akun internet, atau pembelian dengan uang sungguhan.
- Map kedua, kendaraan, dan versi Android.
- Mode Deathmatch (semua melawan semua). Titik munculnya nanti jauh dari musuh. Dikerjakan setelah R1.
- Mode Bomb Mission belum masuk R1. C4 sudah bisa dipasang di training, dan modenya dikerjakan langsung setelah Team Deathmatch, sebelum lobby (keputusan 186). Aturannya di [Bomb_Mission.md](Bomb_Mission.md).
- Nama, map, model, tekstur, suara, atau antarmuka dari game lain.

Ide di luar daftar ini masuk Roadmap.md, bukan langsung dikerjakan.

## 5. Map: Spice Depot

Kompleks gudang rempah tua di pelabuhan kepulauan fiktif, saat senja setelah hujan.

- Gaya visual: realistis dan tajam, mengikuti Design.md.
- Tiga jalur: lorong gudang (jarak dekat), halaman bongkar muat (jarak menengah), dan dermaga (jarak jauh).
- Dua penghubung antarjalur agar pemain dapat memutar.
- Satu loteng dengan pandangan luas, tetapi memiliki dua pintu masuk agar tidak menjadi posisi yang terlalu kuat.
- Tidak ada garis pandang langsung antara kedua titik muncul.
- Identitas visual: bata lembap, kayu tua, karung rempah, terpal kuning kunyit, dan lampu hangat.

## 6. Perilaku bot

| Kemampuan | Perilaku yang harus terlihat |
|---|---|
| Penglihatan | Memakai sudut pandang dan garis pandang, tidak menembus dinding |
| Pendengaran | Memeriksa sumber langkah atau tembakan dengan perkiraan lokasi |
| Ingatan | Mencari di lokasi terakhir musuh, lalu menyerah setelah beberapa waktu |
| Kerja sama | Berbagi posisi musuh, melindungi rekan, menghindari jalur yang penuh |
| Kepribadian | Penyerbu, pengepung, penjaga, dan pendukung |
| Ketidaksempurnaan | Waktu reaksi, bidikan meleset, ragu, dan panik saat ditekan |

Aturan keadilan: bot tidak boleh memakai informasi yang tidak ia lihat, dengar, atau terima dari rekan. Kesulitan mengubah reaksi, akurasi, dan koordinasi, bukan kesehatan atau kerusakan.

## 7. Bot sebagai pemain

Setiap bot adalah penghuni tetap dunia game, bukan lawan acak yang hilang setelah pertandingan.

- Data tetap: nickname, pangkat, title, kepribadian, senjata favorit, keahlian, statistik, clan, dan hubungan dengan pemain.
- Kegiatan: bermain, naik pangkat, membuka title, memperoleh Points, membeli item, beristirahat, serta pindah clan.
- Status di lobby: Online, In Match, atau Offline, mengikuti kebiasaan masing-masing bot.
- Ingatan antarpertandingan: misalnya jalur yang sering dipakai pemain atau siapa yang sering mengalahkannya.
- Percakapan: kalimat pendek dari templat sesuai kepribadian dan kejadian. Tidak memakai layanan AI daring.
- Jumlah awal: 60 bot. Struktur data harus mendukung penambahan bot dan karakter tanpa mengubah kode. Pertandingan yang tidak dilihat pemain dihitung dari peluang, tidak disimulasikan dalam 3D.

## 8. Points, Shop, dan Inventory

- Points diperoleh dari pertandingan, bonus kemenangan, dan clan war.
- Item dibeli sekali dan menjadi milik permanen. Tidak ada sewa atau masa berlaku.
- Semua senjata basic (tingkat 1) dimiliki sejak awal. Shop menjual senjata tingkat 2 sampai 4 yang beragam.
- Bot membeli dari Shop yang sama dengan aturan harga yang sama.
- Senjata awal paling lemah. Tingkat 2 sampai 4 lebih kuat dan memerlukan pangkat. Harga dan item ada di Economy.md.

- Senjata dari title diberikan gratis dan tidak dijual di Shop.
- Pangkat, EXP, title, dan baret mengikuti Progression.md. Pangkat menggantikan sistem level.

## 9. Clan dan clan war

- Awal dunia berisi 6 clan bot, masing-masing 8 sampai 10 anggota.
- Pemain dapat melamar ke clan atau membuat clan sendiri dengan Points.
- Clan menilai lamaran dari pangkat, statistik, dan kecocokan gaya bermain. Lamaran bisa ditolak.
- Pemilik clan dapat mengundang bot. Bot boleh menerima atau menolak.
- Clan war: Team Deathmatch 5 lawan 5 antarclan, dengan klasemen per musim.
- Hasil clan war memengaruhi peringkat, Points, dan keinginan anggota untuk bertahan.

## 10. Layar yang dibutuhkan

1. Splash dan loading screen
2. Create Nickname (hanya saat pertama kali)
3. Pilih channel, lalu Lobby berisi daftar room
4. Play dan ruang tunggu pertandingan
5. Inventory
6. Shop
7. Clan dan Clan War
8. Profile: Ranks, Titles, dan Berets
9. Settings
10. HUD, scoreboard, dan Match Result

Nickname: 3 sampai 16 karakter, huruf, angka, dan garis bawah, serta tidak boleh sama dengan nickname bot.

## 11. Batas teknis

Perangkat acuan, dibaca dari tangkapan layar Task Manager:

- CPU AMD Ryzen 3 3250U, 2 inti dan 4 thread.
- GPU terintegrasi Radeon bawaan prosesor (Vega 3).
- RAM terpasang 12 GB, dapat dipakai Windows 9,9 GB.
- Penyimpanan SSD.
- Suhu GPU terbaca 86 °C saat beban GPU 0% dan CPU 10%. Batas operasi prosesor ini 95 °C.

Keputusan awal:

- Engine: Godot 4.8, bahasa GDScript.
- Renderer: Compatibility, karena versi web Godot hanya mendukung renderer ini.
- Pencahayaan: dipanggang (baked), bukan dihitung penuh saat bermain.
- Keputusan bot dihitung bergiliran. Dunia clan diperbarui di lobby, bukan saat pertandingan berjalan.
- Blender 5.1 atau lebih baru, dengan server MCP resmi. Tidak dibuka bersamaan dengan Godot untuk pekerjaan berat.

Target berikut adalah sasaran awal, bukan hasil pengukuran:

| Ukuran | Target |
|---|---|
| Resolusi | 1280 x 720. UI tetap tajam saat resolusi 3D diturunkan |
| Kecepatan gambar | Sasaran 60 fps, batas bawah 30 fps saat 10 karakter aktif |
| Memori game | Di bawah 2 GB |
| Waktu memuat map | Di bawah 20 detik |

Jika 5 lawan 5 tidak mencapai batas bawah, jumlah karakter diturunkan menjadi 4 lawan 4 sebelum kualitas perilaku bot dikurangi.

## 12. Input dan output

| Jenis | Input | Output |
|---|---|---|
| Fitur | Tugas, bagian PRD terkait, kriteria lulus | Kode, tes, screenshot atau video, Progress.md |
| Aset 3D | Lembar konsep, ukuran, batas poligon | File .blend, file .glb, render pratinjau |
| Gambar | Prompt orisinal, rasio, tujuan pemakaian | Gambar, prompt, dan asalnya di Assets.md |
| Perbaikan bug | Langkah mengulang bug | Perbaikan dan tes yang mencegah bug terulang |

## 13. Kriteria selesai versi pertama

- [ ] Satu pertandingan dapat dimainkan dari menu sampai layar hasil tanpa error.
- [ ] Sepuluh pertandingan khusus bot selesai otomatis tanpa crash atau bot tersangkut lebih dari 10 detik.
- [ ] Tes membuktikan bot tidak mendeteksi musuh di balik dinding tanpa suara atau laporan rekan.
- [ ] Target performa bagian 11 tercapai pada perangkat acuan.
- [ ] Nickname, Points, item, dan clan tetap ada setelah game ditutup dan dibuka kembali.
- [ ] Item yang sudah dibeli tidak dapat hilang atau terbeli dua kali.
- [ ] Satu musim clan war selesai otomatis tanpa data clan yang rusak.
- [ ] Semua aset tercatat asal dan lisensinya di Assets.md.
- [ ] Pemilik proyek memainkan tiga pertandingan dan menyetujui rasanya.

## 14. Risiko

| Risiko | Penanganan |
|---|---|
| GPU terintegrasi tidak kuat | Uji 10 karakter dengan bentuk sederhana sebelum membuat aset detail |
| RAM penuh | Tutup aplikasi lain, tekstur maksimal 1K untuk sebagian besar objek |
| Suhu tinggi | Pantau suhu, batasi fps, hindari render panjang |
| Scope melebar | Ide baru masuk Roadmap.md |
| Animasi karakter kaku | Pakai animasi berlisensi bebas, catat sumbernya |

## 15. Keputusan terbuka

1. Apakah harga, kekuatan senjata, dan rasa recoil sudah pas?
2. Apakah laptop acuan sudah dibersihkan sebelum Tahap 1?
