# Design: Monsoon Line

Status: 0.3, mengikuti PRD.md 0.5. Gaya umum disetujui 25 Desember 2026
Tanggal: 25 Desember 2026

## 1. Prinsip

- Orisinal: nama, map, karakter, senjata, ikon, dan tata letak dirancang sendiri. Tangkapan layar game lain hanya menjadi daftar fungsi.
- Realistis dan tajam: proporsi manusia nyata, material aus, permukaan basah, cahaya senja.
- Terbaca lebih dulu: siluet tim dan senjata harus dikenali dalam sekejap pada 720p.
- Teks dalam game berbahasa Inggris, singkat, dan memakai kalimat biasa.

## 2. Warna dan huruf

| Peran | Warna |
|---|---|
| Latar | #0B1518 |
| Teks | #ECE7DA |
| Aksi utama dan pilihan aktif | #F2A81D |
| Counter-Terrorist, status positif | #2FB5A8 |
| Terrorist | #C3532C |

- Judul: Saira Extra Condensed 800. Isi: Saira 400 dan 600. Keduanya berlisensi OFL.
- Kemiringan 12 derajat dari logo dipakai pada tombol utama saja.
- Warna tim selalu disertai nama atau posisi, agar tidak bergantung pada warna.

## 3. Fungsi yang diambil dari contoh

| Contoh | Fungsi yang dipakai | Bentuk di Monsoon Line |
|---|---|---|
| Daftar room | Room, map, jumlah pemain, status, chat, Quick match | Navigasi atas, daftar di kiri, karakter di kanan |
| Shop | Kategori, harga, statistik, kepemilikan | Satu item besar di tengah, pilihan di baris bawah |
| Ruang tunggu | Dua tim, status siap, pengaturan pertandingan | Tim saling berhadapan, map dan aturan di tengah |
| Layar permainan | Minimap, skor, waktu, info kill, darah, peluru | Kiri atas minimap dengan nama area. Tengah atas skor kedua tim, target, dan waktu. Kanan atas daftar kill. Kanan bawah satu panel: helm, HP, peluru, senjata. Papan skor saat Tab ditahan |
| Pilih channel | Pembagian tingkat kemampuan | Empat panel cuaca: Drizzle, Downpour, Thunderhead, Clan Harbor |

Tidak dipakai: mata uang Cash, item sewaan, hadiah acak, dan password room, karena game ini offline dan item bersifat permanen.

## 4. Karakter

Pada versi awal semua pemain satu tim memakai karakter yang sama. Pembeda antarpemain adalah nickname dan senjata.

| | Counter Terrorist | Terrorist |
|---|---|---|
| Nama | Reid Hollis | Wei Zhentao |
| Lahir di | Darwin, Australia | Kota pelabuhan pesisir Tiongkok |
| Kesatuan | Reef Strike Regiment, pasukan antiteror laut | Ember Syndicate, jaringan penyelundup |
| Lambang | Kepala buaya muara menganga | Tengkorak harimau dengan mata bara |

Nama, cerita, dan kesatuan bersifat fiktif, tersimpan di `game/core/people.gd`, dan masih bisa diganti.

| Bagian | Reef: Reid Hollis | Ember: Wei Zhentao |
|---|---|---|
| Head | Janggut tipis, rambut cepak, mata abu-abu | Bekas luka di alis dan pipi, rambut cepak hitam, mata cokelat |
| Helmet | Helm potongan tinggi, rel samping, dudukan alat malam, velcro | Helm baja bertepi lebar, pita kuning, lambang tengkorak |
| Goggles, Mask | Kacamata tempur, lensa dan rangka hitam semua | Masker setengah wajah bergambar taring |
| Headset, Scarf | Pelindung telinga dan mikrofon | Syal kuning tua |
| Uniform | Seragam loreng hijau laut | Jaket karat |
| Rank band | Ban pangkat di lengan kanan | Ban pangkat di lengan kanan |
| Badges | Lengan kiri dan punggung | Lengan kiri dan punggung |
| Vest | Rompi pelat, tiga magazen, radio, tas air | Chest rig, empat magazen AKM, radio |
| Gloves | Pelindung buku jari | Kulit cokelat |
| Belt, Holster | Kantong, M67, KA-BAR, Glock 17 | Kantong, M67, KA-BAR, Glock 17 |
| Trousers, Knee pads | Loreng, saku kargo, pelindung lutut | Arang, saku kargo, pelindung lutut kulit |
| Boots | Bot gurun | Bot kulit gelap |

Cara membuatnya: `tools/blender/people.py` (tubuh, kepala, kain dengan simulasi), `gear.py` (alat untuk benda yang menempel di tubuh), `outfits.py` (satu fungsi untuk satu bagian), `badges.py` (lambang), `export_people.py` (model game). Semua bagian bisa diperiksa di menu Training, tombol Fighters.

Aturan penambahan karakter:

1. Semua karakter memakai rangka tulang yang sama, sehingga animasi cukup dibuat sekali.
2. Setiap bagian adalah fungsi terpisah di `outfits.py`, dan nomor bagiannya ikut tersimpan di model supaya bisa dipisahkan lagi di model viewer.
3. Karakter baru adalah kombinasi bagian baru, dicatat sebagai data, bukan kode baru.
4. Karakter yang sudah jadi disimpan di pustaka `characters/` dan tidak ditimpa.
5. Setiap bagian menempel pada tubuh atau bagian lain. `export_people.py` menolak bagian yang mengawang.
6. Siluet tim tidak boleh tertukar: Ember memakai helm baja bertepi lebar dan syal, Reef memakai helm potongan tinggi dan rompi pelat. Baret hanya mengganti penutup kepala.

