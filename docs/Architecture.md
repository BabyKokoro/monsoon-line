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
| `game/core/` | Ballistics, progression, economy, clan |
| `game/match/` | Skor, waktu, respawn, mode |
| `game/actor/` | Gerak, kesehatan, senjata yang dipegang |
| `game/ai/` | Indra, ingatan, keputusan, navigasi |
| `game/world/` | Dunia bot, jadwal, clan war |
| `game/ui/` | Layar dan HUD |
| `game/maps/` | Spice Depot |
| `game/assets/` | Model, tekstur, suara |
| `game/tests/` | Tes tanpa layar |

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
