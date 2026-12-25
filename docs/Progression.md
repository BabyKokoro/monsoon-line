# Progression: Monsoon Line

Status: draf 0.2. Nama pangkat dan jalur title disetujui 25 Desember 2026
Data: `data/progression.json`, dibuat oleh `data/build_progression.py`.

## 1. Ringkasan

- EXP menaikkan pangkat. Points membeli item. Keduanya terpisah.
- Title memerlukan **pangkat dan misi sekaligus**.
- Hanya title tertinggi pada jenis senjata yang sedang dipegang yang berlaku.
- Bot memakai aturan yang sama dengan pemain.

## 2. Pangkat

| Tingkat | Arti | EXP di langkah I | EXP di langkah V |
|---|---|---|---|
| Drifter | Pendatang | 0 | 2.200 |
| Deckhand | Awak dek | 3.300 | 11.250 |
| Lookout | Pengintai | 14.400 | 32.850 |
| Boatswain | Kepala awak | 39.150 | 72.350 |
| Navigator | Navigator | 82.850 | 134.900 |
| Captain | Kapten | 150.650 | 225.550 |
| Commodore | Komodor | 247.450 | 349.000 |
| Stormwarden | Penjaga badai | 378.050 | 509.950 |

Biaya naik dari pangkat n: `300 + 40 x n^1,85`, dibulatkan ke 50 terdekat. Kenaikan pertama butuh 350 EXP, yang terakhir 35.400 EXP.

**Eye of the Storm** adalah gelar untuk satu pemain dengan EXP tertinggi setelah mencapai Stormwarden V. Ditentukan ulang setiap musim clan berakhir. Bot juga bisa merebutnya.

## 3. Sumber EXP

Menyelesaikan pertandingan 100, eliminasi 8, assist 4, menang 60. Pengali: mudah 0,8, normal 1,0, sulit 1,25. Keluar sebelum selesai tidak memberi EXP.

## 4. Perkiraan waktu

Simulasi 30 pemain, rata-rata 12 eliminasi dan 4 assist, peluang menang 50%, 10 menit per pertandingan:

| Capaian | Versi lama | Sekarang |
|---|---|---|
| Senjata title pertama | 4 jam | 8 jam |
| Navigator I | 23 jam | 57 jam |
| Captain I | 40 jam | 104 jam |
| Baret pertama | 92 jam | 260 jam |
| Stormwarden V | 122 jam | 351 jam |

Angka ini berasal dari asumsi dan akan disesuaikan setelah game dapat dimainkan.

## 5. Aturan title

| Urutan | Pangkat minimal | Skor jenis senjata | Misi tambahan | Hadiah |
|---|---|---|---|---|
| 1 | Drifter III | 30 | Tidak ada | Efek |
| 2 | Deckhand V | 180 | 40 | Efek dan senjata |
| 3 | Boatswain III | 600 | 150 | Efek |
| 4 | Captain II | 1.500 | 400 | Efek dan senjata |
| 5 | Stormwarden I | 3.000 | 900 | Efek dan baret |

- Status title: **Locked** jika misi belum selesai, **Waiting for rank** jika misi selesai tetapi pangkat kurang, dan **Unlocked** jika keduanya terpenuhi.
- Kemajuan misi tetap tersimpan saat menunggu pangkat.
- Efek berlaku otomatis dan tidak dijumlahkan. Title baru menggantikan title sebelumnya di jalur yang sama.
- Title yang lebih tinggi tidak pernah lebih buruk daripada title sebelumnya. Ini dijaga oleh tes.
- Efek paling besar 5%. Title tidak menambah kerusakan atau kesehatan.
- Marksman rifle termasuk jalur Farsight. Machine pistol dan revolver termasuk jalur Undertow.
- Senjata dari title langsung menjadi milik permanen dan tidak dijual di Shop.
- Pemain bebas memilih title mana yang tampil di samping nickname.

### Vanguard (Rifle)

Misi tambahan: Rifle headshots.

