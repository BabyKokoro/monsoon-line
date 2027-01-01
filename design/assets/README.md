# Katalog gambar

Gambar setiap karakter, senjata, perlengkapan, dan tempat di Spice Depot, diambil langsung dari model di dalam game. Latar karakter dan senjata transparan.

| Folder | Isi |
|---|---|
| `characters/<id>/hands` | Karakter dengan tangan kosong, 8 arah |
| `characters/<id>/armed` | Karakter dengan senjatanya, 8 arah |
| `weapons/<id>` | Senjata dan perlengkapan, 8 arah ditambah tampak atas dan bawah |
| `classes` | Lambang jenis senjata utama: rifle, smg, shotgun, sniper |
| `poses` | Pose badan dengan setiap senjata: terangkat, membidik, dan berlari. `heron_bolt` adalah tangan di tuas sniper dari mata pemain |
| `map` | Empat pandangan di setiap jalur |

`sheet.webp` di setiap folder memuat semua arah dalam satu lembar. Nama arah dilihat dari karakter atau penembaknya: `left` adalah sisi kirinya.

Buat ulang setelah model berubah atau bertambah: `sh tools/dev/catalog.sh`, atau satu saja dengan `sh tools/dev/catalog.sh reid_hollis`. Lambang jenis senjata: `python3 tools/textures/class_icons.py`.
