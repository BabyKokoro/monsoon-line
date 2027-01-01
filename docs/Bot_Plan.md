# Rencana PR 33, 34, dan 35: bot seperti player

Ditetapkan pemilik proyek, 1 Januari 2027. Prinsipnya: **perilaku dan tampilan bot sama dengan player.** Bot memakai tubuh, kecepatan, senjata, dan aturan yang sama. Yang berbeda hanya siapa yang memberi perintah.

Status: PR 33 selesai, diuji, dan sudah di-merge (1 Januari 2027). PR 34 selesai dikerjakan dan menunggu uji main.

## PR 33: bug dan kesamaan dengan player

| No | Isi | Kriteria lulus |
|---|---|---|
| 1 | Setelah ghost mode, player tidak bisa bergerak. Penyebabnya baris terakhir `set_state` di `ghost.gd` | Tes masuk dan keluar ghost mode lewat semua keadaan, lalu menekan tombol maju, dan player benar-benar berjalan |
| 2 | Peluru bot berangkat dari matanya yang sebenarnya. Sebelumnya meleset sekitar 13 cm ke kiri dan 5 sampai 8 cm ke atas saat membidik | Asal peluru paling jauh 1 cm dari tulang mata, untuk kelima senjata |
| 3 | Gerak bot sama dengan player: lari, Shift, jongkok, dan percepatan (sebelumnya 17, player 52). Langkah khusus di tanjakan loteng dihapus | Tes pembanding: perintah yang sama memberi kecepatan yang sama pada setiap langkah fisika |
| 4 | Pose santai dan siaga dihapus (mengubah keputusan 196). Senjata selalu terangkat, lalu scoping, isi ulang, Q-Q, ganti senjata, pompa atau tuas, lempar, pisau, jongkok, dan lompat. Tangan yang menutup mata saat kena flash tetap ada | Laras tidak pernah turun saat berjalan, diam, atau mengisi peluru. Pergelangan paling banyak 30 derajat |
| 5 | Bot yang sudah membidik musuh segera menembak, dan bot tidak menembak bergantian. Shotgun di atas 15,5 m dan sniper yang menunggu tenang tidak diam: menembak, ganti pistol, mendekat, atau berlindung | Waktu dari bidikan tepat sampai tembakan diukur untuk kelima senjata. Dua bot di depan musuh yang sama menembak bersamaan |
| 6 | Sniper player dan bot tanpa Q-Q: setelah menembak keluar dari scope, menarik tuas, lalu otomatis kembali ke scope. Batal bila ganti senjata atau scope dimatikan. Jeda tembak tetap | Tes untuk player dan bot, termasuk kedua pembatalan |
| 7 | Catatan, kotak, dan jalur di POV bot hanya untuk Training, di trial dan di server utama. Ghost mode juga terbuka di Training server utama. Di mode sungguhan, spectate hanya POV rekan tanpa semua itu. Nama yang terlihat di POV hanya rekan bot itu | Tes dengan `Trial` dimatikan, dan tes dengan aturan mode sungguhan |
| 8 | Tambahan dari pemilik proyek saat PR 33: kaki tidak mengangkang dan badan tidak meliuk saat berlari dengan senjata terangkat, tangan di tuas sniper yang alami, dan wajah tanpa bercak dari jauh | Foto satu langkah penuh dari samping dan depan, tangan paling dalam 4 mm di senjata selama menarik tuas |
| 9 | Tambahan: POV bot memakai tangan dan senjata yang sama dengan player (dipindah dari PR 35) | Tes: letak senjata dan kedua tangan sama dengan milik player saat diam, membidik, mengisi peluru, dan di tuas |

## PR 34: otak baru bot, tanpa patroli

1. Patroli di jalur tetap dihapus. Bot memilih tindakan yang paling membantu timnya menang: menyerang, memutar, membantu rekan, atau menunggu sebentar di sudut yang bagus. Kepribadian dan pangkat memengaruhi pilihan.
2. Tujuan ditentukan oleh mode.
   - Training dan Team Deathmatch: kill sebanyak mungkin tanpa mati sia-sia, lebih berani saat tertinggal, lebih hati-hati saat unggul di akhir waktu.
   - Kerangka untuk Bomb Mission (Terrorist: habisi musuh atau ledakkan bom. Counter Terrorist: habisi musuh atau gagalkan dan jinakkan bom) dan mode lain disiapkan, lalu diisi saat modenya dibuat.
3. Peta dugaan per tim. Musuh dianggap mulai dari markasnya dan menyebar secepat orang berlari. Tempat yang terlihat kosong dicoret. Suara, tembakan, dan laporan rekan menaikkan dugaan. Posisi musuh yang sebenarnya tidak pernah dipakai. Rekan berbagi tempat supaya tidak menumpuk.
4. Arah pandang dan bidikan mengikuti dugaan itu, dan senjata searah dengan pandangan.
   - Bot tidak membidik menembus benda (sekarang 68% waktu terhalang).
   - Saat musuh sembunyi, bot membidik tepi tempat ia terakhir hilang, setinggi kepala, dan sesekali memeriksa tepi lain.
   - Kalau lama sepi: granat, memutar, atau pindah. Ketepatannya mengikuti pangkat.
5. Bot tidak menoleh ke belakang di markas sendiri tanpa tanda musuh (sekarang 6 sampai 14% waktu).
6. Setelah hidup lagi, bot mengingat tempat asal tembakan yang membunuhnya. Boleh lebih dari 10 detik, selama penembaknya belum mati dan tempatnya belum diperiksa. Ia tidak tahu kalau penembaknya pindah. Ia keluar lewat sisi lain bila penembaknya mungkin menunggu.
7. Granat dan utility dikoordinasikan, bukan bergantian. Batas satu lemparan per tim setiap 5 detik dihapus.
   - Pola: sendiri, berurutan, serentak dari arah berbeda, atau kombinasi smoke, flash, lalu masuk bersama.
   - Rekan diberi tahu supaya tidak ikut buta, dan tidak ada lemparan ganda tanpa rencana.
   - Pangkat tinggi lebih sering memakai pola tim.
8. Shotgun dimaksimalkan.
   - Strafing shot: keluar, tembak, bergeser atau sembunyi selama memompa, lalu keluar dari sisi lain.
   - Menyerbu dengan pembuka (permintaan setelah uji main PR 33): lempar flash lalu langsung terjang, lempar M67 lalu terjang, atau lempar smoke, masuk ke dalam asapnya, dan menunggu kesempatan menembak dari sana.
9. Kesulitan dinaikkan. Setelah uji main PR 33 pemilik proyek menilai bot kurang menantang. Kenaikannya datang dari cara main: tempat, waktu, granat, dan kerja sama. Waktu reaksi dan kontrol recoil tetap (keputusan 233). Diukur dengan player buatan yang mainnya selalu sama, melawan versi lama dan baru.

## PR 35: tampilan dan suara

- Suara di POV bot sama dengan suara yang didengar player dari tangannya sendiri. Tangan, senjata, dan animasinya sudah selesai di PR 33.
- Animasi lempar lebih halus dan realistis.
- Isi ulang kelima senjata terlihat oleh orang lain.
- Kaki menapak di anak tangga.
- Contoh suara Remington 870, Remington 700, dan "Fire in the Hole!" yang lebih tegas untuk dipilih pemilik proyek.
