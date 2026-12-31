# Bomb Mission

Aturan mode Bomb Mission. Modenya belum dibuat. Yang sudah ada baru cara memasang C4 di training (Combat.md bagian C4). Tanda **(usulan)** berarti belum dipastikan pemilik proyek.

## 1. Ronde

| Hal | Aturan |
|---|---|
| Tim | Terrorist memasang C4, Counter Terrorist menjaga lokasi A dan B |
| Panjang | Paling banyak 16 ronde. Tim yang lebih dulu menang 9 ronde menang |
| Tukar sisi | Otomatis di awal ronde ke-9 |
| 8-8 | Overtime paling banyak 6 ronde. Yang lebih dulu menang 4 ronde menang. Sisi ditukar setelah ronde ketiga |
| 3-3 di overtime | Seri |
| Waktu satu ronde | 1 menit 30 detik di map S, ditambah 5 detik persiapan |
| Hidup lagi | Tidak ada sampai ronde berikutnya. Yang tumbang melihat lewat mata rekannya (usulan) |

Terrorist menang kalau C4 meledak atau semua Counter Terrorist tumbang. Counter Terrorist menang kalau C4 dijinakkan, waktu habis sebelum C4 terpasang, atau semua Terrorist tumbang sebelum C4 terpasang.

## 2. C4

- Setiap ronde C4 dibawa satu Terrorist yang dipilih acak (usulan). C4 bisa dijatuhkan dengan G, diambil rekan dengan E, dan tertinggal di tempat pembawanya tumbang.
- Memasang butuh 3,2 detik di lokasi A atau B. Terkena tembakan tidak membatalkannya. Yang membatalkan hanya melepas tombol atau tumbang.
- C4 meledak 30 detik setelah terpasang di map S. Di map M 40 detik, di map L 45 detik.
- Bunyinya makin cepat menjelang meledak. Ledakan melukai siapa pun di dekatnya, termasuk Terrorist.
- Ledakannya punya VFX dan SFX sendiri: kilat, bola api, asap, debu, puing, guncangan layar, dentuman dekat dan jauh, serta telinga berdenging.

## 3. Menjinakkan

| | Tanpa alat | Dengan Defuse Kit |
|---|---|---|
| Lama | 7 detik | 5 detik |
| Gerakan | Berlutut, membuka panel, dan mencabut kabel dengan tangan | Berlutut dan memotong kabel dengan tang |
| Suara | Panel, sekrup, dan kabel yang ditarik | Tas alat dibuka dan tang yang memotong |

- Animasinya dibuat untuk mata pemain dan untuk orang lain yang melihat. Tubuh yang berlutut memakai dasar yang sama dengan pemasangan C4 (`game/core/plant_body.gd`).
- Melepas tombol berarti mulai lagi dari awal. Terkena tembakan tidak membatalkannya.
- Defuse Kit adalah barang Shop, jadi harus dibeli dulu. Hanya untuk Counter Terrorist, terlihat di ikat pinggang, dan bot juga membelinya.

## 4. Komentator

| Saat | Ucapan |
|---|---|
| C4 terpasang | "The bomb has been planted" |
| C4 dijinakkan | "Bomb defused" |
| Counter Terrorist menang | "Counter Terrorists win" |
| C4 meledak | "Bomb exploded, Terrorists win" |
| Terrorist menang dengan cara lain | "Terrorists win" (usulan) |

## 5. Map

Aturan untuk setiap map Bomb Mission, ukuran S, M, dan L:

- Selalu ada jalur tengah. Jalurnya boleh datar seperti Spice Depot, atau naik turun seperti gedung dua lantai.
- Markas T jauh dari kedua lokasi, dan jaraknya kurang lebih sama.
- Markas CT dekat ke satu lokasi dan agak jauh dari yang lain, tetapi tetap lebih dekat daripada T, supaya CT sempat bersiap. Selisihnya sekitar 3 detik di lokasi yang jauh.
- Jalur tengah terhubung ke kedua lokasi, tetapi terbuka.
- Setiap lokasi punya paling sedikit dua jalan masuk untuk T.
- Dari markas tidak ada garis lurus yang bebas ke lokasi, sehingga tidak ada yang bisa menembak lokasi langsung dari markasnya.
- Arah ke A dan B ditunjukkan dengan huruf dan panah semprotan di dinding.

Spice Depot memenuhinya setelah lokasi B pindah ke E9:

| | Ke A | Ke B |
|---|---|---|
| Lari dari markas T | 10,4 detik | 10,4 detik |
| Lari dari markas CT | 4,2 detik | 7,1 detik |

Dari A ke B sekitar 9,1 detik. Tidak ada garis lurus dari markas ke lokasi.

## 6. Bot

### Tempo

Pemain asli menjaga langkahnya, dan bot harus begitu juga.

- Di daerah rawan dan sebelum sudut, bot berjalan tanpa suara, berhenti, dan mendengarkan.
- Bot berlari hanya kalau ada alasan: menyerbu, sudah ketahuan, menolong rekan, atau waktu hampir habis.
- Kadang bot sengaja berisik untuk mengecoh.
- Bot berpangkat rendah lebih ceroboh.

### Rencana tim

| Tim | Pilihan |
|---|---|
| CT | Susunan 2-1-2, 2-1-1-1, 3-1-1, 1-1-1-1-1, dan sesekali 4-1. Menunggu di tempat yang bagus, menyerbu, atau memutar |
| T | Menyerbu berlima, membagi diri, memutar, sniper yang melindungi, atau shotgun, rifle, dan SMG yang masuk lebih dulu |
| Keduanya | Berpindah lokasi saat ada kabar, merebut kembali bersama, memancing, serangan palsu, menjaga C4 yang sudah terpasang, membalas kematian rekan, dan orang terakhir yang sabar |

Sniper menjaga garis jauh dan shotgun menjaga sudut, tetapi ada juga tim yang tidak memakai keduanya. Rencana berubah mengikuti jalannya pertandingan.

### Susunan otak

1. **Kapten** memilih rencana setiap ronde menurut skor, senjata yang ada, dan hasil ronde sebelumnya.
2. **Peran** membagi rencana: masuk lebih dulu, menyusul, memutar, menjaga garis jauh, pembawa C4, dan penjaga lokasi.
3. **Otak bot** yang sudah ada menjalankan perannya, tetapi tetap menomorsatukan musuh di dekatnya.
   CT yang memegang shotgun menjadi penjaga lokasi: ia menunggu di sudut yang akan didatangi musuh di sekitar A atau B, juga selama belum ada tanda musuh, dan menyerbu saat lokasi harus direbut kembali (keputusan 212).
4. **Ingatan** mencatat kebiasaan lawan, termasuk pemain: lokasi yang sering dipilih, tempat menunggu, dan kecepatan menyerbu.

Kapten hanya tahu apa yang dilihat, didengar, atau dilaporkan timnya. Tidak ada informasi curang.

### Ukuran berhasil

Diuji dengan ratusan ronde bot lawan bot: T dan CT menang seimbang, semua rencana terpakai, C4 terpasang dan dijinakkan di kedua lokasi, dan tidak ada bot yang macet.
