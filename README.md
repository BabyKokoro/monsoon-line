# Monsoon Line

FPS taktis offline untuk PC, dengan bot yang hidup seperti pemain. Game orisinal, dibuat dengan Godot 4.8 dan Blender.

![Lobby](design/preview/04_lobby.webp)

**[Mainkan di browser](https://babykokoro.github.io/monsoon-line/)** (Chrome atau Edge di PC)

Status: latihan melawan bot di Spice Depot, dengan C4 di dua lokasi. Lihat [Progress](docs/Progress.md).

## Isi

| Folder | Isi |
|---|---|
| `docs/` | Semua dokumen proyek |
| `data/` | Pangkat, title, senjata, harga, model recoil, dan tesnya |
| `game/trial/` | Isi yang hanya ada di versi trial |
| `characters/` | Pustaka karakter: semua karakter yang sudah jadi |
| `design/` | Logo, layar UI, render |
| `tools/blender/` | Skrip dan file model 3D |
| `tools/range/` | Lapangan tembak untuk mencoba recoil. Buka `index.html` |
| `tools/web/` | Pembuat versi PWA |
| `tools/dev/` | Pemasangan alat, pengambilan gambar, dan pengukuran |
| `game/` | Proyek Godot. Berisi latihan dan uji performa |

## Menjalankan tes

Perlu Python 3.10 atau lebih baru dan Node 20 atau lebih baru.

    sh data/run_tests.sh

## Menyiapkan alat

    sh tools/dev/setup.sh

Penjelasannya ada di [Tools](docs/Tools.md).

## Dokumen

[PRD](docs/PRD.md), [Flow](docs/Flow.md), [Design](docs/Design.md), [Progression](docs/Progression.md), [Economy](docs/Economy.md), [Combat](docs/Combat.md), [Bomb Mission](docs/Bomb_Mission.md), [AI Behavior](docs/AI_Behavior.md), [Architecture](docs/Architecture.md), [Schema](docs/Schema.md), [Rules](docs/Rules.md), [Test Plan](docs/Test_Plan.md), [Roadmap](docs/Roadmap.md), [Assets](docs/Assets.md), [Decisions](docs/Decisions.md), [Tools](docs/Tools.md), [Progress](docs/Progress.md)
