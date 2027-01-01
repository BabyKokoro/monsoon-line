# Architecture: Monsoon Line

Status: draf 0.1. Engine Godot 4.8, GDScript.

## 1. Bagian sistem

```mermaid
flowchart TD
    D["Data JSON"] --> C["Core: aturan permainan"]
    C --> M["Match: pertandingan"]
    C --> L["Lobby: profil, Shop, clan"]
    M --> P["Actor: tubuh pemain dan bot"]
    I["Input pemain"] --> P
    B["Bot brain"] --> P
    P --> W["Weapon: tembakan dan recoil"]
    M --> V["Presentation: gambar, suara, UI"]
    L --> V
    L --> S["Save"]
    M --> S
    X["World sim: kehidupan bot"] --> L
```

## 2. Aturan ketergantungan

- `core` tidak memakai node, gambar, atau suara, sehingga dapat diuji tanpa layar.
- Pemain dan bot memakai `Actor` yang sama. Bedanya hanya pengirim perintah: keyboard atau bot brain.
- Bot brain hanya menerima hasil indra, bukan daftar pemain.
- UI membaca keadaan dan mengirim permintaan. UI tidak menghitung harga, EXP, atau title.

## 3. Susunan folder Godot

| Folder | Isi |
|---|---|
| `game/core/` | Aturan dan perhitungan: balistik, barang, skor, genggaman, luka |
| `game/player/` | Pemain: gerak, senjata di tangan, gambar tangan |
| `game/bots/` | Bot: otak, lengan, regu, jalan |
| `game/practice/` | Pertandingan di map: aturan, benda di lantai, granat, suara orang lain, efek |
| `game/perf/` | Gerak tubuh |
| `game/maps/` | Spice Depot |
| `game/ui/` | Layar dan HUD |
| `game/tests/` | Tes tanpa layar |
| `game/assets/` | Model, tekstur, suara |

### Lapisan

Tiga hal besar dipecah menjadi lapisan, satu file untuk satu tugas. Setiap lapisan hanya memakai lapisan sebelumnya, tidak pernah sebaliknya.

| Kelas | Lapisan dari bawah ke atas |
|---|---|
| `Bot` | `bot_base` dasar, `bot_feet` berjalan dan berlindung, `bot_senses` indra dan ingatan, `bot_aim` membidik dan menembak, `bot_hands` senjata di tangan, `bot_throws` granat, `bot_plan` rencana dan menjaga, `bot_duel` bertarung, `bot` keputusan |
| Otak tim bot | `bot_map` tempat dan jarak di map, `bot_guess` peta dugaan per tim, `bot_plays` lemparan bersama. Ketiganya dipegang `BotSquad`. Tujuan tim datang dari `MatchRules.orders()`, jadi mode baru cukup mengisi fungsi itu |
| `Weapons` | `weapon_looks` model, `weapon_bag` isi tas dan isi ulang, `weapon_fire` tembakan, `weapon_hand` pisau, granat, dan C4, `weapon_view` gerak kamera dan tangan, `weapons` gabungannya, `mimic_view` tangan dan senjata bot di POV ghost mode |
| `Effects` | `fx_base` dasar, `fx_glass` kaca, `fx_marks` bekas dan darah, `fx_fire` api, asap, dan ledakan, `effects` gabungannya |

### Bagian pertandingan

`Practice` menyatukan semuanya, dan setiap tugas punya bagian sendiri.

| Bagian | File | Tugas |
|---|---|---|
| `rules` | `match_rules` | Aturan mode: nama, waktu hidup lagi, tempat mulai, isi tas, jumlah orang. Mode baru, misalnya Team Deathmatch, cukup membuat aturan yang meneruskan kelas ini |
| `drops` | `drops` | Senjata dan C4 di lantai |
| `blasts` | `blasts` | Granat dan decoy |
| `ears` | `ears` | Suara orang lain |
| `crowd` | `crowd` | Orang lain di map, supaya tidak saling menembus |
| `smooth` | `smooth` | Menjaga fps |
| `jolt` | `jolt` | Cahaya tembakan dan guncangan layar |
| `page` | `web_page` | Hubungan dengan halaman browser |

## 4. Urutan satu frame

1. Baca perintah pemain dan bot.
2. Gerakkan actor pada langkah fisika tetap 60 kali per detik.
3. Proses tembakan dan kerusakan.
4. Perbarui skor dan kejadian.
5. Perbarui gambar, suara, dan UI.

## 5. Penyimpanan

Data disimpan ke file sementara, diperiksa, lalu mengganti file lama. Satu cadangan terakhir selalu ada, sehingga listrik padam tidak menghapus kemajuan.

### Pada PWA

- Simpanan berada di browser (IndexedDB), terpisah untuk setiap browser dan perangkat.
- Menghapus data situs juga menghapus kemajuan. Karena itu menu Settings harus memiliki **Export save** dan **Import save**.
- Seluruh file game disimpan pada pembukaan pertama, sekitar 54 MB.
- Browser membatasi fps sesuai layar, umumnya 60.
- Tombol Esc dipakai browser untuk melepas mouse, jadi menu jeda muncul saat mouse lepas.

## 6. Performa

| Bagian | Batas waktu per frame pada 60 fps |
|---|---|
| Gambar | 9,0 ms |
| Fisika dan gerak | 2,0 ms |
| AI | 3,0 ms |
| Lainnya | 2,0 ms |

Angka ini sasaran awal. Tahap 1 mengukurnya di Ryzen 3 3250U.