## 5. Pose tangan

| Item | Pose |
|---|---|
| Senjata utama | Telunjuk terpisah di pelatuk, tangan kiri menopang dari bawah |
| Pistol | Dua tangan: tangan kanan melingkari gagang, telunjuk di pelatuk. Telapak kiri menghadap atas dan menopang dasar magazen, jarinya naik ke depan gagang |
| KA-BAR | Kepalan tertutup di gagang, jempol di sisi pelindung, bilah menyilang ke kiri atas |
| M67, M18, M84, decoy | Jari melingkari badan, tuas tertekan telapak, telunjuk kiri masuk ke cincin pin |
| C4 | Dua tangan di sisi, layar menghadap ke atas |

Genggaman dihitung oleh `tools/blender/hands.py`: setiap jari ditutup sampai sarung tangan menyentuh bagian senjata. Senjata baru cukup menambah satu baris di `GRIPS`.

## 6. Senjata dan perlengkapan

| Nama | Jenis | Peran |
|---|---|---|
| AKM | Senapan serbu | Jarak menengah, serbaguna |
| MP5 | SMG | Jarak dekat, bergerak cepat |
| Remington 700 | Senapan runduk bolt-action | Jarak jauh |
| Glock 17 | Pistol | Cadangan |
| KA-BAR | Pisau | Jarak sangat dekat |
| M67 | Granat | Membuka posisi |
| C4 | Peledak misi | Disiapkan untuk mode Bomb |

Harga dan statistik Shop diambil dari `data/items.json`.

Tambahan: Remington 870 (shotgun) dan M18 smoke (smoke). Daftar lengkap ada di Economy.md.

### Lambang pangkat dan title

- Pangkat berbentuk panji pelaut. Gambar menunjukkan tingkat, garis hujan menunjukkan langkah I sampai V.
- Title digambar sebagai mawar angin dengan enam arah. Lingkaran berarti efek, belah ketupat berarti senjata, dan baret berarti akhir jalur.

## 7. Map: Spice Depot

Ukuran 60 x 44 meter, senja setelah hujan.

| Jalur | Jarak T ke tengah | Jarak CT ke tengah | Karakter |
|---|---|---|---|
| Warehouse | 35,3 m | 35,3 m | Dekat, rak dan loteng dengan dua tangga |
| Loading yard | 30,4 m | 30,9 m | Menengah, tercepat, paling terbuka |
| Pier | 36,1 m | 36,1 m | Jauh, dipecah derek dan muatan |

Bangunan:

- Jendela adalah bukaan sungguhan di tembok, dengan bingkai baja, palang, dan kaca tipis. Ruang di belakangnya nyata: gudang, dan tiga kantor pabean yang berisi rak, meja, dan peti.
- Pintu kantor memakai kusen kayu, papan tegak bercat, penguat silang, engsel, gagang, dan gembok. Bukaan gudang punya pintu geser yang menggantung di rel.
- Setiap lampu punya tudung dan dudukan: lengan di tembok, atau kabel dari atap.
- Kusen, gagang, dan ambang jendela dilapisi dinding halus yang hanya dirasakan pemain, supaya tidak tersangkut saat menyusuri tembok.

Hasil tes tata letak:

- 33.282 garis pandang antar-spawn diuji pada tinggi mata 1,6 m dan 2,3 m. Tidak ada yang terbuka.
- Semua titik jalan di luar bangunan tertutup saling terhubung.
- Belum diuji: keseimbangan dengan bot, waktu tempuh saat berlari, dan performa di Godot.

## 8. Dari render ke game

Pratinjau dibuat dengan Blender Cycles, bukan tangkapan layar game. Cycles menghitung cahaya jauh lebih berat daripada game. Agar tampilannya mendekati pratinjau di Radeon Vega 3:

- Material Blender dipanggang menjadi tekstur warna, normal, dan kekasaran.
- Cahaya map dipanggang menjadi lightmap.
- Pantulan genangan memakai reflection probe, bukan pantulan waktu nyata.
- Model detail diturunkan menjadi model ringan dengan normal map.

| Aset | Sasaran segitiga | Tekstur |
|---|---|---|
| Karakter | 8.000 sampai 12.000 | Warna 2K, permukaan 1K |
| Senjata orang pertama dan lengan | Senjata paling banyak 6.000, lengan 6.500 | Warna 2K, permukaan 1K |
| Senjata di map | 2.500 sampai 4.000 | 1K |
| Properti map | 100 sampai 1.500 | Atlas bersama 1K |

Keadaan sekarang: karakter 11.000 segitiga ditambah senjata 3.500, map 49.734 segitiga, enam tekstur 2K dan tujuh tekstur 1K, satu lightmap 2K.

Angka ini sasaran awal dan akan disesuaikan setelah uji performa.

## 9. Asal aset

| Aset | Asal | Lisensi |
|---|---|---|
| Tubuh dasar dan rangka tulang | MakeHuman, lewat MPFB2 | CC0 |
| Pakaian, senjata, map, logo, UI | Dibuat untuk proyek ini | Milik proyek |
| Saira, Saira Extra Condensed | Fontsource | OFL 1.1 |
