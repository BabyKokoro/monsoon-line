# Pustaka karakter

Semua karakter yang sudah jadi disimpan di sini sebagai aset proyek, termasuk yang sedang tidak dipakai di game.

| Id | Pihak | Nama | Status | Bisa dipisah per bagian | Mata hidup |
|---|---|---|---|---|---|
| `reef_balaclava` | Counter Terrorist | Belum ada | Diganti oleh `elias_marlow` | Tidak | Tidak |
| `ember_balaclava` | Terrorist | Belum ada | Diganti oleh `luo_tieshan` | Tidak | Tidak |
| `reid_hollis` | Counter Terrorist | Reid Hollis | Diganti oleh `reid_hollis_2` | Ya | Ya |
| `wei_zhentao` | Terrorist | Wei Zhentao | Diganti oleh `wei_zhentao_2` | Ya | Ya |
| `reid_hollis_2` | Counter Terrorist | Reid Hollis | Diganti oleh `reid_hollis_3` | Ya | Ya |
| `wei_zhentao_2` | Terrorist | Wei Zhentao | Diganti oleh `wei_zhentao_3` | Ya | Ya |
| `elias_marlow` | Counter Terrorist | Elias Marlow | Diganti oleh `elias_marlow_2` | Ya | Ya |
| `luo_tieshan` | Terrorist | Luo Tieshan | Diganti oleh `luo_tieshan_2` | Ya | Ya |
| `reid_hollis_3` | Counter Terrorist | Reid Hollis | Diganti oleh `reid_hollis_4` | Ya | Ya |
| `wei_zhentao_3` | Terrorist | Wei Zhentao | Diganti oleh `wei_zhentao_4` | Ya | Ya |
| `elias_marlow_2` | Counter Terrorist | Elias Marlow | Diganti oleh `elias_marlow_3` | Ya | Ya |
| `luo_tieshan_2` | Terrorist | Luo Tieshan | Diganti oleh `luo_tieshan_3` | Ya | Ya |
| `reid_hollis_4` | Counter Terrorist | Reid Hollis | Dipakai di game | Ya | Ya |
| `wei_zhentao_4` | Terrorist | Wei Zhentao | Diganti oleh `wei_zhentao_5` | Ya | Ya |
| `elias_marlow_3` | Counter Terrorist | Elias Marlow | Dipakai di game, karakter awal | Ya | Ya |
| `luo_tieshan_3` | Terrorist | Luo Tieshan | Diganti oleh `luo_tieshan_4` | Ya | Ya |
| `wei_zhentao_5` | Terrorist | Wei Zhentao | Dipakai di game | Ya | Ya |
| `luo_tieshan_4` | Terrorist | Luo Tieshan | Dipakai di game, karakter awal | Ya | Ya |

Setiap folder berisi model dekat, model jauh, tekstur tubuh, tekstur helm, dan foto (`picture.webp`). Keterangan lengkapnya ada di `characters.json`.

Aturan:

1. Karakter yang sudah disimpan tidak pernah ditimpa. Versi baru memakai id baru.
2. Setiap karakter baru disimpan di sini pada pull request yang sama.
3. Semua karakter memakai rangka tulang yang sama, sehingga animasi berlaku untuk semuanya.
4. Folder ini tidak ikut diunduh pemain. Game hanya memuat karakter yang sedang dipakai.

Perintah: `python3 tools/characters/library.py list`, `check`, `save <id> <team> [folder]`, dan `use <id> [folder]`. Folder dilihat dari `game/assets`. Dua karakter awal ada di `starters`.
