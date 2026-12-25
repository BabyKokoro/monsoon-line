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
| 21 | Jongkok memakai tombol C | Ctrl+W menutup tab browser |
