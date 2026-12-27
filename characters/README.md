# Pustaka karakter

Semua karakter yang sudah jadi disimpan di sini sebagai aset proyek, termasuk yang sedang tidak dipakai di game.

| Id | Pihak | Nama | Status | Bisa dipisah per bagian | Mata hidup |
|---|---|---|---|---|---|
| `reef_balaclava` | Counter Terrorist | Belum ada | Disimpan | Tidak | Tidak |
| `ember_balaclava` | Terrorist | Belum ada | Disimpan | Tidak | Tidak |
| `reid_hollis` | Counter Terrorist | Reid Hollis | Diganti oleh `reid_hollis_2` | Ya | Ya |
| `wei_zhentao` | Terrorist | Wei Zhentao | Diganti oleh `wei_zhentao_2` | Ya | Ya |
| `reid_hollis_2` | Counter Terrorist | Reid Hollis | Dipakai di game | Ya | Ya |
| `wei_zhentao_2` | Terrorist | Wei Zhentao | Dipakai di game | Ya | Ya |

Setiap folder berisi model dekat, model jauh, tekstur tubuh, tekstur helm, dan foto (`picture.webp`). Keterangan lengkapnya ada di `characters.json`.

Aturan:

1. Karakter yang sudah disimpan tidak pernah ditimpa. Versi baru memakai id baru.
2. Setiap karakter baru disimpan di sini pada pull request yang sama.
3. Semua karakter memakai rangka tulang yang sama, sehingga animasi berlaku untuk semuanya.
4. Folder ini tidak ikut diunduh pemain. Game hanya memuat karakter yang sedang dipakai.

Perintah: `python3 tools/characters/library.py list`, `check`, `save <id> <team>`, dan `use <id>`.
