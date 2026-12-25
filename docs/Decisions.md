# Decisions: Monsoon Line

| No. | Keputusan | Alasan |
|---|---|---|
| 1 | Game orisinal, bukan salinan | Bebas dikembangkan dan memiliki identitas sendiri |
| 2 | Godot 4.8 | Ringan untuk Ryzen 3 3250U, file scene berupa teks |
| 3 | Renderer Compatibility | GPU terintegrasi, dan satu-satunya pilihan untuk PWA |
| 4 | Pangkat menggantikan level | Permintaan pemilik proyek |
| 5 | Pangkat puncak sekitar 351 jam | Versi 122 jam dinilai terlalu cepat |
| 6 | Title perlu pangkat dan misi | Permintaan pemilik proyek |
| 7 | Hanya title tertinggi per jenis senjata yang berlaku | Permintaan pemilik proyek, sekaligus mencegah penumpukan efek |
| 8 | Recoil dapat dipelajari, spread tidak | Keahlian dihargai, tetapi peluru tidak pernah pasti kena |
| 9 | Hitscan, bukan peluru fisik | Map hanya 60 meter dan CPU terbatas |
| 10 | Satu mata uang, item permanen | Sederhana dan sesuai game offline |
| 11 | Tembakan diam dengan crosshair tepat harus kena | Uji pemilik proyek: rifle terasa meleset walau bidikan tepat. Penyebabnya sebaran tanpa membidik terlalu lebar |
| 12 | Semua senjata basic dimiliki sejak awal | Permintaan pemilik proyek. Shop berisi 39 senjata lain |
| 13 | Perbandingan SMG dan rifle diuji di 15 m, bukan 8 m | Setelah akurasi naik, keduanya 100% di 8 m sehingga tidak dapat dibandingkan |
| 14 | Game berbentuk PWA | Permintaan pemilik proyek. Dibuka lewat browser, dapat dipasang, tetap offline |
| 15 | Ekspor web tanpa thread | Tidak memerlukan pengaturan khusus di hosting. Konsekuensinya, game memakai satu inti CPU |
| 16 | Skrip penyimpanan offline dibuat sendiri | Skrip bawaan Godot gagal membuka alamat utama saat offline |
| 17 | Repositori dan versi web bersifat publik, tidak diperjualbelikan | Keputusan pemilik proyek |
| 18 | Hosting di GitHub Pages, branch `gh-pages` | Gratis untuk repositori publik dan memakai HTTPS |
| 19 | Pengaturan grafik bawaan: High | Laptop acuan mencapai 60 fps di semua pengaturan, batas dari layar |
| 20 | Bidikan kembali 0,2 detik setelah tembakan, bukan setelah jeda senjata | Tes pemain menemukan tembakan kedua Heron meleset walau crosshair tepat |
| 21 | Jongkok memakai tombol C | Ctrl+W menutup tab browser. Diganti oleh keputusan 22 |
| 22 | Jongkok memakai Ctrl | Permintaan pemilik proyek. Saat layar penuh, game mengunci Ctrl+W dan tombol sejenis. Di luar layar penuh, browser bertanya dahulu sebelum menutup |
| 23 | Semua tombol dapat diganti pemain | Permintaan pemilik proyek. Daftar tombol di menu diganti dengan ikon keyboard |
| 24 | Langkah kaki menjadi informasi utama, tanpa penunjuk di layar | Permintaan pemilik proyek. Arah, jarak, dinding, dan jenis lantai terdengar berbeda |
| 25 | Batas segitiga senjata orang pertama menjadi 21.000, badan karakter 12.000, senjata karakter 4.000 | Tangan dan bagian senjata yang bergerak perlu lebih rinci. Laptop acuan masih mencapai batas 60 fps pada uji pertama, dan perlu diuji ulang |
| 26 | Resolusi gambar 3D turun sendiri bila fps di bawah 50 | Tekstur 2K dan layar penuh menambah beban GPU |
| 27 | Rekaman suara hanya yang berlisensi CC0 | Repositori bersifat publik |
| 28 | File WAV disimpan langsung di Git, bukan Git LFS | Seluruh suara hanya 3,4 MB, dan CI tidak perlu mengunduh LFS |
| 29 | Senjata memakai nama asli dunia nyata. Warna, tanda, dan detailnya milik proyek | Permintaan pemilik proyek. Id data tidak berubah, jadi simpanan lama tetap terbaca. Bila suatu saat dijual, nama merek perlu ditinjau lagi |
| 30 | Peluru terbatas dan isi ulang otomatis saat magazen kosong | Permintaan pemilik proyek: 30/90, 6/24, 5/25, 12/24 |
| 31 | Headshot langsung menumbangkan, tetapi helm punya peluang menahan satu peluru lalu copot | Permintaan pemilik proyek. Peluang mengikuti jenis senjata, sniper selalu tembus |
| 32 | Tim Ember memakai helm baja, bukan tudung | Aturan helm harus berlaku untuk kedua tim, dan siluetnya tetap berbeda |
| 33 | Lima slot tetap, slot 6 hanya untuk C4 | Permintaan pemilik proyek |
| 34 | Nilai n/100 dihitung dari data senjata, tidak ditulis tangan | Kartu senjata tidak pernah berbeda dari kenyataan |
| 35 | Tidak ada friendly fire, tetapi teman tetap menghentikan peluru | Permintaan pemilik proyek. Pemain tetap perlu memilih posisi |
