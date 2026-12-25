# Instruksi untuk AI pembuat kode

Dokumen ini mengatur AI yang mengerjakan repositori, bukan bot di dalam game. Perilaku bot ada di `docs/AI_Behavior.md`.

## Urutan kerja

1. Baca `docs/Progress.md`, lalu ambil satu tugas dari `docs/Roadmap.md`.
2. Pastikan tugas ada di scope `docs/PRD.md`. Jika tidak, catat di Roadmap dan tanyakan.
3. Tulis kriteria lulus sebelum mengubah kode.
4. Kerjakan di branch `feat/`, `fix/`, atau `docs/`. Jangan commit langsung ke `main`.
5. Jalankan `sh data/run_tests.sh`, ditambah tes Godot setelah tersedia.
6. Buat pratinjau: screenshot, render, atau video pendek.
7. Perbarui `docs/Progress.md`, lalu buka pull request. Pemilik proyek yang melakukan merge.

## Batas

- Angka permainan hanya diubah di `data/build_*.py`. File `.json` adalah hasil, jangan disunting langsung.
- Jangan mengubah tes agar lulus. Perbaiki penyebabnya, atau jelaskan mengapa tesnya keliru.
- Jangan memakai nama, map, model, suara, atau tata letak dari game lain.
- Aset luar harus tercatat di `docs/Assets.md` beserta lisensinya.
- Jangan melaporkan sesuatu berhasil jika belum dijalankan.
