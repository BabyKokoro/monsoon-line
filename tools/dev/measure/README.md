# Alat ukur bot

Setiap alat memainkan pertandingan tanpa gambar dengan pemain buatan yang selalu bermain sama.

| Alat | Isi | Ringkasan |
|---|---|---|
| `match` (`../shots/match.gd`) | Kesulitan: kill dibagi mati pemain buatan | `matchsum.py` |
| `eyes` | Putaran penuh, scoping tanpa musuh, jalan keluar yang dilihat, granat yang mengenai rekan, duel lawan 1, 2, dan 3 | `eyesum.py` |
| `why` | Keadaan bot saat pemain buatan mulai membidiknya, dan saat ia mati | `whysum.py` |
| `start` | Beban prosesor di detik-detik pertama | |

```
sh tools/dev/measure/run.sh match <salinan repo> /tmp/hasil.txt 10 legend unreal
python3 tools/dev/measure/matchsum.py /tmp/hasil.txt
```

- `SEEDS="1 2 3"` memilih pertandingannya, `JOBS=2` banyaknya yang berjalan bersamaan.
- Untuk membandingkan dua versi, siapkan dua salinan repo yang sudah diimpor, lalu pakai seed yang sama. Skrip menaruh satu berkas sementara di `game/` salinan itu dan menghapusnya lagi.
- Hasil 30 menit naik turun sekitar 20%. Untuk menyimpulkan, pakai sekitar 90 menit per tingkat.
- Pertandingan dibuat pendek (10 menit) dan banyak. Pemain buatan kadang tersangkut di atas benda. Sejak PR 36 ia dikembalikan ke markas setelah 8 detik.
