# Economy: Monsoon Line

Status: draf 0.1. Data: `data/items.json`, dibuat oleh `data/build_items.py`.

## 1. Mata uang

Hanya ada satu mata uang, **Points**. Tidak ada pembelian dengan uang sungguhan, item sewaan, atau hadiah acak.

| Sumber | Points |
|---|---|
| Menyelesaikan pertandingan | 60 |
| Eliminasi | 3 |
| Assist | 1 |
| Menang | 40 |
| Naik pangkat | 200 x tingkat pangkat |

Pengali: mudah 0,8, normal 1,0, sulit 1,25, clan war 1,5.

## 2. Tingkat senjata

Senjata awal sengaja paling lemah. Senjata lebih tinggi lebih kuat, tetapi tidak membuat pemain kebal.

| Tingkat | Arti | Pangkat untuk membeli |
|---|---|---|
| 1 | Basic | Drifter I |
| 2 | Improved | Deckhand I |
| 3 | Advanced | Boatswain I |
| 4 | Elite | Captain III |

Contoh rifle: Thresher (tingkat 4) menghasilkan 39% kerusakan per detik lebih banyak daripada Ironhorn (tingkat 1), dengan recoil per peluru yang hampir sama.

## 3. Senjata

| Nama | Jenis | Tingkat | Sumber | Points | Kerusakan | Peluru per menit | Magazen | Rilis |
|---|---|---|---|---|---|---|---|---|
| Ironhorn | Rifle | 1 | Awal permainan | Gratis | 27 | 600 | 25 | R1 |
| Razorbill | Rifle | 2 | Shop | 6.000 | 29 | 620 | 30 | R2 |
| Gannet | Rifle | 2 | Title | Gratis | 31 | 560 | 30 | R2 |
| Skua | Rifle | 3 | Shop | 18.000 | 31 | 660 | 30 | R3 |
| Albacore | Rifle | 4 | Title | Gratis | 36 | 560 | 25 | R3 |
| Thresher | Rifle | 4 | Shop | 45.000 | 33 | 680 | 35 | R3 |
| Swiftlet | SMG | 1 | Shop | 1.500 | 21 | 780 | 30 | R1 |
| Plover | SMG | 2 | Shop | 5.500 | 22 | 820 | 32 | R2 |
| Sandpiper | SMG | 2 | Title | Gratis | 24 | 740 | 30 | R2 |
| Moray | SMG | 3 | Shop | 16.000 | 24 | 860 | 36 | R3 |
| Needlefish | SMG | 4 | Title | Gratis | 25 | 920 | 40 | R3 |
| Bulkhead | Shotgun | 1 | Shop | 1.800 | 9 x 12 | 68 | 6 | R2 |
| Capstan | Shotgun | 2 | Title | Gratis | 9 x 13 | 74 | 6 | R2 |
| Gangway | Shotgun | 3 | Shop | 17.000 | 9 x 12 | 130 | 7 | R3 |
| Groundswell | Shotgun | 4 | Title | Gratis | 9 x 13 | 150 | 8 | R3 |
| Heron | Sniper | 1 | Shop | 2.000 | 88 | 42 | 5 | R1 |
| Kittiwake | Marksman rifle | 2 | Title | Gratis | 52 | 200 | 12 | R2 |
| Frigatebird | Sniper | 3 | Shop | 19.000 | 96 | 48 | 6 | R3 |
| Leviathan | Sniper | 4 | Title | Gratis | 115 | 38 | 5 | R3 |
| Tern | Pistol | 1 | Awal permainan | Gratis | 25 | 300 | 12 | R1 |
| Petrel | Pistol | 2 | Shop | 3.000 | 28 | 310 | 15 | R2 |
| Dunlin | Machine pistol | 3 | Shop | 9.000 | 19 | 860 | 20 | R3 |
| Pelican | Revolver | 3 | Title | Gratis | 54 | 120 | 6 | R3 |
| Kelp knife | Knife | 1 | Awal permainan | Gratis | 50 | - | - | R1 |
| Barb | Knife | 2 | Title | Gratis | 55 | - | - | R2 |
| Fluke | Knife | 3 | Shop | 8.000 | 65 | - | - | R3 |
| Squall | Grenade | 1 | Awal permainan | Gratis | 95 | - | - | R1 |
| Deluge | Grenade | 3 | Shop | 7.000 | 110 | - | - | R3 |
| Fogbank | Smoke | 1 | Shop | 700 | - | - | - | R2 |
| Whiteout | Flashbang | 2 | Title | Gratis | - | - | - | R2 |
| Cinder | Incendiary | 3 | Title | Gratis | - | - | - | R3 |
| C4 | Mission charge | 1 | Mode Bomb | Gratis | - | - | - | Bomb |

## 4. Item lain

| Nama | Slot | Pangkat ke- | Points | Efek | Rilis |
|---|---|---|---|---|---|
| Dock vest | Body | 6 | 3.500 | Body damage -4% | R2 |
| Harbor plate | Body | 16 | 12.000 | Body damage -8%, movement -1% | R3 |
| Storm plate | Body | 28 | 30.000 | Body damage -12%, movement -3% | R3 |
| Brim liner | Head | 10 | 5.000 | Headshot damage -6% | R3 |
| Gale liner | Head | 24 | 20.000 | Headshot damage -12% | R3 |
| Ammo pouch | Pouch | 4 | 2.000 | One spare magazine | R2 |
| Field dressing | Pouch | 8 | 4.000 | Restore 25 health once per life | R3 |
| Angled grip | Attachment | 12 | 6.000 | Vertical recoil -8%, aim speed -3% | R3 |
| Muzzle brake | Attachment | 14 | 6.500 | Sideways recoil -10%, louder shots | R3 |
| Long barrel | Attachment | 18 | 8.000 | Range +10%, weapon swap -5% | R3 |
| Weapon paint | Look | 1 | 900 | Appearance only | R2 |
| Character outfit | Look | 11 | 10.000 | Appearance only | R3 |

## 5. Hasil simulasi

- Swiftlet terbeli setelah sekitar 8 pertandingan.
- Swiftlet dan rifle tingkat 2 setelah 43 pertandingan, sekitar 7 jam.
- Ditambah rifle tingkat 3 setelah 162 pertandingan, sekitar 27 jam.
- Ditambah rifle tingkat 4 setelah 769 pertandingan, sekitar 128 jam.
- Isi Shop seluruhnya 267.400 Points. Pendapatan sampai pangkat puncak sekitar 288.600 Points.

Bot memperoleh dan membelanjakan Points dengan aturan yang sama.
