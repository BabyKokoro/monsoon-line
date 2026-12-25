# Flow: Monsoon Line (nama kerja)

Status: draf 0.4, mengikuti PRD.md 0.5. Diagram memakai Mermaid dan tampil otomatis di GitHub.

## 1. Tahapan proyek

```mermaid
flowchart TD
    A["Tahap 0: dokumen disetujui"] --> B["Tahap 1: uji performa dengan bentuk sederhana"]
    B --> C{"Target fps tercapai?"}
    C -- Tidak --> D["Turunkan renderer atau batas aset"]
    D --> B
    C -- Ya --> E["Tahap 2: gerak dan tembakan"]
    E --> F["Tahap 3: map abu-abu dan Team Deathmatch"]
    F --> G["Tahap 4: bot"]
    G --> H["Rilis R1: Match"]
    H --> I["Tahap 5: nickname, lobby, Points, Shop, pangkat"]
    I --> J["Rilis R2: Lobby"]
    J --> K["Tahap 6: bot persisten, clan, clan war, baret"]
    K --> L["Rilis R3: Living World"]
    L --> M["Tahap 7: aset akhir, suara, penyeimbangan"]
    M --> N["Versi pertama selesai"]
```

Aset akhir sengaja dibuat setelah sistemnya terbukti berfungsi, agar model tidak perlu dibuat ulang.

## 2. Alur setiap sesi

```mermaid
flowchart TD
    A["Baca Progress.md dan satu tugas"] --> B{"Ada di scope PRD?"}
    B -- Tidak --> C["Catat di Roadmap.md"]
    B -- Ya --> D["Tulis kriteria lulus"]
    D --> E["Kerjakan di branch baru"]
    E --> F["Jalankan tes otomatis"]
    F --> G{"Lulus?"}
    G -- Tidak --> E
    G -- Ya --> H["Buat pratinjau"]
    H --> I{"Pemilik setuju?"}
    I -- Revisi --> E
    I -- Setuju --> J["Merge dan perbarui Progress.md"]
```

## 3. Pembagian tugas GitHub

```mermaid
sequenceDiagram
    participant P as Pemilik proyek
    participant C as Claude
    participant G as GitHub
    P->>C: Pilih satu tugas
    C->>C: Terapkan patch dan jalankan tes
    C->>G: Commit, push, buka pull request
    G->>G: Jalankan tes otomatis
    G-->>P: Hasil tes dan pratinjau
    alt Perlu revisi
        P->>C: Catatan revisi
        C->>G: Commit perbaikan
    else Disetujui
        P->>G: Setujui dan merge ke main
    end
```

## 4. Alur game

```mermaid
flowchart TD
    A["Splash dan logo"] --> B["Loading screen"]
    B --> C{"Sudah punya profil?"}
    C -- Belum --> D["Create Nickname"]
    D --> E["Lobby"]
    C -- Sudah --> E
    E --> F["Inventory"]
    E --> G["Shop"]
    E --> H["Clan"]
    E --> I["Profile dan Ranking"]
    E --> S["Settings"]
    E --> J["Play"]
    J --> K["Ruang tunggu"]
    K --> L["Muat map"]
    L --> M["Pertandingan"]
    M --> N["Match Result dan Points"]
    N --> E
```

## 5. Siklus pemain dalam pertandingan

```mermaid
stateDiagram-v2
    [*] --> Muncul
    Muncul --> Terlindungi
    Terlindungi --> Aktif: waktu habis atau menembak
    Aktif --> Tereliminasi: kesehatan habis
    Tereliminasi --> Menunggu: skor lawan bertambah
    Menunggu --> Muncul: jeda selesai
    Aktif --> [*]: pertandingan berakhir
    Menunggu --> [*]: pertandingan berakhir
```

## 6. Cara bot mengambil keputusan

```mermaid
flowchart TD
    A["Melihat, mendengar, menerima laporan rekan"] --> B["Perbarui ingatan"]
    B --> C{"Musuh terlihat?"}
    C -- Ya --> D{"Kondisi aman?"}
    D -- Ya --> E["Menyerang sesuai kepribadian"]
    D -- Tidak --> F["Berlindung, isi ulang, panggil rekan"]
    C -- Tidak --> G{"Ada petunjuk baru?"}
    G -- Ya --> H["Selidiki lokasi perkiraan"]
    G -- Tidak --> I["Patroli atau ikuti tujuan tim"]
    E --> J["Bagikan informasi ke rekan"]
    F --> J
    H --> J
    I --> J
    J --> A
```

Siklus ini tidak perlu berjalan pada setiap frame. Keputusan bot dihitung berkala dan bergiliran agar CPU tidak terbebani.

## 7. Points dan kepemilikan item

```mermaid
flowchart TD
    A["Selesai bertanding"] --> B["Terima Points"]
    B --> C["Pilih item di Shop"]
    C --> D{"Sudah dimiliki?"}
    D -- Ya --> E["Tampilkan Owned"]
    D -- Belum --> F{"Points cukup?"}
    F -- Tidak --> G["Tampilkan kekurangan"]
    F -- Ya --> H["Konfirmasi pembelian"]
    H --> I["Kurangi Points dan simpan item bersamaan"]
    I --> J["Item permanen di Inventory"]
```

## 8. Clan

```mermaid
flowchart TD
    A["Buka Clan"] --> B{"Sudah punya clan?"}
    B -- Belum --> C["Lamar ke clan"]
    B -- Belum --> D["Buat clan dengan Points"]
    C --> E{"Clan menerima?"}
    E -- Tidak --> A
    E -- Ya --> F["Halaman clan"]
    D --> G["Undang bot"]
    G --> F
    B -- Sudah --> F
    F --> H["Clan war 5 lawan 5"]
    H --> I["Perbarui klasemen, Points, dan moral anggota"]
    I --> F
```

## 9. Kehidupan bot di luar pertandingan

```mermaid
flowchart TD
    A["Pemain kembali ke lobby"] --> B["Majukan waktu dunia"]
    B --> C["Tentukan bot yang online"]
    C --> D["Hitung hasil pertandingan antarbot"]
    D --> E["Perbarui EXP, pangkat, Points, dan statistik"]
    E --> F["Beli item, pindah clan, atau kirim pesan"]
    F --> G["Simpan data dunia"]
```

## 10. Pangkat dan title

```mermaid
flowchart TD
    A["Match Result"] --> B["Hitung EXP dan skor kelas senjata"]
    B --> C{"EXP cukup untuk naik?"}
    C -- Ya --> D["Naik pangkat"]
    D --> C
    C -- Tidak --> E{"Misi title selesai?"}
    E -- Tidak --> F["Simpan kemajuan"]
    E -- Ya --> R{"Pangkat cukup?"}
    R -- Tidak --> W["Waiting for rank"]
    W --> F
    R -- Ya --> G["Buka title berikutnya di jalur"]
    G --> H{"Ada hadiah?"}
    H -- Senjata --> I["Masuk Inventory, permanen"]
    H -- Baret --> J["Masuk koleksi baret"]
    H -- Efek saja --> K["Title siap dipakai"]
    I --> K
    J --> K
    K --> E
```