| Title | Efek | Hadiah |
|---|---|---|
| Deck Guard | kontrol recoil +1%, gerak -1% | Efek saja |
| Steady Swell | kontrol recoil +2%, isi ulang +1%, gerak -1% | Gannet (Rifle) |
| Line Holder | kontrol recoil +3%, isi ulang +2%, gerak -1% | Efek saja |
| Gale Front | kontrol recoil +4%, isi ulang +3%, gerak -1% | Albacore (Rifle) |
| Vanguard | kontrol recoil +5%, isi ulang +4%, gerak -1% | Baret Vanguard |

### Riptide (SMG)

Misi tambahan: SMG eliminations while moving.

| Title | Efek | Hadiah |
|---|---|---|
| Quick Current | akurasi bergerak +1%, kontrol recoil -1% | Efek saja |
| Side Door | akurasi bergerak +2%, gerak +1%, kontrol recoil -1% | Sandpiper (SMG) |
| Rip Runner | akurasi bergerak +3%, gerak +2%, kontrol recoil -1% | Efek saja |
| Whirlpool | akurasi bergerak +4%, gerak +3%, kontrol recoil -1% | Needlefish (SMG) |
| Riptide | akurasi bergerak +5%, gerak +4%, kontrol recoil -1% | Baret Riptide |

### Breakwater (Shotgun)

Misi tambahan: Two shotgun eliminations within 6 seconds.

| Title | Efek | Hadiah |
|---|---|---|
| Door Knock | isi ulang +1%, akurasi bergerak -1% | Efek saja |
| Low Ceiling | isi ulang +2%, ganti senjata +1%, akurasi bergerak -1% | Capstan (Shotgun) |
| Hull Breaker | isi ulang +3%, ganti senjata +2%, akurasi bergerak -1% | Efek saja |
| Shock Front | isi ulang +4%, ganti senjata +3%, akurasi bergerak -1% | Groundswell (Shotgun) |
| Breakwater | isi ulang +5%, ganti senjata +4%, akurasi bergerak -1% | Baret Breakwater |

### Farsight (Sniper)

Misi tambahan: Sniper eliminations beyond 25 m.

| Title | Efek | Hadiah |
|---|---|---|
| Clear Morning | membidik +1%, gerak -1% | Efek saja |
| Long Glass | membidik +2%, kontrol recoil +1%, gerak -1% | Kittiwake (Marksman rifle) |
| Still Water | membidik +3%, kontrol recoil +2%, gerak -1% | Efek saja |
| High Perch | membidik +4%, kontrol recoil +3%, gerak -1% | Leviathan (Sniper) |
| Farsight | membidik +5%, kontrol recoil +4%, gerak -1% | Baret Farsight |

### Undertow (Pistol and melee)

Misi tambahan: Eliminations from behind.

| Title | Efek | Hadiah |
|---|---|---|
| Quiet Step | ganti senjata +1%, isi ulang -1% | Efek saja |
| Short Reach | ganti senjata +2%, langkah senyap +1%, isi ulang -1% | Barb (Knife) |
| Cold Water | ganti senjata +3%, langkah senyap +2%, isi ulang -1% | Efek saja |
| Last Breath | ganti senjata +4%, langkah senyap +3%, isi ulang -1% | Pelican (Revolver) |
| Undertow | ganti senjata +5%, langkah senyap +4%, isi ulang -1% | Baret Undertow |

### Stormcaller (Utility)

Misi tambahan: Assists through smoke, flash or fire.

| Title | Efek | Hadiah |
|---|---|---|
| Kindling | melempar +1%, ganti senjata -1% | Efek saja |
| Thick Air | melempar +2%, durasi utilitas +1%, ganti senjata -1% | Whiteout (Flashbang) |
| Bad Weather | melempar +3%, durasi utilitas +2%, ganti senjata -1% | Efek saja |
| Pressure Drop | melempar +4%, durasi utilitas +3%, ganti senjata -1% | Cinder (Incendiary) |
| Stormcaller | melempar +5%, durasi utilitas +4%, ganti senjata -1% | Baret Stormcaller |

## 6. Baret

Enam baret, satu untuk setiap jalur. Hanya tampilan, dan menggantikan tudung Ember atau helm Reef.
