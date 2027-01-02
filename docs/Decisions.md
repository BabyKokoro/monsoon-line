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
| 36 | Suara tembakan memakai Free Firearm Sound Library (CC0), bukan aset dari game lain | Rekaman asli dari lima senjata yang dekat, dan lisensinya bebas dipakai di repositori publik |
| 37 | Helm yang menahan peluru berdenging hanya di telinga pemakainya | Permintaan pemilik proyek. Penembak mendengar benturan tumpul biasa |
| 38 | Klik kanan pisau adalah tusukan lurus: dua kali kerusakan tebasan, lalu jeda 1 detik | Permintaan pemilik proyek. Dua kali lipat dipilih agar jeda panjangnya sepadan, dan angkanya ada di `data/build_items.py` |
| 39 | Tubuh jatuh dengan simulasi 15 titik buatan sendiri, bukan ragdoll bawaan Godot | Lebih ringan untuk 2 inti CPU, dan selalu berhenti dalam 4 detik |
| 40 | Hanya senjata utama dan sekunder yang bisa dibuang dengan G. Senjata di lantai terambil sendiri bila slotnya kosong | Permintaan pemilik proyek. Senjata di lantai menyimpan sisa pelurunya dan hilang setelah 45 detik. C4 ikut bisa dibuang saat mode Bomb dibuat |
| 41 | Jongkok di udara mengangkat kaki 35 cm | Permintaan pemilik proyek: Ctrl dan lompat harus bisa bersamaan |
| 42 | Karakter di luar layar diperbarui setiap tiga frame | Uji performa menunjukkan CPU yang membatasi fps |
| 43 | Tangan orang pertama adalah satu model lengan bertulang. Genggaman tiap senjata dihitung: jari menutup sampai menyentuh bagian yang dipegang | Pemilik proyek melihat tangan yang memegang angin dan pisau yang menembus telapak. Dengan cara ini tangan benar-benar berpindah ke magazen, tuas, dan peluru |
| 44 | Pisau: tebasan 25 dari depan dan 40 dari belakang, tusukan 75 dan 100. Kepala selalu tumbang, kepala berhelm tidak pernah | Permintaan pemilik proyek. Menggantikan angka pada keputusan 38 |
| 45 | Senjata di lantai diambil dengan E sambil diarahkan, dan bertukar bila slotnya terisi | Permintaan pemilik proyek. Menggantikan cara ambil pada keputusan 40 |
| 46 | M67 meledak 1,8 detik setelah dilempar | Pemilik proyek merasa terlalu lama. Sumbu asli 4 sampai 5 detik terasa lambat dalam pertandingan pendek |
| 47 | Shotgun 9 butir x 15 dengan pola lebih rapat, melemah mulai 5 m | Pemilik proyek tidak merasakan kerusakan dekat. Kini satu tembakan menumbangkan sampai 5 m, tetapi di 12 m tetap lemah |
| 48 | Jongkok setelah melompat tidak mengurangi kecepatan lari | Permintaan pemilik proyek. Lambat hanya bila sudah jongkok sebelum melompat |
| 49 | Muncul kembali 3 detik, kebal 2 detik atau sampai menembak. Team Deathmatch di markas sendiri, Deathmatch di titik jauh dari musuh. Batas 60/120/240 eliminasi atau 8/15 menit dipilih di pra-pertandingan | Permintaan pemilik proyek, dikerjakan pada Tahap 3 |
| 50 | Gambar acuan dari pemilik proyek hanya menunjukkan tingkat rincian dan gaya. Karakter dan senjata tetap dirancang sendiri | Sesuai batas proyek: tidak memakai model dari karya lain |
| 51 | Rekaman CC BY boleh dipakai bila pembuatnya disebut di halaman muat (Credits) dan di `docs/Assets.md` | Rekaman kaca pecah yang bagus tidak tersedia dengan lisensi CC0. Melonggarkan keputusan 27 |
| 52 | Peluru sniper menembus. Sniper awal: orang kedua 70%, orang ketiga tidak kena. Dua sniper terkuat: semua 100% | Permintaan pemilik proyek |
| 53 | Pisau pada helm tidak mengurangi HP. Tebasan menggores, tusukan melepas helm | Permintaan pemilik proyek. Mengubah bagian helm pada keputusan 44 |
| 54 | Glock dipegang dua tangan, telapak kiri menopang magazen dari bawah | Permintaan pemilik proyek. Menggantikan pegangan satu tangan |
| 55 | Luka dan goresan digambar di pakaian dan helm karakter, bukan ditempel sebagai benda | Tetap menempel saat tubuh bergerak atau jatuh, dan tidak menambah draw call |
| 56 | Dasar permainan disempurnakan dahulu dalam empat bagian: A senjata dan efek, B tampilan layar, C bangunan, D karakter dan training. Setiap bagian yang disetujui menjadi standar tertulis | Permintaan pemilik proyek, supaya senjata, map, dan animasi baru nanti punya contoh yang jelas |
| 57 | Ghost mode punya kamera belakang dan kamera terbang bebas, hanya di training | Permintaan pemilik proyek |
| 58 | Enter di inventory langsung memakai pilihan. Di pertandingan nanti berlaku pada hidup berikutnya | Permintaan pemilik proyek untuk training |
| 59 | Tepi map hanya menahan karakter. Peluru, granat, utility, dan senjata yang dibuang menembusnya | Permintaan pemilik proyek |
| 60 | Saat terkena flash, pemain hanya melihat layar putih. Lengan di depan mata terlihat oleh orang lain saja | Permintaan pemilik proyek |
| 61 | Tebasan pertama menggores helm, tebasan kedua melepasnya. Tusukan langsung melepas. HP tetap utuh | Permintaan pemilik proyek. Melengkapi keputusan 53 |
| 62 | Inventory punya satu tombol: Enter untuk konfirmasi. Menutup tanpa Enter membatalkan pilihan | Permintaan pemilik proyek. Menggantikan tiga tombol lama |
| 63 | Pilihan inventory berlaku langsung di training, pada hidup berikutnya di Team Deathmatch, Deathmatch, dan mode lain, dan pada ronde berikutnya di Bomb | Permintaan pemilik proyek. Mengubah keputusan 58 |
| 64 | Musuh tampil di minimap hanya saat dilihat teman atau sesaat setelah menembak | Disetujui pemilik proyek. Mata pemain sendiri tidak dihitung, jadi minimap tetap memberi kabar baru |
| 65 | Assist dihitung mulai 35 kerusakan pada hidup yang sama | Goresan kecil tidak seharusnya dihitung sebagai bantuan |
| 66 | Daftar kill memakai siluet hitam di atas pelat terang. Baris milik pemain diberi bingkai | Permintaan pemilik proyek, disesuaikan supaya terbaca di latar gelap |
| 67 | Keahlian bot naik bersama pangkat, tetapi bot pangkat rendah tetap cerdik. Yang utama, bot terasa hidup | Permintaan pemilik proyek |
| 68 | Pengaturan Ultra menjadi patokan fps | Pemilik proyek selalu bermain di Ultra |
| 69 | Hidup lagi setelah 5 detik, bukan 3. Selama menunggu, senjata bisa diganti dengan T | Permintaan pemilik proyek. Mengubah keputusan 49 |
| 70 | Saat tumbang, pemain melihat tubuhnya sendiri jatuh dari luar, bersama panel pembunuh dan daftar kerusakan | Permintaan pemilik proyek |
| 71 | Kamera saat tumbang tetap di tubuh pemain | Menoleh ke pembunuh akan membocorkan posisinya. Disetujui pemilik proyek |
| 72 | Peluru menembus jendela dan memecahkan kacanya. Loft dan Yard boleh saling menembak lewat jendela | Disetujui pemilik proyek |
| 73 | Semua tusukan ke tubuh terdengar kering, juga ke tubuh di lantai | Permintaan pemilik proyek |
| 74 | Minimap selalu menghadap utara | Permintaan pemilik proyek |
| 75 | Angka fps kecil tampil di kiri bawah selama bermain | Permintaan pemilik proyek |
| 76 | Pintu dirinci seperti pintu sungguhan, tidak memakai papan yang sama dengan peti | Permintaan pemilik proyek |
| 77 | Granat tidak melukai rekan, hanya mengguncang. Flash, smoke, dan decoy memengaruhi rekan | Permintaan pemilik proyek. Mengubah aturan flash yang dulu hanya mengenai lawan |
| 78 | Tidak ada pengurangan skor karena granat | Rekan tidak bisa tumbang oleh granat rekan |
| 79 | Bot boleh melempar utility sebelum melihat musuh, menghindari granat, dan memalingkan muka dari flash | Permintaan pemilik proyek. Rinciannya di AI_Behavior bagian 4a |
| 80 | Versi uji coba tayang di folder `test/` sebelum merge. Merge memperbarui game utama secara otomatis | Permintaan pemilik proyek |
| 81 | Nama karakter mengikuti latar cerita: negara lahir, tempat tinggal, dan kesatuan. Akan ada karakter khas Indonesia. Dibahas bersama sebelum dipakai | Permintaan pemilik proyek |
| 82 | Karakter dirancang per bagian: kepala, helm, kacamata, baju, rompi, tangan, ban pangkat, celana, sepatu. Setiap bagian dan gabungannya bisa diperiksa di model viewer | Permintaan pemilik proyek |
| 83 | Mayat hilang saat orangnya hidup lagi. Di mode Bomb mayat tinggal sampai ronde berikutnya | Permintaan pemilik proyek |
| 84 | Layar muat game berisi logo dan karakter. Layar muat map tetap seperti sekarang | Permintaan pemilik proyek |
| 85 | Training membebaskan semua senjata, pisau, granat, dan utility | Permintaan pemilik proyek |
| 86 | Ada sesi khusus untuk menyesuaikan nilai senjata sebelum rilis | Permintaan pemilik proyek |
| 87 | Layar penuh diingat. Aplikasi terpasang langsung penuh, tab browser mulai penuh pada klik pertama | Permintaan pemilik proyek, dibatasi aturan browser |
| 88 | Tetap memakai Godot, bukan Three.js | Tabrakan, animasi, suara, input, dan ekspor Windows sudah tersedia, dan pindah berarti menulis ulang |
| 89 | Karakter yang jauh digambar dari salinan ringan. Saat laptop kewalahan, Ultra mengurangi kehalusan tepi dulu, baru ukuran gambar | Menjaga fps Ultra tanpa membuat gambar buram |
| 90 | Usulan latar cerita: Reid Hollis, lahir di Darwin, Australia, dari Reef Strike Regiment, dan Wei Zhentao, lahir di kota pelabuhan pesisir Tiongkok, dari Ember Syndicate. Kedua kesatuan fiktif dan tidak terkait negara mana pun | Pemilik proyek: fiktif tetapi terinspirasi dunia nyata, CT bukan dari Indonesia, Terrorist dari Tiongkok. Nama masih bisa diganti |
| 91 | Kesatuan Indonesia dibuat sendiri nanti, terinspirasi pasukan khusus Indonesia, dan dibahas dulu | Permintaan pemilik proyek |
| 92 | Lambang dipahat dan dirender dalam bentuk 3D, bukan gambar kartun, dan seluruh isinya berada di dalam bingkai perisai | Permintaan pemilik proyek |
| 93 | Kedua karakter memakai tubuh dengan ukuran yang sama. Hanya kepala yang mengikuti orangnya | Tidak ada pihak yang lebih mudah ditembak |
| 94 | Batas model dekat naik dari 12.000 menjadi 16.000 segitiga (mata, senjata, dan helm dihitung sendiri), dan salinan ringan dipakai mulai 11 m, bukan 13 m | Bagian terpisah yang rinci membutuhkan lebih banyak bentuk. Jumlah titik yang digerakkan dalam permainan tetap turun |
| 95 | Mata bot berkedip dan melihat ke arah yang benar-benar diperhatikan. Mata bergerak dulu, lalu kepala | Permintaan pemilik proyek |
| 96 | Gambar hanya dikecilkan jika kartu grafis yang kewalahan. Waktu CPU dan GPU tampil di sebelah angka fps | Mengecilkan gambar tidak membantu saat prosesor yang lambat |
| 97 | Bot yang buta tidak berdiri diam. Bot mengingat keadaan sebelum flash dan mencari tempat berlindung | Permintaan pemilik proyek. Rinciannya di AI_Behavior bagian 4b |
| 98 | Semua karakter yang sudah jadi disimpan sebagai aset di `characters/` dan tidak pernah ditimpa. Dua karakter awal ikut disimpan supaya bisa dipakai lagi | Permintaan pemilik proyek |
| 99 | Nama, cerita, dan kesatuan Reid Hollis dan Wei Zhentao ditetapkan. Masker taring dipertahankan | Disetujui pemilik proyek |
| 100 | Granat hanya membuat rekan goyah sekitar setengah detik, tanpa merunduk, menutup wajah, atau terhuyung | Pemilik proyek menilai reaksi sebelumnya berlebihan |
| 101 | Istilahnya Character: orang yang berbeda, punya nama dan cerita. Skin berarti orang atau senjata yang sama dengan warna atau pakaian lain | Dibahas dengan pemilik proyek |
| 102 | Pemain dan bot baru mulai dengan dua karakter awal, senjata default, M67, smoke, flash, dan decoy. Reid, Wei, dan karakter lain dijual di Shop | Permintaan pemilik proyek |
| 103 | Karakter hanya berbeda penampilan, tanpa tambahan HP atau kecepatan | Disetujui pemilik proyek |
| 104 | Versi trial adalah mode pengembang: semua terbuka, ada Fighters, ghost mode, dan Graphics check. Semua itu tidak ikut masuk ke versi utama, yang hanya berisi hal yang siap dimainkan | Permintaan pemilik proyek |
| 105 | Batas fps 30, 60, 120, atau Off di menu | Permintaan pemilik proyek |
| 106 | Menu Esc punya Exit Game dengan konfirmasi. Tab browser hanya bisa ditutup oleh pemain, jadi di sana tampil layar penutup | Permintaan pemilik proyek, dibatasi aturan browser |
| 107 | Bot memutari orang yang menghalangi. Jika tidak ada ruang, bot mencoba sisi lain, lalu berbalik | Permintaan pemilik proyek |
| 108 | Setiap bagian karakter harus menempel. Ekspor berhenti jika ada bagian yang mengawang | Laporan pemilik proyek: pisau, gagang ransel, dan mikrofon |
| 109 | Inspect senjata dengan tombol Alt, dibuat bersama bagian Body dan pilihan senjata di Fighters | Permintaan pemilik proyek |
| 110 | Cahaya map dan langit tetap tidak dikompres. Kompresi BC7 dicoba lalu dibatalkan | Satu gambar menjadi 2776 ms, dari 538 ms, pada penggambar perangkat lunak. Manfaatnya di GPU asli belum terbukti |
| 111 | Senjata di tangan dan karakter memakai penyaring tekstur biasa, bukan anisotropic | Biaya menggambar senjata turun 20 sampai 35% pada penggambar perangkat lunak, dan beda gambarnya di bawah 0,1% piksel layar |
| 112 | Semua karakter memegang senjata dengan pegangan yang sama seperti tangan pemain | Satu sumber pegangan untuk pemain, Fighters, dan nanti bot |
| 113 | Satu tubuh berkaus dan bercelana pendek untuk semua karakter, hanya warna kulitnya yang berbeda. Bagian tubuh baru terlihat jika pakaian di atasnya dilepas | Ukuran badan semua karakter sama, dan kulit tidak menembus kain |
| 114 | Dua karakter awal bernama Elias Marlow (Counter Terrorist) dan Luo Tieshan (Terrorist). Keduanya masuk ke versi utama | Disetujui pemilik proyek, 29 Desember 2026 |
| 115 | Pemain baru dan bot hidup yang baru mulai sebagai Elias atau Luo, sesuai pihaknya (`People.starter`). Reid dan Wei nanti dibeli di Shop | Permintaan pemilik proyek |
| 116 | Fokus ke PC dulu. Versi mobile dikerjakan nanti | Permintaan pemilik proyek |
| 117 | Inspect dengan durasi 3,6 detik sudah pas. Gerakannya diperbaiki pada sesi tersendiri: setiap senjata punya gerak sendiri, tangan kiri ikut memegang pisau, dan lengan tidak meliuk | Permintaan pemilik proyek |
| 118 | Sebagian pose Holds di Fighters perlu disesuaikan, tetapi tidak mendesak | Masukan pemilik proyek |
| 119 | Usulan kerja sama dengan AI lain: AI gambar membuat konsep karakter (depan, samping, belakang), corak kain, lambang, dan cerita. Alat 3D membuat benda kaku. Tubuh, rangka, mata, pakaian, pemasangan, dan tes dikerjakan di repo ini. Dicoba dulu dengan satu karakter | Usulan, belum diputuskan pemilik proyek |
| 120 | Alat bantu pengembangan disimpan di `tools/dev` dan dijelaskan di `docs/Tools.md` | Supaya sesi kerja baru dapat langsung melanjutkan |
| 121 | Kaki dihitung setiap gambar sampai 34 m, sebelumnya 17 m. Jika CPU lambat, batasnya 20 m, sebelumnya 8 m | Jalan yang patah-patah lebih mengganggu daripada tambahan sekitar 0,13 ms CPU untuk sembilan orang (diukur di Linux tanpa browser) |
| 122 | Bot dan pemain memakai kecepatan yang sama: 4,8 m/detik tanpa Shift, 2,4 dengan Shift, dan 2,0 jongkok, dikalikan berat senjata (`move_speed` di `data/build_items.py`). Angkanya dipindahkan ke `data/` | Disetujui pemilik proyek, 30 Desember 2026. Dikerjakan pada PR gerak dan efek |
| 123 | Menyamping 90% dari kecepatan maju, mundur tetap 100%. Pinggul berputar jauh kurang dari 54 derajat dan langkah menyamping diperpanjang. Batas bunyi langkah keras ikut diturunkan dari 3,4 m/detik | Permintaan pemilik proyek. Tanpa batas baru, M249 yang berlari menyamping (3,37 m/detik) hampir tak terdengar |
| 124 | Tata letak Spice Depot mengikuti denah bernomor di `design/map/spice_depot_plan.webp`. Nomor 20 dihapus. Nomor 44 (deretan tong) dipindah ke dekat nomor 39 (rumah derek), tidak di depan pintunya yang menghadap utara | Permintaan pemilik proyek |
| 125 | Pada Update 3, C4 hanya bisa dipasang di Training, tanpa hitung mundur dan penjinakan | Disetujui pemilik proyek. Mode Bomb tetap setelah R3 |
| 126 | Karakter buatan GPT ditunda sampai pemilik proyek mengirim filenya | Permintaan pemilik proyek. Baru bagian kepala yang dikerjakan |
| 127 | Lengan orang pertama paling banyak 6.500 segitiga, dan setiap senjata di tangan 6.000. Segitiga yang tertutup benda lain dibuang lebih dulu (`tools/meshes`) | Mengganti batas senjata pada keputusan 25. Lengan dan senjata hanya menutup sekitar 9,5% layar tetapi berisi 30 ribu segitiga, dan sepertiganya tidak pernah terlihat |
| 128 | Pergelangan tidak boleh menekuk lebih dari 30 derajat pada semua pegangan di Fighters. Tes bermain memeriksanya | Permintaan pemilik proyek. Sebelumnya pistol 66, pisau 68, shotgun 50, dan sniper 48 derajat. Siku juga tidak boleh menempel di badan |
| 129 | Perbaikan bentuk kecil pada karakter yang sudah jadi dikerjakan langsung pada filenya (`tools/blender/mend_arms.py`) dan disimpan dengan id baru | Teksturnya tetap sama, jadi tidak perlu bake ulang yang lama |
| 130 | Kedua tangan pistol memegang seperti penembak sungguhan: telapak kanan di belakang gagang, jempol kanan menempel di rangka, jempol kiri lurus di sisi gagang, dan telapak kiri tetap menopang magazen (keputusan 54). Pistol berada di kanan bawah layar | Permintaan pemilik proyek. Jempol dulu menekuk pada poros yang salah, sehingga mencuat seperti kait. Tangan dan pistol sekarang menutup 4,2% layar (dulu 7,9%), dan saat membidik 8,2% (dulu 11,8%) |
| 131 | Pergelangan orang pertama paling banyak menekuk 38 derajat, dan 46 derajat saat membidik. Selebihnya siku yang mengikuti tangan. Tes bermain memeriksanya saat diam dan selama isi ulang | Permintaan pemilik proyek. Isi ulang shotgun dulu menekuk 77 derajat |
| 132 | Ban pangkat adalah satu lingkaran tersendiri yang mengikuti lengan atas, dengan sedikit jarak dari baju | Permintaan pemilik proyek. Dulu ban ikut titik-titik kain, sehingga putus, molor, dan tampak menyatu dengan baju |
| 133 | Pinggul berputar paling banyak 29 derajat saat menyamping (dulu 54), kaki melangkah lebih lebar, dan badan sedikit turun | Rincian dari keputusan 123 |
| 134 | Kilat laras tipis, tembus pandang, dan hilang dalam sekitar 0,04 detik: inti kecil yang terang, sinar-sinar gas, dan semburan pendek ke depan (`shaders/flash.gdshader`). Cahayanya mengenai map, senjata, dan tangan | Permintaan pemilik proyek: lebih terasa dan cahayanya wajar, tetapi sasaran tetap terlihat |
| 135 | Lubang peluru lebih besar, bertepi timbul, dan dikelilingi jelaga. Darah terlempar ke arah tembakan dan meninggalkan jejak di lantai di belakang tubuh | Permintaan pemilik proyek |
| 136 | Bot berlari secepat pemain. Satu dari empat bot berjalan pelan seperti dengan Shift, dan langkahnya juga pelan | Akibat keputusan 122 |
| 137 | Kilat laras dan cahayanya terlihat oleh semua orang. Pemain dan bot memakai efek yang sama (`MuzzleFire` dan `Effects.muzzle`), dan bot yang melihat kilat tahu arah penembaknya | Permintaan pemilik proyek. Bot mulai menembak pada Update 3 (2D2) |
| 138 | Tong nomor 44 berdiri rapat di sisi barat rumah derek. Halaman timur sekarang lebih terbuka daripada halaman barat, karena kelompok peti barat (nomor 19) tetap ada | Pelaksanaan keputusan 124. Tes map: spawn tetap tidak saling terlihat dan jarak semua jalur tidak berubah |
| 139 | Bot berlari memang sulit dibidik, dan bot yang berjalan pelan lebih mudah. Tebal kilat laras sudah pas | Penilaian pemilik proyek pada uji main PR 19 |
| 140 | File besar versi web dikirim dalam potongan 8 MB yang dinamai menurut isinya dan disimpan oleh layar awal. Service worker hanya menyimpan file kecil. Layar awal menanyakan `version.txt` langsung ke server, dan nomor versi tampil di layar awal dan di menu | Pemilik proyek tertahan di versi lama. Unduhan 96 MB yang terputus membuat pengecekan browser mengantre, lalu game membuka versi lama tanpa pesan. Potongan ini juga menjauhkan game dari batas 100 MB per file di GitHub |
| 141 | Update 3 dibagi dua PR: dulu bot yang bertarung, lalu pasang C4 di Training | Supaya setiap bagian bisa diuji sendiri |
| 142 | Setiap bot membidik dengan popor di bahu, siku turun, dan kepala menunduk ke bidikan. Badannya berdiri menyerong ke kanan seperti penembak sungguhan | Posenya dihitung dengan batas pergelangan 30 derajat, sama seperti pegangan lain |
| 143 | Saat melempar, lengan segaris dari bahu sampai jari, tangan kiri ditarik ke samping badan, dan kaki kiri melangkah. Pergelangan menekuk paling banyak 12 derajat | Permintaan pemilik proyek: pose lama melengkung ke atas dan tidak natural |
| 144 | Keahlian bot (Easy, Normal, Hard) hanya mengubah reaksi, kontrol recoil, goyangan bidikan, jeda tembakan, dan ketepatan lemparan. Angkanya di `data/build_items.py` (blok `BOTS`), sifat bot di blok `TEMPERS` | Aturan di AI_Behavior bagian 5. Pemain yang berdiri diam 14 m di depan satu bot bertahan sekitar 3, 2, dan 1,3 detik. Pemain yang berlari ke kiri dan kanan bertahan jauh lebih lama |
| 145 | Bot membiarkan pemain selama 1,5 detik setelah pemain hidup lagi, kecuali pemain menembak lebih dulu. Bot sendiri hidup lagi di sisi timnya, jauh dari musuh dan tidak terlihat. Saat latihan dimulai, kedua tim berangkat dari ujungnya masing-masing | Tidak ada yang langsung mati saat muncul |
| 146 | Granat musuh melukai pemain. Granat teman hanya mengguncang, tetapi flash teman tetap bisa membutakan, dan nama pelemparnya muncul di layar | Lanjutan aturan tanpa friendly fire |
| 147 | Dua dari sembilan bot membawa shotgun, satu di setiap tim | Pertarungan jarak dekat terasa berbeda |
| 148 | Setelah hidup lagi, pemain dan bot kebal 1 detik penuh, juga kalau menembak. Badannya tembus pandang dan berkedip. Bot tidak menembak orang yang sedang berkedip. Mengganti keputusan 49 dan 145 soal kebal | Permintaan pemilik proyek: ada keuntungan bagi yang baru hidup jika musuh menyerbu markasnya |
| 149 | Training: senjata langsung berganti dari Inventory. Di mode lain baru berganti di kehidupan berikutnya | Permintaan pemilik proyek |
| 150 | Tingkat Expert di atas Hard. Setiap tingkat punya angka kecerdikan (`wits`): berhenti dulu sebelum menembak, memutar lewat jalur lain, menyerbu orang yang mengisi peluru, dan mengingat tempat musuh biasa menembak. Di versi akhir, kemampuan bot mengikuti pangkatnya, dan bisa melebihi Expert | Permintaan pemilik proyek: bot terbaik harus lebih cerdik, bukan hanya lebih tepat |
| 151 | Setiap tim punya satu sniper dan satu shotgun. Bot mencabut Glock saat magazennya habis dan musuh dekat, memakai pisau kalau tidak ada peluru lagi atau musuh membelakangi, dan memungut senjata di lantai | Permintaan pemilik proyek |
| 152 | Bot yang menghindari flash tetap berjalan ke balik benda sambil memalingkan muka | Permintaan pemilik proyek: bot yang diam terlihat seperti bot |
| 153 | Jumlah musuh (1 sampai 5) dan rekan (0 sampai 4) dipilih di menu Training | Supaya pendengaran bot bisa diuji saat sepi |
| 154 | Voice over berbahasa Inggris. Radio karakter hanya terdengar oleh tim, dan suaranya mengikuti jenis kelamin karakter. Komentatornya perempuan, tegas seperti militer, dan hanya untuk kill pemain | Permintaan pemilik proyek. Isi lengkapnya di Combat.md bagian 7 |
| 155 | Kill beruntun berarti kill tanpa mati, tanpa batas waktu. Hitungannya kembali nol saat mati | Permintaan pemilik proyek |
| 156 | Kebal setelah hidup lagi menjadi 1,5 detik. Mengganti lamanya di keputusan 148 | Permintaan pemilik proyek setelah uji main PR 22 |
| 157 | Suara komentator: contoh nomor 3 (`af_sarah`). Ucapan langka dibuat lebih berat, lebih lambat, dan diberi hentakan. Tambahan ucapan: Mass Kill, First Blood, Revenge, Long Shot (34 m ke atas), Last Round, Unstoppable (7 beruntun), dan Monsoon (10 beruntun) | Dipilih pemilik proyek |
| 158 | Tembakan pemain paling sedikit 5 dB lebih keras daripada teriakan siapa pun. Komentator berada di antaranya, radio sedikit di bawah komentator | Permintaan pemilik proyek: tembakan kalah oleh teriakan. Diperiksa oleh tes suara |
| 159 | Tanda X merah di radar di tempat rekan tumbang, hilang saat ia hidup lagi (di mode Bomb: ronde berikutnya) | Permintaan pemilik proyek |
| 160 | Orang yang terdesak dan sendirian memanggil bantuan. Dua rekan terdekat yang menganggur datang berlari. Tim lawan juga begitu, tetapi pemain tidak mendengarnya | Panggilan radio harus ada artinya |
| 161 | Tingkat bot di atas Expert bernama Legend. Tingkat bot hanya dipilih di training ground. Di dunia Monsoon, kemampuan bot mengikuti pangkatnya | Permintaan pemilik proyek |
| 162 | PR bot berikutnya: menembak sambil bergerak dan tidak berhenti serentak, jarak antar-rekan, memalingkan muka dari flash hanya sekejap, taktik shotgun, sniper yang memilih area untuk dijaga dan terus membidik lewat scope sambil menembak orang yang lewat, bot yang naik ke loteng, bebas memilih dan mengganti senjata menurut hasilnya, dan pistol serta pisau yang lebih sering dipakai | Permintaan pemilik proyek setelah uji main PR 22. Terukur pada 6 menit Expert: 64% waktu bertarung dihabiskan berdiri diam, kill per orang AKM 22, MP5 21, sniper 11, shotgun 6, pistol 1 dari 145 |
| 163 | Urutan ucapan komentator: Headshot dan Chain Headshot di atas Chain Killer, Triple Kill, dan Double Kill. Unstoppable, Mass Kill, dan yang lebih langka tetap di atas Headshot | Permintaan pemilik proyek setelah uji main PR 23 |
| 164 | Helm pemain yang tertembak berbunyi seperti pelat baja dipukul peluru, lalu telinga berdenging. Bunyi lama dihapus. Komentator berkata "Helmet Protection!" kalau helm itu menyelamatkan nyawa | Permintaan pemilik proyek: bunyi lama terdengar seperti mercon |
| 165 | Sniper tidak punya crosshair di pinggang | Permintaan pemilik proyek |
| 166 | Kesulitan shotgun diatasi dengan cara main, bukan dengan angka senjata: bot menyusuri dinding, menunggu di sudut, menembak setelah pola pelurunya tepat di badan, dan memakai Glock untuk jarak jauh. Jangkauan shotgun sempat dicoba lebih panjang, lalu dibatalkan karena melanggar aturan "hampir tidak melukai dari jauh" | Berhadapan langsung pada jarak 4 sampai 6 m, bot shotgun sekarang menang sekitar 2 dari 3 lawan rifle. Pada 8 m sekitar imbang, dan pada 10 m kalah |
| 167 | Bot memilih senjata sendiri setiap kali hidup lagi, menurut kepribadian dan jumlah kill per kehidupan dengan senjata itu. Mengganti keputusan 147 dan pembagian senjata di keputusan 151 | Permintaan pemilik proyek (keputusan 162) |
| 168 | Jangkauan shotgun ditambah: kerusakan penuh sampai 8 m, turun sampai 20 m. Dua tembakan cukup pada 10 m, tetapi pada 18 m ke atas tetap hampir tidak melukai. Tiga shotgun lain di Shop ikut naik. Mengganti batas di keputusan 166 | Permintaan pemilik proyek: dekat tidak berarti harus sangat dekat, tetapi dari jauh tidak boleh sakit |
| 169 | Bot memegang wilayah, bukan mengejar setiap kabar. Loteng adalah wilayah biasa untuk semua jenis senjata, dan musuh di dekatnya selalu lebih penting daripada tujuan | Permintaan pemilik proyek: bot terpaku ke loteng, tidak sadar ada musuh, dan hanya sniper yang naik. Terukur sebelumnya: rifle, SMG, dan shotgun 0% waktu di loteng |
| 170 | Lokasi C4: A di lorong rak gudang barat, B di dermaga barat. Memasang butuh 3,2 detik | Usulan, menunggu persetujuan pemilik proyek. Keduanya terbuka dari dua sisi dan sedikit lebih dekat ke markas CT |
| 171 | Saat mengetik di C4, lengan, pergelangan, dan punggung tangan hampir segaris (12 derajat), dan hanya telunjuk yang turun | Permintaan pemilik proyek: percobaan pertama terlalu melengkung |
| 172 | Radio Wei Zhentao ikut diperbaiki, karena melayang sama seperti radio Luo Tieshan. Versi lama keduanya tetap di pustaka karakter | Cacatnya berasal dari pakaian yang sama |
| 173 | Kode C4 empat angka acak. Telunjuk menekan tombol angkanya, dan setiap angka langsung muncul di layar C4 | Permintaan pemilik proyek |
| 174 | Lokasi B pindah ke E9 di dermaga tengah, dengan dua pasang peti rendah 1,2 m di utara dan baratnya. Lokasi A tetap. Mengganti letak B di keputusan 170 | Dipilih pemilik proyek dari denah. T berlari 10,4 detik ke kedua lokasi, CT 4,2 detik ke A dan 7,1 detik ke B. Peti menurunkan bagian map yang bisa melihat pemasang dari sekitar 16% menjadi 12% |
| 175 | Huruf A dan B dengan panah disemprot di 16 tempat pada dinding. Tes memeriksa bahwa setiap panah menunjuk ke jalan terpendek dan setiap tanda utuh di dinding | Permintaan pemilik proyek: pemain harus tahu arah A dan B |
| 176 | Tombol C4 bertulisan 1 2 3, 4 5 6, 7 8 9, dan * 0 #, dihitung dari baris terjauh | Permintaan pemilik proyek |
| 177 | Orang yang memasang C4 berlutut satu kaki, menunduk ke C4, mengetik tanpa terputus, meletakkannya dengan dua tangan, melepasnya pelan, lalu berdiri. Yang dilihat pemain dan orang lain memakai urutan waktu yang sama. Tombol Plant C4 di Fighters memperlihatkannya | Permintaan pemilik proyek: animasinya sehalus mungkin, juga saat melihat orang lain memasang |
| 178 | Kalau pemasangan dibatalkan, tangan langsung kembali ke C4 dalam satu gerakan. Terkena tembakan tidak membatalkan pemasangan | Pemilik proyek melihat tangan bergetar. Penyebabnya, animasi diputar mundur melewati semua tombol |
| 179 | C4 bisa dijatuhkan dengan G dan diambil dengan E, dan tertinggal di tempat pembawanya tumbang. C4 tidak hilang dan terlihat di minimap. Yang jatuh ke laut kembali ke tas. Di training hanya pemain yang membawanya, dan bot tidak mengambilnya | Permintaan pemilik proyek. Memberi C4 kepada rekan baru ada di mode Bomb Mission |
| 180 | Penembak mendengar suara khusus saat pelurunya mengenai badan, dan suara lain untuk kepala. Kerasnya sama pada jarak berapa pun, dan bunyinya 0,045 detik setelah tembakan | Permintaan pemilik proyek. Suara lama terdengar dari tempat musuh dan tertutup tembakan sendiri |
| 181 | Bomb Mission: paling banyak 16 ronde, menang 9, tukar sisi di awal ronde ke-9. Kalau 8-8, overtime paling banyak 6 ronde dan menang 4. Kalau 3-3, seri | Ditetapkan pemilik proyek |
| 182 | C4 meledak setelah 30 detik di map S. Menjinakkan 7 detik, atau 5 detik dengan Defuse Kit. Defuse Kit dibeli di Shop dan hanya untuk CT | Ditetapkan pemilik proyek |
| 183 | Ledakan C4 dan penjinakan punya VFX, SFX, dan animasi sendiri, dengan suara berbeda dengan dan tanpa Defuse Kit. Komentator mendapat ucapan C4 terpasang, dijinakkan, meledak, dan tim yang menang | Permintaan pemilik proyek. Rinciannya di Bomb_Mission.md |
| 184 | Aturan map Bomb Mission: selalu ada jalur tengah, T sama jauhnya ke kedua lokasi, CT dekat ke satu lokasi dan lebih cepat daripada T ke lokasi lain, dan tidak ada garis tembak lurus dari markas ke lokasi | Ditetapkan pemilik proyek, dengan tambahan usulan di Bomb_Mission.md |
| 185 | Bot di Bomb Mission dipimpin Kapten yang memilih rencana setiap ronde, membagi peran, dan mengingat kebiasaan lawan tanpa informasi curang. Bot menjaga langkahnya di daerah rawan | Permintaan pemilik proyek: bot harus terasa seperti tim sungguhan |
| 186 | Urutan berikutnya: perapian kode, Team Deathmatch, Bomb Mission, lalu lobby, Points, Shop, dan dunia Monsoon. Inspect per senjata ditunda. Mengganti keputusan lama yang menaruh Bomb setelah R3 | Disetujui pemilik proyek |
| 187 | Enam semprotan arah dihapus: A di sekat gudang dekat markas T, dua A di dinding halaman, B di rumah timbang, B di gudang kecil tengah, dan B di dalam gudang dekat lokasi A. Sepuluh tetap ada. Mengubah keputusan 175 | Dipilih pemilik proyek dari screenshot |
| 188 | Bomb Mission: di overtime sisi ditukar setelah ronde ketiga, satu ronde 1 menit 30 detik ditambah 5 detik persiapan di map S, dan C4 meledak setelah 40 detik di map M dan 45 detik di map L | Disetujui pemilik proyek |
| 189 | Kode dirapikan tanpa mengubah perilaku. Otak bot, senjata, dan efek menjadi lapisan, dan `practice.gd` dibagi menurut tugas dengan aturan mode di `match_rules.gd` | Disetujui pemilik proyek. Pertarungan dengan dadu yang sama dimainkan di versi lama dan baru, dan setiap angkanya sama |
| 190 | Sesi scoping bot dikerjakan sebelum Team Deathmatch: pose membidik per senjata dengan pipi di popor dan mata segaris pembidik, gerak masuk dan keluar bidikan, keadaan santai, siaga, dan membidik, serta tombol Aim di Fighters. Ketepatan bot tidak berubah. Sebelum dikerjakan, gambaran posenya dibuat dan disetujui dulu | Pemilik proyek melihat bot terlihat kaku karena tidak pernah membidik dengan mata di pembidik |
| 191 | Gerak bertarung bot menjadi PR sendiri setelah scoping: strafe yang terus-menerus dan tidak terbaca, mengintip dari sudut lalu menembak dan masuk lagi, berhenti sekejap saat menembak dari jauh, serta kebiasaan yang berbeda untuk setiap senjata | Permintaan pemilik proyek: bot sering diam mengincar. Diukur 4 menit: bot diam 58 sampai 82% dari waktu melihat musuh |
| 192 | Kelincahan bot mengikuti pangkat dan pengalamannya. Semakin lama bot bermain, semakin cepat ia mahir. Bot yang mahir memakai quick shot: shotgun menembak lalu menekan Q dua kali, sniper scoping, menembak, lalu menekan Q dua kali | Ditetapkan pemilik proyek. Pengalaman yang bertambah menunggu progression di tahap lobby. Sampai saat itu mengikuti pangkat |
| 193 | Ada sesi sendiri untuk menghaluskan gerakan: isi ulang, inspect, dan gerakan tangan lain yang masih patah | Permintaan pemilik proyek. Inspect per senjata yang ditunda di keputusan 186 masuk ke sesi ini |
| 194 | Gambaran pose membidik disetujui, dan setiap angkanya dihitung dari tubuh: mata kanan tepat di garis pembidik, popor di bahu, pergelangan paling banyak 30 derajat | Gambaran dibuat dulu sesuai keputusan 190. Karena setiap wajah sedikit berbeda, letak senjata mengikuti mata tubuhnya sendiri |
| 195 | Pistol dipegang 42 cm dari mata, dengan siku menekuk | Pemilik proyek melihat pistol pada 54 cm terlalu jauh dan lengannya terlalu lurus |
| 196 | Tiga keadaan: santai saat berpatroli, siaga dengan popor di bahu dan laras turun saat ada musuh di sekitar, dan membidik. Waktu sampai tembakan pertama tidak berubah | Hanya wujudnya yang berubah. Kesulitan bot tetap |
| 197 | Quick shot tetap 0,60 detik untuk shotgun dan sniper, sama untuk pemain dan bot | Ditetapkan pemilik proyek. Yang memakainya bot tingkat tinggi |
| 198 | Sesi menghaluskan gerakan (2D3) dikerjakan setelah gerak bertarung bot dan sebelum Team Deathmatch | Disetujui pemilik proyek |
| 199 | Telunjuk kanan setiap karakter selalu di pelatuk, juga saat santai. Jari lain menempel pada yang dipegang dan tidak pernah menembus. Pada pistol, tangan kiri melingkari tangan kanan | Pemilik proyek melihat jari menembus senjata. Tubuh kini punya pegangan sendiri, dan tes memeriksanya |
| 200 | Bot tidak selalu memakai pembidik. Batasnya sekitar 10 m untuk AKM, 12 m untuk MP5, 8 m untuk Glock, dan 10 m untuk Remington 870, berbeda 30% untuk setiap duel. Remington 700 selalu membidik | Ditetapkan pemilik proyek: membidik di setiap tembakan terlihat seperti AI |
| 201 | Bot yang kaget dari dekat menembak dulu, lalu membidik kalau musuhnya belum tumbang | Disetujui bersama keputusan 200 |
| 202 | Di depan musuh, bot terus melangkah dengan langkah yang tidak sama panjang, bekerja dari sudut (keluar, menembak, masuk), dan kadang hanya memperlihatkan bahu. Sniper boleh lebih banyak diam | Target untuk Expert dan Legend: diam kurang dari 25% saat melihat musuh |
| 203 | Ctrl tetap untuk jongkok, C menjadi tombol kedua, dan Ctrl memunculkan layar penuh lebih dulu bila game terbuka di tab biasa | Ctrl+W menutup tab, dan halaman web tidak bisa mencegahnya di luar layar penuh. Terbukti dengan tombol asli di Chrome |
| 204 | Klik kanan sekali untuk membidik dan sekali lagi untuk melepas. Setelah isi ulang atau ganti senjata, tombol ditekan lagi | Ditetapkan pemilik proyek |
| 205 | Bot mengisi peluru di balik benda atau sambil bergerak, tidak pernah berdiri di tempat terbuka | Permintaan pemilik proyek |
| 206 | Bot melihat hanya ke arah yang bisa didatangi orang, dan tidak berbalik tanpa kabar baru. Terukur dalam 24 menit permainan bot Expert: berbalik saat berdiri tanpa alasan turun dari 226 menjadi 64 kali | Permintaan pemilik proyek: bot tiba-tiba menoleh ke laut |
| 207 | Bot shotgun menunggu hanya selama ada tanda musuh, dan boleh menyerbu | Permintaan pemilik proyek. Terukur: 42% hidupnya untuk menunggu menjadi 15%, dan kill per menit naik dari 1,5 menjadi 2,1 |
| 208 | Shotgun: kerusakan penuh sampai 10 m dan pola lebih rapat. Aturan lama "di 12 m di bawah 50 dan di 18 m di bawah 14" tetap berlaku, jadi jarak di atas 15 m tidak ikut naik | Permintaan pemilik proyek, dicoba dulu. Menaikkan jarak jauhnya perlu mengubah aturan itu dan menunggu jawabannya |
| 209 | Lemparan klik kiri 16 m/detik, dari 14. M67 meledak sekitar 17 m dari pelempar, dari 14,5 m. Bot memakai angka yang sama | Permintaan pemilik proyek: kurang jauh sedikit |
| 210 | Your side di menu Training memilih Counter Terrorist atau Terrorist. Pemain ikut tim itu: rekan, lawan, markas, karakter, dan lengan bajunya menyesuaikan, dan skor mulai dari nol | Ditetapkan pemilik proyek |
| 211 | Nanti shotgun punya dua jenis peluru, buckshot dan slug. Di server utama jenisnya dipilih di Inventory lobby sebelum masuk | Ditetapkan pemilik proyek, dikerjakan di tahap lobby dan Shop |
| 212 | Di Bomb Mission, CT yang memegang shotgun boleh menunggu di sudut tanpa tanda musuh, selain menyerbu. Batas 3,5 sampai 6 detik di keputusan 207 hanya untuk Training dan Deathmatch | Ditetapkan pemilik proyek |
| 213 | Leher sepatu ikut tulang betis, ujungnya bisa menekuk, dan pelindung lutut mengikuti kain di bawahnya. Saat berlutut, tumit belakang terangkat | Pemilik proyek melihat lutut dan pergelangan kaki terpisah dari badan. Dikerjakan `tools/characters/limbs.py`, karakter di pustaka tidak diubah |
| 214 | Semua yang ada di game punya gambar aset dari segala arah di `design/assets`. Setiap karakter, senjata, atau perlengkapan baru langsung dibuatkan gambarnya di PR yang sama, dan aset yang direvisi diperbarui berkasnya | Ditetapkan pemilik proyek |
| 215 | Lengan baju keempat karakter dibentuk ulang untuk lengan yang menggantung, dan bahu kiri disamakan dengan bahu kanan | Pemilik proyek melihat lengan meliuk dan satu bahu turun. Tulangnya sudah lurus. Kainnya dulu dibentuk di atas lengan yang menekuk memegang senjata |
| 216 | Nama rekan putih dengan tepi hitam, terlihat menembus benda dari jarak berapa pun, dan mengecil bila jauh | Permintaan pemilik proyek |
| 217 | Rekan yang baru muncul menampilkan lambang jenis senjatanya selama 3 detik, lalu tinggal namanya. Hanya senjata utama yang punya lambang: Rifle jingga, SMG hijau, Shotgun kuning, Sniper ungu. LMG memakai lambang Rifle, marksman rifle memakai lambang Sniper | Permintaan pemilik proyek. Warnanya sengaja bukan merah musuh atau biru rekan. Dibuat `tools/textures/class_icons.py` |
| 218 | Nama orang yang berada di crosshair muncul di bawahnya: musuh merah, rekan biru. Tidak menembus dinding atau smoke | Permintaan pemilik proyek |
| 219 | Crosshair bisa diatur: enam bentuk, tujuh warna, ukuran, tebal, tepi gelap, dan ikut melebar atau tetap. Bawaannya tetap tanda tambah putih. Pilihannya disimpan di `user://crosshair.cfg` | Permintaan pemilik proyek |
| 220 | Musuh tampil di radar bila dilihat pemain sendiri, dilihat rekan, atau menembak, lalu tinggal 1,6 detik. Menggantikan keputusan 64 | Permintaan pemilik proyek |
| 221 | Setiap hidup dimulai di titik acak di dalam markas: CT di belakang bangunan 26 dan T di belakang 27 pada denah. Pemain dan bot memakai aturan yang sama. Titik yang terlihat musuh dihindari, dan bila musuh sudah di dalam, dipilih yang di luar pandangannya | Ditetapkan pemilik proyek, untuk Training dan server utama |
| 222 | Tombol E mengikuti crosshair. Bila tepat di senjata, E mengambilnya. Bila tidak, dan pemain membawa C4 di lokasi bom, menahan E mengeluarkan dan memasang C4. Melepas E membatalkan dan mengembalikan senjata tadi. Angka 6 dan klik kiri tetap berlaku | Permintaan pemilik proyek |
| 223 | Peluru semua senjata selain Sniper menembus rekan tanpa kehilangan tenaga dan tanpa melukainya. Musuh di belakang rekan bisa tertembak. Sniper memakai aturan tembusnya sendiri. Bot juga begitu: ia menahan tembakan hanya bila rekan tepat di depan larasnya (1,4 m), atau bila ia memegang sniper | Ditetapkan pemilik proyek. Tenaga yang tetap penuh adalah pilihan AI pembuat kode |
| 224 | Batas shotgun di `data/ballistics.py`: di bawah 70 pada 12 m, 30 pada 18 m, dan 10 pada 25 m (dulu 50, 14, dan 6) | Disetujui pemilik proyek, karena shotgun belum terasa kuat |
| 225 | Langkah lari pemain sendiri 6 dB lebih keras. Berjalan dengan Shift tetap hampir tidak terdengar | Permintaan pemilik proyek, supaya pemain ingat bahwa musuh juga mendengarnya |
| 226 | Jarak deteksi disamakan untuk pemain dan bot: langkah lari 25 m, langkah pelan 3,5 m, isi ulang 14 m, ganti senjata dan pin granat 12 m, tembakan seluruh map. Yang dilihat pemain diberitahukan ke rekan bot, dan tim musuh memakai aturan yang sama | Ditetapkan pemilik proyek, dikerjakan di 2D2h |
| 227 | Nama bot dibuat lebih mirip nama pemain sungguhan | Permintaan pemilik proyek. Dibahas di tahap lobby |
| 228 | Suara langkah dan mendarat dibuat ulang: hentakan tumit dan gesekan sol di 300 sampai 4.000 Hz, sedikit nada rendah. Langkah lari pemain sendiri -5,5 dB, langkah pelan tetap hampir tidak terdengar | Pemilik proyek tidak mendengar langkahnya. 90% tenaga suara yang lama berada di bawah 250 Hz, yang tidak dikeluarkan speaker laptop dan HP. Dibuat `tools/audio/build_steps.py` |
| 229 | Saat pemain sendiri baru muncul, lambang senjata semua rekan tampil 3 detik | Permintaan pemilik proyek |
| 230 | Ghost mode punya keadaan keempat: melihat lewat mata bot, di kedua tim. Klik kiri dan kanan berganti bot. Di samping tertulis rencananya dan apa yang ia tahu, dan di gambar tampak tempat musuh menurut bot itu: merah bila ia melihatnya, kuning bila hanya ingat, diberi tahu, atau mendengar | Permintaan pemilik proyek. Hanya di versi trial |
| 231 | Dinding memotong jarak dengar langkah, isi ulang, dan ganti senjata menjadi 60%, dan langkah pelan sering terlewat walau dalam 3,5 m | Melengkapi keputusan 226, supaya mendekat diam-diam ada gunanya. Pilihan AI pembuat kode |
| 232 | Bot boleh melompat dengan shotgun saat menyerbu dalam 5 m, dengan tinggi, lama, dan sebaran yang sama dengan pemain | Permintaan pemilik proyek |
| 233 | Kecerdasan naik bersama pangkat lewat peluang: jalan terlindung, mendekat diam-diam, trade kill, crossfire, dan quick shot. Reaksi dan bidikan tidak diubah | Kesulitan tetap datang dari cara main, bukan dari bidikan |
| 234 | Peluru bot berangkat dari mata kanannya yang sebenarnya, dan bot melihat dari mata itu juga | Ditetapkan pemilik proyek. Dulu meleset sekitar 13 cm ke kiri dan 5 sampai 8 cm ke atas |
| 235 | Player dan bot memakai satu rumus gerak (`Player.wanted`, `Player.driven`) | Ditetapkan pemilik proyek. Percepatan bot dulu 17, player 52 |
| 236 | Pose santai dan siaga dihapus. Senjata bot selalu terangkat. Mengganti keputusan 196 | Ditetapkan pemilik proyek |
| 237 | Sniper, player dan bot, tanpa Q-Q: keluar dari scope setelah menembak, menarik tuas, lalu otomatis kembali ke scope. Batal bila ganti senjata atau scope dimatikan. Jeda tembak tetap | Ditetapkan pemilik proyek |
| 238 | Ghost mode terbuka di Training server utama juga. Mengubah keputusan 104 dan 230. Di mode sungguhan hanya POV rekan, tanpa catatan | Ditetapkan pemilik proyek |
| 239 | POV bot memakai tangan dan senjata yang sama dengan player. Bagian ini pindah dari PR 35 ke PR 33 | Diminta pemilik proyek saat PR 33 dikerjakan. Suara di POV tetap di PR 35 |
| 240 | Animasi isi ulang kelima senjata sudah disukai dan dijaga tes (`game/tests/reload_poses.json`). Mengubahnya hanya atas permintaan pemilik proyek | Saat PR 33, lintasan tangan sempat diganti untuk semua senjata padahal yang diminta hanya tuas sniper. Semuanya dikembalikan persis |
| 241 | Saat menarik tuas setelah menembak, senapan menjauh dari mata dan miring sedikit, telunjuk dan jempol menjepit kenop, dan lengan datang dari kanan bawah | Pemilik proyek menilai posisi tangan yang lama tidak alami |
| 242 | Model ringan karakter (terlihat mulai sekitar 10 m) dibuat tanpa kulit dan kain yang tertutup benda lain | Kulit menembus topeng dan tampak seperti bercak hitam di wajah |
| 243 | Karakter di menu Fighters tetap memegang senjata di depan perut | Ditetapkan pemilik proyek setelah uji main PR 33 |
| 244 | Bot dibuat lebih menantang lewat cara main, mulai PR 34 | Pemilik proyek menilai bot PR 33 kurang menantang. fps aman |
| 245 | Patroli dihapus. Bot memilih rencana dari peta dugaan timnya, dan peta itu hanya diisi oleh yang dilihat, didengar, atau dilaporkan | Bot terasa berpikir dan tetap adil |
| 246 | Tujuan tim datang dari `MatchRules.orders()` | Team Deathmatch dan Bomb Mission cukup mengisi satu fungsi |
| 247 | Bekal granat bot sama dengan pemain: satu M67 dan satu benda lain. Jeda 5 detik per tim diganti rencana bersama | Lemparan bisa serentak atau berurutan tanpa ada yang mubazir |
| 248 | Kecerdikan, ketelitian bidikan, dan kecepatan memutar bidikan dinaikkan di setiap tingkat. Waktu reaksi dan kontrol recoil tetap | Aturan pemilik proyek (233) tetap berlaku, dan bot perlu lebih menantang |
| 249 | Musuh yang memang diduga ada di sana dikenali 40% lebih cepat (Easy sekitar 15%), hanya bila bot sedang melihat ke arah itu | Orang yang siap lebih cepat daripada orang yang terkejut |
| 250 | Rifle dan SMG mengangkat pembidik lebih dulu untuk tembakan pertama di atas 11 m, kecuali sedang ditembaki | Tanpa ini Legend menembak 0,05 detik setelah mengenali musuh |
| 251 | Pandangan bot menyempit saat membidik, sama dengan layar player: 92, 71, dan 23 derajat | Ditetapkan pemilik proyek setelah uji main PR 34 |
| 252 | Smoke menutup menurut kepulan yang digambar. Seseorang terlihat bila lebih dari 15% tubuhnya tampak. Aturan itu sama untuk bot, rekan, nama di crosshair, dan tanda rekan | Ditetapkan pemilik proyek. Aturan lama memakai bola, jadi bot buta saat player masih melihat 20 sampai 31% |
| 253 | Musuh yang tampak sebagian di smoke tetap ditembak, lebih lambat dan kurang tepat. Ke dalam smoke bot menembak pendek hanya di tempat tanda yang umurnya paling lama 2,5 detik | Ditetapkan pemilik proyek. Batas waktunya pilihan AI pembuat kode |
| 254 | Flash memakai satu rumus untuk player dan bot (`Blasts.dazzle`) | Ditetapkan pemilik proyek. Dulu bot hanya buta dalam 9 m, tetapi lebih lama |
| 255 | Setelah memakai flash bersama, bot masuk 0,4 detik lebih lambat | Flash sekarang juga menyilaukan pelemparnya sebentar |
| 256 | Falling damage: sampai 4,5 m 0, 5 m 13, 6 m 37, 7 m 60, 8 m 81, mulai 9 m 100, sama untuk player dan bot | Disetujui pemilik proyek, dikerjakan di PR 37 |
| 257 | Atap 39 dan 31 diberi pijakan. Atap 30 dan 32 tidak diberi pijakan dari tanah, tetapi boleh dicapai dengan melompat dari 31 | Ditetapkan pemilik proyek, dikerjakan di PR 37 |
| 258 | Urutan PR diubah: 35 mata bot, 36 granat dan cara bertarung, 37 naik dan terjun, 38 tampilan dan suara, 39 pistol dan tangan, 40 Team Deathmatch | Disetujui pemilik proyek |
| 259 | Tes memakai nasib yang ditetapkan di awal, jadi hasilnya sama setiap kali di komputer yang sama. `LUCK=angka` mencoba pertandingan lain | Beberapa tes gagal di CI hanya karena kebetulan |
| 260 | Urutan PR diubah lagi: 36 bot Unreal dan cara bertarung, 37 granat, utility, dan kerja sama tim, 38 naik dan terjun, 39 tampilan dan suara, 40 pistol dan tangan, 41 Team Deathmatch. PR sesudahnya bergeser satu nomor. Mengganti keputusan 258, dan isi yang di keputusan 256 dan 257 disebut PR 37 sekarang PR 38 | Ditetapkan pemilik proyek setelah uji main PR 35 |
| 261 | Tingkat keenam bernama Unreal, setara gaya main pro player. Target pemilik proyek 1 kill tiap 3 sampai 4 kali mati. Hard sampai Legend ikut naik sedikit. Tetap adil: tidak melihat tembus dinding, tidak memakai posisi asli, dan HP, damage, gerak, recoil, serta sebarannya sama dengan player | Ditetapkan pemilik proyek |
| 262 | FPS awal: ketajaman gambar mulai dari yang terakhir sanggup dipakai laptop itu, disimpan per pilihan Graphics di `user://picture.cfg`, dan tetap naik lagi bila ada waktu. Semua shader digambar di layar loading dalam dua ukuran gambar | Terukur di Chrome: gambar selalu mulai dari 100%, lalu turun satu langkah tiap 1,2 detik, dan pada langkah pertama 19 shader dibuat ulang di tengah permainan. Dugaan `BotMap.learn()` hanya 0,2 ms per gambar, tetapi tetap dipindah ke layar loading |
| 263 | Angka baru `head` dan `craft` di `BOTS`. `craft` (0 sampai 1) mengatur seberapa sering bot melakukan hal yang biasa dilakukan pemain berpengalaman: sudut baru, memancing tembakan, lompat ke perlindungan, memisahkan dua lawan, dan menjaga semua sisi terbuka | Kesulitan naik dari keputusan. Easy tetap 0 dan Normal 0,10, jadi keduanya hampir tidak berubah |
| 264 | Unreal: reaksi 0,145 detik, kepala 66%, goyangan bidikan 0,25 derajat, recoil ditahan 98%. Tidak ada tingkat yang bereaksi lebih cepat dari 0,14 detik, dan tes menjaganya | Dua angka bidikannya ditetapkan pemilik proyek. Sisanya pilihan AI pembuat kode |
| 265 | Bot hanya menghitung sisi terbuka dari peta, letak markas lawan, kecepatan lari, dan tempat musuh terakhir terlihat | Tetap adil: posisi asli lawan tidak dipakai |
| 266 | Jarak menembak di udara: shotgun 9 m, SMG dan pistol 8 m, rifle 6 m. Lebih jauh dari itu bot hanya melompat untuk melihat, dan lompat ke perlindungan dipakai sampai 4 m di atas jarak itu | Di udara peluru menyebar, sama seperti player. Dari jauh ia hanya menjadi sasaran |
| 267 | Bot shotgun memakai pistol hanya saat ditembaki dari jauh dan tidak punya tempat berlindung. Dari jauh ia bersembunyi dulu, lalu mendekat lewat jalan yang paling sedikit terlihat. Mengganti aturan pistol di atas 14 m | Permintaan pemilik proyek: menyerbu menjadi pilihan utama |
| 268 | Unreal tidak menunggu pembidik terangkat untuk tembakan pertama sampai 25 m. Tingkat lain tetap memakai keputusan 250 | Sebaran tanpa pembidik saat berdiri cukup kecil, dan pemain berpengalaman juga begitu |
| 269 | Mulai Hard, bot dengan HP di bawah 55 lebih sering menunggu di sudut daripada mengejar | Dua dari tiga bot yang ditumbangkan pemain buatan sudah terluka lebih dulu |
