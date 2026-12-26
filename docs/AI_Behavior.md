# AI Behavior: Monsoon Line

Status: draf 0.1. Dikerjakan pada Tahap 4 dan Tahap 6.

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
| Mata | Sudut 110 derajat, garis pandang ke kepala dan dada. Musuh di tepi pandangan lebih lambat disadari |
| Telinga | Mendengar tembakan, langkah, dan isi ulang. Hanya memperoleh lokasi perkiraan |
| Laporan rekan | Datang setelah jeda 0,3 sampai 0,8 detik |

Smoke menutup mata. Flashbang mematikan mata sementara. Bot tidak pernah membaca posisi pemain langsung dari data game.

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

## 5. Menembak seperti manusia

- Waktu reaksi awal: mudah 420 ms, normal 300 ms, sulit 220 ms, dengan variasi.
- Bidikan bergerak ke sasaran, melewatinya sedikit, lalu dikoreksi.
- Bot memakai model recoil yang sama. Kontrol recoil: mudah 0,25, normal 0,50, sulit 0,75.
- Pada jarak jauh bot menembak pendek. Saat panik, bot cenderung menahan pelatuk.
- Kesulitan tidak mengubah kesehatan atau kerusakan.

## 6. Senjata di lantai

- Bot yang tumbang menjatuhkan senjatanya beserta sisa peluru, sama seperti pemain.
- Bot yang slot senjatanya kosong atau kehabisan peluru mencari senjata di lantai yang pernah ia lihat, paling jauh 12 m, dan hanya bila jalannya tidak terlihat musuh.
- Bot tidak membuang senjata yang masih berpeluru, kecuali menemukan senjata yang lebih cocok dengan kepribadiannya saat keadaan aman.

## 7. Kehidupan di luar pertandingan

Bot memiliki pangkat, Points, title, senjata, clan, jadwal online, dan pendapat tentang pemain lain. Kejadian dihitung saat pemain berada di lobby, tidak dengan pertandingan 3D sungguhan.

## 8. Batas beban

Perangkat acuan hanya memiliki 2 inti CPU. Penglihatan dihitung bergiliran, paling banyak 3 bot per frame. Sasaran waktu untuk seluruh AI adalah di bawah 3 ms per frame.
