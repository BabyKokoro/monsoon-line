# Combat: Monsoon Line

Status: draf 0.2, recoil diringankan setelah uji pemilik proyek. Data: `data/items.json`. Model acuan: `data/ballistics.py`.

## 1. Prinsip

**Aturan utama:** saat pemain diam dan crosshair tepat di target, tembakan pertama harus kena, dengan atau tanpa membidik. Pengecualiannya sniper dan marksman rifle, yang perlu membidik.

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
7. Bidikan dan kerucut mulai kembali 0,2 detik setelah tembakan terakhir. Senjata lambat seperti Heron sudah stabil saat peluru berikutnya siap.

## 3. Yang terlihat dan terdengar

- Senjata terdorong ke belakang, moncong terangkat, lalu kembali. Senapan runduk paling berat.
- Kilat moncong, selongsong keluar, debu di dinding, dan percikan pada logam.
- Crosshair melebar sesuai kerucut sebenarnya, jadi pemain dapat membaca ketepatannya.
- Gerak visual senjata terpisah dari arah peluru. Efek boleh ramai, tetapi peluru selalu mengikuti model.

## 4. Hasil uji model

| Situasi | Peluru kena |
|---|---|
| Ironhorn 25 m, diam, tanpa membidik, tembakan pertama | 100% |
| Ironhorn 25 m, diam, tanpa membidik, 5 peluru | 81% |
| Ironhorn 25 m, diam, membidik, 5 peluru | 89% |
| Ironhorn 25 m, 20 peluru tanpa menahan recoil | 25% |
| Ironhorn 25 m, 20 peluru dengan recoil ditahan | 100% |
| Ironhorn 25 m sambil berjalan | 59% |
| Ironhorn 25 m sambil berlari | 32% |
| Ironhorn 25 m sambil melompat | 12% |
| Ironhorn 45 m, ditembak satu per satu | 100% |
| Ironhorn 45 m, 20 peluru tanpa menahan recoil | 15% |
| Swiftlet 15 m sambil berlari | 97% |
| Heron 45 m memakai teropong | 100% |
| Heron 25 m tanpa teropong | 10% |

Target uji setinggi 1,8 meter dan tidak bergerak. Bidikan awal selalu tepat di dada, jadi hasil pemain sungguhan akan lebih rendah.

## 5. Karakter tiap jenis

| Jenis | Kuat | Lemah |
|---|---|---|
| Rifle | Serbaguna sampai 45 m | Buruk sambil berlari |
| LMG | Magazen sangat besar | Berat, isi ulang lama |
| SMG | Akurat sambil bergerak | Kerusakan turun setelah 10 m |
| Shotgun | Satu tembakan di bawah 6 m | Hampir tidak berguna di 25 m |
| Marksman rifle | Tembakan berulang jarak jauh | Lambat dari dekat |
| Sniper | Tepat di semua jarak | Harus membidik, jeda antartembakan lama |
| Pistol | Cepat diambil | Magazen kecil |

## 6. Bot

Bot memakai fungsi tembakan yang sama. Mereka mengalami recoil, menahannya sesuai kemampuan, dan ikut meleset. Rinciannya di AI_Behavior.md.
