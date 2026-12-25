# Schema: Monsoon Line

Status: draf 0.1.

## 1. Data permainan (hanya dibaca)

| File | Isi |
|---|---|
| `data/items.json` | `points`, `shop_rank_by_tier`, `weapons[]`, `gear[]` |
| `data/progression.json` | `ranks[]`, `apex`, `exp`, `titles[]` |

### Senjata

| Kolom | Arti |
|---|---|
| `id`, `name`, `class`, `slot`, `tier` | Identitas |
| `source` | `start`, `shop`, `title`, atau `mode` |
| `damage`, `head`, `pellets` | Kerusakan, pengali kepala, jumlah butir |
| `rpm`, `magazine`, `reload` | Laju, isi magazen, detik isi ulang |
| `recoil_up`, `recoil_side`, `settle_shots` | Derajat naik, derajat samping, peluru sampai stabil |
| `spread_ads`, `spread_hip`, `spread_move`, `bloom` | Kerucut dalam derajat |
| `recovery` | Kecepatan kembali per detik |
| `range_near`, `range_far`, `damage_far` | Penurunan kerusakan terhadap jarak |

### Title

`id`, `path`, `weapon_type`, `order`, `requires.rank`, `requires.previous`, `requires.missions[]`, `effects_percent`, `reward`.

## 2. Data simpanan

Satu file `save.json` per profil.

| Bagian | Kolom |
|---|---|
| `meta` | `version`, `created`, `world_day`, `seed` |
| `player` | `nickname`, `exp`, `points`, `owned[]`, `loadout`, `mission_progress{}`, `titles[]`, `shown_title`, `beret`, `clan_id`, `stats{}` |
| `bots[]` | Kolom `player`, ditambah `personality`, `skill`, `schedule`, `opinions{}`, `habits{}` |
| `clans[]` | `id`, `name`, `leader`, `members[]`, `rating`, `season_points`, `morale{}` |
| `season` | `number`, `day`, `fixtures[]`, `results[]`, `apex_holder` |
| `settings` | Sensitivitas, tombol, suara, grafik |

## 3. Aturan

- Pangkat dihitung dari `exp`, tidak disimpan, agar keduanya tidak pernah berbeda.
- `points` tidak boleh negatif. Pembelian mengurangi Points dan menambah item dalam satu langkah.
- `owned[]` berisi `id` unik.
- Title hanya masuk `titles[]` jika pangkat, misi, dan title sebelumnya terpenuhi.
- Setiap perubahan bentuk data menaikkan `version` dan menyertakan fungsi pemindah data lama.
