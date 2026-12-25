# Rules: Monsoon Line

## Scope

- Satu sesi mengerjakan satu tugas.
- Ide baru masuk Roadmap.md dan menunggu persetujuan pemilik proyek.

## Kode

- GDScript memakai tipe eksplisit. Nama file dan fungsi `snake_case`, nama kelas `PascalCase`.
- Nama kode dan teks dalam game berbahasa Inggris. Dokumen berbahasa Indonesia.
- Tidak ada angka permainan di dalam kode. Semua berasal dari `data/`.
- Acak selalu memakai generator dengan seed agar tes dapat diulang.

## Keadilan bot

- Bot tidak mengetahui apa pun di luar indranya.
- Bot memakai fungsi gerak, tembak, harga, dan title yang sama dengan pemain.

## Orisinalitas

- Contoh dari game lain hanya menjadi daftar fungsi atau referensi mekanik umum.
- Nama senjata, map, tim, dan item adalah buatan sendiri.

## Git

- `main` selalu dapat dijalankan.
- AI membuat branch, commit, dan pull request. Pemilik proyek yang melakukan merge.
- Pesan commit singkat dalam bahasa Inggris, misalnya `feat: add recoil model`.
- Pull request berisi: tujuan, perubahan, hasil tes, pratinjau.
- Jangan pernah commit password, token, atau file pribadi.
