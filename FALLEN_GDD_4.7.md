# FALLEN — The Claiming of the Throne

**Game Design Document · Noxvera Game Design · Edisi implementasi Godot 4.7**

> Mike sudah menjilid skripsinya. Lalu dua petarung menghancurkan ruang sidang dan kampus menagih UKT semester sembilan. Kini ia membawa kursi lipat ke arena para dewa. Kalau takhta itu benar bisa mengabulkan apa saja, ia tahu persis apa yang akan diminta.

FALLEN adalah gim pertarungan platform 2D untuk satu sampai empat pemain lokal di PC. Delapan penantang memperebutkan satu takhta yang dapat mewujudkan ambisi terdalam mereka. Pemain bisa menghabiskan HP lawan atau melemparkannya keluar arena. Satu pukulan di tepi jurang dapat mengubah hasil pertandingan meski penyerangnya tertinggal jauh dalam HP.

[Konsep](#konsep) · [Mode](#mode) · [Kontrol](#kontrol) · [Pertarungan](#pertarungan) · [Karakter](#karakter) · [Kampanye](#kampanye) · [Arena](#arena) · [Presentasi](#presentasi) · [Produksi](#produksi) · [Naskah](#naskah)

## Konsep

Dunia telah lama kehilangan penguasa. Legenda menyebut sebuah takhta bernama **The Fallen** yang menjanjikan kuasa mutlak. Para penantang, atau **The Claimants**, datang dari kampung, kampus, laboratorium hingga kahyangan. Di atas panggung melayang, mereka mempertaruhkan nyawa untuk menentukan permintaan siapa yang akan mengubah dunia.

Cerita memadukan fantasi lintas dunia dengan satire keseharian. Bagi Aron, takhta adalah bukti bahwa ia pantas menjadi pahlawan. Bagi Om Hami, takhta hanyalah pos ronda paling strategis untuk menghentikan keributan. Kontras itu memberi setiap jalur alasan bertarung dan akhir tersendiri.

### Pengalaman yang dituju

- **Mudah dimainkan bersama.** Dua orang bisa berbagi satu keyboard. Satu tombol serang cukup untuk memulai kombo. Pemain berikutnya bisa bergabung dengan gamepad.
- **Posisi menentukan nilai pukulan.** Di tengah panggung, pemain punya ruang untuk menahan serangan. Di ujung panggung, dorongan saat memblokir pun berbahaya.
- **Keputusan berulang dalam satu duel.** Rebut pijakan, buka pertahanan, sambung serangan, lalu pilih antara mengejar lawan di udara dan menjaga tempat ia akan mendarat.
- **Alasan untuk bermain ulang.** Karakter menentukan sudut pandang cerita. Urutan lawan dan arena berubah saat memulai perjalanan baru.

## Mode

Video pembuka → layar judul → menu utama. Setelah transisi awal, tombol keyboard, tombol gamepad, atau klik kiri dapat melewati video dan melanjutkan dari judul. Pemain baru mendapat tawaran tutorial.

| Pilihan | Alur dan tujuan |
|---|---|
| Mode Cerita / Campaign | Mulai baru atau lanjutkan simpanan. Pilih kesulitan dan satu Claimant, menangi lima duel, lalu hadapi The First Fallen. |
| Mode Tarung / VS Mode → Versus | Dua hingga empat pemain bertarung bebas dalam satu layar. Pilih karakter, tandai siap, tentukan arena dan aturan, lalu bertarung sampai tersisa satu pemenang. |
| Mode Tarung → Latihan / Training | Langsung memainkan Aron melawan Training Dummy dengan 500 HP di arena yang sedang terpilih. Arena awalnya Temple Ruin. Waktu dinonaktifkan. Gunakan reset posisi untuk mengulang percobaan. |
| Tutorial | Aron melawan Butler yang dikendalikan komputer di Temple Ruin. Tanpa batas waktu. Petarung yang gugur dikembalikan agar latihan berlanjut. |
| Pengaturan | Atur volume utama, musik, efek suara, bahasa Indonesia atau Inggris, serta layar penuh dari menu utama. |
| Keluar | Tampilkan konfirmasi sebelum menutup permainan. |

### Urutan tutorial

Pemain berlatih bergerak, melompat, turun menembus platform, melakukan kombo darat, menyambung serangan udara, memblokir, lalu melakukan dash. Dialog Aron memandu setiap tahap. Gunakan F, Enter atau Spasi untuk melanjutkan dialog tutorial. Setelah selesai, pemain dapat mengulang tutorial atau kembali ke menu.

### Menyiapkan Versus

P1 dan P2 otomatis menempati dua slot keyboard. P3 dan P4 menekan **Start** pada gamepad yang berbeda di layar pilih karakter. Setiap pemain menggerakkan kursor dan mengunci pilihannya. Pemain yang sudah siap bisa membatalkan kesiapan dengan tombol batal atau arah bawah. Pemain tambahan yang belum siap bisa keluar dari slot dengan tombol batal. Dua slot awal tetap terisi.

Saat semua pemain siap, permainan beralih ke pemilihan arena. Tekan **T** untuk membuka pengaturan pertandingan. Pilih durasi **99, 120, 150 detik atau tanpa batas** dan **1, 2, 3 atau 5 Soul** per pemain. Nilai awal Versus adalah 99 detik dan 3 Soul. Tutup panel dengan T atau Esc, lalu konfirmasi arena untuk memuat pertandingan.

## Kontrol

Nama tombol gamepad mengikuti tata letak Xbox. Kolom keyboard menunjukkan dua kelompok tombol fisik. Di Campaign, satu pemain dapat memilih kelompok WASD, IJKL, atau gamepad.

| Aksi | P1 · WASD | P2 · IJKL | Gamepad |
|---|---|---|---|
| Bergerak kiri / kanan | A / D | J / L | Stik kiri atau D-pad kiri / kanan |
| Lompat, lalu lompat lagi di udara | W atau Spasi | I | A atau Y |
| Turun dari platform satu arah | S | K | Stik kiri ke bawah atau D-pad bawah |
| Serang di darat / udara | F | H | X atau B |
| Blok saat arah horizontal netral | Tahan Shift | Tahan U | Tahan LB, RB atau RT |
| Dash | A atau D + tekan Shift | J atau L + tekan U | Arah horizontal + tekan LB, RB atau RT |
| Arah kursor karakter | W A S D | I J K L | Stik kiri atau D-pad |
| Konfirmasi karakter | F | H | A |
| Batalkan siap di Versus | Shift atau S | U atau K | B, tombol bertahan atau bawah |

**Contoh untuk P2.** Tekan J untuk mendekat dari kanan. Tekan H tiga kali mengikuti animasi pukulan. Lepas J dan tahan U untuk memblokir balasan. Untuk mundur cepat, lepaskan U, tahan L, lalu tekan U lagi. Tombol dash harus mendapat tekanan baru.

### Tombol menurut layar

| Layar | Masukan |
|---|---|
| Pilih karakter Versus | Start untuk bergabung dengan gamepad. Esc untuk kembali. |
| Pilih arena | Arah pemain atau tombol panah untuk berpindah. F, H, A gamepad, Enter atau Spasi untuk memilih. Esc atau B gamepad untuk kembali. |
| Pilih karakter Campaign | Gunakan perangkat yang ingin dipakai selama perjalanan. Konfirmasi dengan F, H atau A sesuai perangkat. Esc atau B gamepad untuk kembali. |
| Dialog Campaign | F, H atau A sesuai perangkat aktif, atau klik kiri untuk maju. Tab, Esc atau B pada gamepad aktif untuk melewati adegan. |
| Pertandingan | Esc atau Start membuka jeda. R atau Back/Select menjalankan aksi ulang bila tersedia. |
| Menang di Campaign | Lanjut otomatis setelah 5 detik. Setelah 2 detik, percepat dengan F atau H sesuai kelompok keyboard, Enter, Spasi, atau A pada gamepad aktif. |
| Kalah di Campaign | Pilih ulangi tahap atau kembali ke menu dengan konfirmasi. R menjadi pintasan untuk mencoba lagi setelah input dibuka. |

**Perubahan penting dari panduan lama.** P2 memakai IJKL, H dan U. Nama internal `KEYBOARD_ARROWS` masih dipakai dalam [PlayerInput.gd](src/core/PlayerInput.gd). Tombol panah tetap berfungsi di layar tertentu seperti pilih arena. Pada gamepad, A mengonfirmasi pilihan dan melompat saat bertarung. B membatalkan pilihan dan menyerang saat bertarung.

## Pertarungan

### HP, Soul dan hasil pertandingan

**HP** mengukur daya tahan satu nyawa. **Soul** adalah jumlah nyawa yang tersisa, termasuk yang sedang dipakai. HP nol menghasilkan KO. Menyentuh Death Zone menghasilkan ring out meski HP masih penuh. Keluar dari bingkai kamera saja belum tentu berarti gugur.

1. Setiap KO atau ring out menghabiskan satu Soul. Jika masih ada Soul, karakter kembali dengan HP penuh. Jeda normal sebelum kembali sekitar 0,95 detik untuk KO dan 0,60 detik untuk ring out.
2. Perlindungan setelah kembali berlangsung hingga 1,5 detik dan dapat berakhir lebih awal ketika pemain menyerang.
3. Petarung tanpa Soul tersingkir. Dalam pertandingan tiga atau empat orang, pemain lain tetap bertarung. Petarung terakhir menang.
4. Saat waktu habis, jumlah Soul tertinggi menentukan pemenang. HP yang tersisa tidak dipakai untuk memecahkan seri.
5. Jika posisi pertama seri, **Sudden Death** memberi semua petarung yang masih hidup 1 Soul dan 30 HP. Ini mencakup pemain yang sebelumnya tertinggal dalam Soul.

Contoh kasus tiga pemain saat waktu habis dengan sisa 2–2–1. Ketiganya ikut Sudden Death. Jika sisanya 2–1–1, pemain pertama langsung menang.

### Menguasai panggung

Setelah lepas dari tanah, petarung memiliki satu lompatan tambahan. Simpan lompatan itu untuk mengoreksi lintasan setelah terpukul. Saat meluncur turun di dinding, gunakan wall jump untuk memantul ke arah panggung. Tekan bawah saat berdiri di platform satu arah untuk turun. Lantai utama yang solid tetap menahan karakter.

Gravitasi dasar sebesar 1.200 piksel/detik² meningkat menjadi 1.800 saat turun. Perubahan ini terjadi otomatis. Pemain bisa memakai bagian atas lintasan lompat untuk menyerang, tetapi waktu untuk mengoreksi pendaratan semakin pendek saat jatuh.

### Serangan dan pertahanan

- **Kombo.** Tekan serang hingga tiga kali. Posisi saat memulai menentukan rangkaian darat atau udara. Masukan lanjutan dapat disimpan sebentar sampai animasi membuka kesempatan menyambung pukulan. Setiap pukulan masih harus mengenai sasaran.
- **Benturan.** Area serang aktif selama bagian tertentu dari animasi. Saat mengenai area tubuh lawan, serangan memberi kerusakan, dorongan dan waktu pemulihan. Hitstop menghentikan gerak sesaat agar benturan terasa. Hitstun membatasi respons korban setelah terkena serangan.
- **Blok.** Tahan tombol bertahan tanpa arah horizontal. Sebanyak 25% kerusakan tetap masuk. Pukulan senilai 20 HP masih mengurangi 5 HP. Dorongan saat memblokir membuat bertahan di tepi tetap berisiko.
- **Dash.** Tekan tombol bertahan sambil bergerak horizontal. Durasi dasarnya 0,22 detik dengan jeda pakai 2 detik. Kecepatan dasar 580 piksel/detik, Om Hami 540, Kemet dan Sunkibo 610.

Pada petarung standar, pengali dorongan normal adalah **1 + 1,6 × proporsi HP yang hilang** setelah pukulan. Dengan 50% HP tersisa, dorongan menjadi 1,8 kali nilai dasar. Saat memblokir, rumus dasarnya berubah menjadi **0,55 × (1 + 0,6 × proporsi HP yang hilang)** dengan batas minimum horizontal 150 untuk serangan yang mendorong ke samping. Bos memiliki aturan tersendiri.

## Karakter

Setiap nama membuka potret asli dari proyek. Kecepatan gerak dan kecepatan awal lompatan memakai piksel/detik. Angka lompat ditulis sebagai besar kecepatan ke atas. Angka kombo menunjukkan kerusakan dasar per pukulan sebelum blok.

| Claimant | HP | Gerak | Lompat | Kombo darat | Kombo udara |
|---|---:|---:|---:|---|---|
| [Aron](assets/ui/portraits/portrait_aron.png) | 250 | 280 | 520 | 7 → 10 → 18 | 6 → 9 → 17 |
| [Om Hami](assets/ui/portraits/portrait_om_hami.png) | 275 | 250 | 500 | 10 → 14 → 24 | 8,5 → 12 → 20 |
| [Kemet](assets/ui/portraits/portrait_kemet.png) | 240 | 310 | 530 | 8 → 12 → 18 | 7 → 10,5 → 16,5 |
| [Butler](assets/ui/portraits/portrait_butler.png) | 260 | 295 | 530 | 7 → 10 → 17 | 6,5 → 9,5 → 16 |
| [Mike](assets/ui/portraits/portrait_mike.png) | 270 | 285 | 520 | 8 → 11 → 18 | 7 → 10 → 17,5 |
| [Muslan](assets/ui/portraits/portrait_muslan.png) | 250 | 290 | 525 | 7 → 10 → 18 | 6,5 → 9,5 → 16,5 |
| [Rin](assets/ui/portraits/portrait_rin.png) | 235 | 300 | 535 | 6,5 → 9,5 → 19 | 6 → 9 → 17 |
| [Sunkibo](assets/ui/portraits/portrait_sunkibo.png) | 240 | 315 | 545 | 7 → 10 → 21 | 6,5 → 9,5 → 18 |

### Delapan keinginan di hadapan takhta

**Aron · Tinju dan pembuktian diri.** Setiap pukul lima pagi, Aron berlatih di depan poster pahlawan anime. Teman-temannya hanya melihat anak berkacamata yang terlalu banyak berkhayal. Aron ingin menjadi tokoh utama dalam kisahnya sendiri. Kombo daratnya ditutup dengan uppercut. Ia juga menjadi karakter pengantar dalam tutorial dan latihan.

**Om Hami · Tongkat ronda.** Keributan para petarung merusak gerobak dan pagar warga. Om Hami berangkat untuk menertibkan sumber masalah sampai ke singgasananya. Ia memiliki HP tertinggi dan kombo darat penuh sebesar 48, tetapi geraknya paling lambat. Menunggu lawan mendarat di dekatnya lebih menguntungkan daripada mengejar terus.

**Kemet · Cakar biometalik.** Subjek K-07 lolos dari pemusnahan setelah mutasinya menolak perintah laboratorium. Ia ingin mengubah semesta menjadi wilayah berburunya. Gerak cepat, dash panjang dan kecepatan meluncur di dinding yang lebih rendah memberi Kemet waktu untuk memilih jalur kembali ke panggung.

**Butler · Serbet berapi.** Setelah bertahun-tahun melayani tamu, Butler kehilangan pekerjaannya karena pemilik bar memilih kerabat sendiri. Ia ingin seluruh semesta berbalik melayaninya. Kombinasi 260 HP dan kecepatan 295 membuatnya cukup tangguh untuk bertukar pukulan sambil berpindah posisi.

**Mike · Kursi lipat.** Batal sidang membuat Mike terancam putus kuliah. Ia membawa kursi kampus ke arena untuk merebut kelulusan dengan pujian dan menghapus birokrasi yang menjegalnya. Dengan 270 HP, Mike dapat mengambil risiko saat mendekat. Kombo udaranya menghasilkan 34,5 kerusakan bila ketiga pukulan masuk.

**Muslan · Gitar dan kotak gitar.** Musisi pesisir ini kehilangan kesempatan rekaman karena produser menganggap lagunya tak laku. Takhta akan memberinya panggung yang tak bisa dimatikan siapa pun. Kerusakan kombo daratnya sama dengan Aron, dengan sedikit tambahan kecepatan gerak dan lompatan.

**Rin · Selendang kosmik.** Keluarganya menuntut Rin tinggal di rumah dan menenun. Selendang warisan nenek memberinya jalan keluar dan kesempatan menentukan masa depan perempuan lain. HP Rin paling rendah. Ia mengandalkan mobilitas dan pukulan ketiga yang menghasilkan 19 dari total 35 kerusakan darat.

**Sunkibo · Tongkat emas.** Keturunan Sun Wukong ini lelah dibandingkan dengan leluhurnya. Ia ingin para dewa melihat siapa yang akhirnya duduk di takhta. Kecepatan gerak dan lompatan tertinggi membuatnya leluasa mengejar lawan di udara. Dengan 240 HP, kesalahan saat kembali ke arena bisa mahal.

## Kampanye

### Perjalanan satu Claimant

1. **Mulai baru.** Pilih tingkat kesulitan, perangkat dan karakter. Bila ada perjalanan aktif, menu menawarkan lanjut atau konfirmasi untuk memulai perjalanan pengganti.
2. **Prolog.** Sebelas panel menceritakan dunia tanpa penguasa, janji takhta dan ancaman Death Zone. Prolog pribadi kemudian memperlihatkan alasan karakter memasuki arena.
3. **Ujian 1–5.** Sistem mengeluarkan karakter pemain dari daftar, mengacak tujuh sisanya, lalu mengambil lima lawan berbeda. Lima arena berbeda dipilih secara terpisah dari delapan arena reguler. Setiap duel dimulai dengan 3 Soul per pihak dan 120 detik.
4. **Ujian 6.** Adegan *Facing the Fallen* mempertemukan pemain dengan penguasa purba di Singgasana Obsidian. Ejekan bos dan jawaban pemain mengikuti karakter yang dipilih.
5. **Akhir.** Setelah kemenangan terakhir, epilog memperlihatkan akibat dari keinginan pemenang. Kedelapan jalur memiliki akhir masing-masing. Permainan kemudian kembali ke menu utama.

**Penyimpanan.** [SaveManager](src/core/SaveManager.gd) menyimpan perjalanan aktif di `user://campaign_save.json`. Data mencakup karakter, tingkat kesulitan, indeks tahap, urutan lawan dan arena serta perangkat. Melanjutkan permainan memulai kembali tahap yang tersimpan. Posisi petarung dan HP di tengah duel tidak dipulihkan. Keluar ke menu melalui jeda Campaign menyimpan progres tahap. Penyelesaian perjalanan membersihkan simpanan aktif.

### Kesulitan dan perilaku komputer

| Kesulitan | Interval keputusan dasar lawan biasa | Fase 1 bos · HP / gerak | Fase 2 bos · HP / gerak |
|---|---:|---:|---:|
| Pemula / Easy | 0,42 detik | 270 / 215 | 250 / 250 |
| Petarung / Medium | 0,17 detik | 310 / 230 | 295 / 276 |
| Penguasa / Hard | 0,08 detik | 330 / 242 | 335 / 296 |

Interval menunjukkan seberapa sering AI biasa menilai situasi. Waktu antarserangan juga dipengaruhi jarak, kondisi karakter dan jeda tindakan. Pada Medium dan Hard, AI lebih aktif menyambung kombo dan mengejar target di udara. Bos memakai profil keputusan terpisah.

### The First Fallen

| [Fase 1 · Penguasa berzirah](assets/ui/portraits/portrait_first_fallen.png) | [Fase 2 · Beast of the Void](assets/ui/portraits/portrait_first_fallen_phase2.png) |
|---|---|
| Serangan pedang besar disertai langkah maju. Bos memeriksa pijakan di depan sebelum melangkah. Pemain dapat memancing ayunan, menjaga jarak, lalu membalas. | Cakar menggantikan pedang. Kecepatan gerak meningkat di semua tingkat kesulitan. Serangan antitudara membuat pola lompat berulang lebih mudah dihukum. |

Menjatuhkan bos ke Death Zone memicu teleportasi kembali ke arena tanpa kehilangan Soul. Untuk memicu transformasi melalui KO, habiskan ketiga Soul fase pertama. Permainan menghentikan duel untuk dialog perubahan wujud. Raungan, guncangan kamera dan pengumuman fase kedua menandai dimulainya pertarungan berikutnya.

**Saat transformasi, bos mendapat 3 Soul penuh dan waktu kembali ke 120 detik. Soul pemain tetap seperti sebelum transformasi.** Jika pemain memasuki fase kedua dengan satu Soul, ia harus menyelesaikannya dengan satu Soul itu. Cabang waktu habis juga berlaku di tahap bos. Pemain yang unggul Soul dapat menang lewat waktu tanpa harus menghabiskan semua Soul bos.

## Arena

Sembilan arena dapat dipilih di Versus. **Arena Acak** memilih salah satu arena terbuka. Delapan arena selain Singgasana Obsidian masuk undian lima tahap awal Campaign. Nama Indonesia mengikuti [tabel lokalisasi](assets/localization/translations.csv).

| Arena | Identitas visual | Musik yang dipetakan |
|---|---|---|
| [Reruntuhan Sekolah](src/stages/RuinedSchoolStage.tscn) | Reruntuhan batu, cahaya obor dan jurang di bawah arena | Belum dipetakan |
| [Reruntuhan Kuil](src/stages/TempleRuinStage.tscn) | Kuil naga, patung batu dan pijakan gantung. Lokasi tutorial | `stage_temple_ruin` |
| [Laboratorium Genetika](src/stages/MadLabStage.tscn) | Tangki cairan dan struktur mekanis laboratorium | `stage_mad_lab` |
| [Air Terjun Magis](src/stages/MagicWaterfallStage.tscn) | Air terjun bercahaya bulan dengan ornamen langit | `stage_magic_waterfall` |
| [Ngarai Barat Gersang](src/stages/WildWestStage.tscn) | Dataran tinggi di antara tebing dan peninggalan kuno | `stage_wild_west` |
| [Taman Rahasia Kahyangan](src/stages/HeavenSecretStage.tscn) | Taman di atas awan di bawah naungan bonsai | `stage_heaven_secret` |
| [Atap Gedung](src/stages/RooftopStage.tscn) | Ring latihan, samsak dan siluet kota saat senja | `stage_rooftop` |
| [Singgasana Obsidian](src/stages/ThroneRoomStage.tscn) | Ruang gotik dengan takhta berduri milik The First Fallen | Belum dipetakan |
| [Grand Velvet Lounge](src/stages/GrandVelvetLoungeStage.tscn) | Restoran di ketinggian dengan panorama kota neon di tengah hujan | Belum dipetakan |

[ThronePlatformStage](src/stages/ThronePlatformStage.tscn) terdaftar di GameManager tetapi tidak ditawarkan oleh pemilih arena. Arena ini tidak dihitung sebagai pilihan kesepuluh. Elemen latar seperti tangki dan air terjun berfungsi sebagai identitas visual dalam uraian ini.

## Presentasi

### Gambar, antarmuka dan kamera

FALLEN memakai gaya pixel art modern 16/32-bit untuk pertarungan. Resolusi acuan 1280 × 720 dengan rasio 16∶9. Penyaringan tekstur terdekat dan penyelarasan ke piksel menjaga ketajaman sprite. [Metal Mania](assets/fonts/MetalMania-Regular.ttf) menjadi font utama. Potret karakter menghubungkan layar pemilihan, dialog dan tampilan pertarungan.

- **Sebelum bertarung.** Kartu pemain menunjukkan perangkat, karakter dan status siap. Pemilihan arena menampilkan pratinjau. Layar muat menjembatani perpindahan menuju arena. Hitung mundur dan seruan Ready serta Fight memberi tanda kapan duel dimulai.
- **Saat bertarung.** HUD menampilkan HP, Soul dan waktu. Penanda di atas petarung membantu membedakan pemain. Indikator tepi menunjukkan petarung di luar bingkai. Kamera bersama mengikuti persebaran petarung. Efek lompatan kedua, benturan dan blok membantu pemain membaca hasil aksi.
- **Jeda.** Pilihan berubah menurut mode. Versus menyediakan tanding ulang dan pemilihan karakter. Latihan menyediakan reset posisi. Tutorial menyediakan ulangi tutorial. Campaign menyembunyikan tanding ulang saat jeda dan menyediakan penyimpanan saat keluar ke menu.
- **Hasil.** Kamera menunggu pemenang mendarat sejenak, mendekat dan menampilkan pose kemenangan. Di Campaign, layar kalah memisahkan pilihan mencoba lagi dan meninggalkan perjalanan.

### Aset dan suara

| Kelompok | Peran di permainan |
|---|---|
| [Video pembuka](assets/Scene/opening.ogv) dan [ilustrasi cerita](assets/Scene) | Pembuka, sebelas panel dunia, latar masing-masing Claimant, pertemuan bos, transformasi dan epilog |
| [Sprite](assets/characters) dan [potret](assets/ui/portraits) | Animasi per karakter, kartu pemilihan dan dua wujud bos |
| [Lingkungan](assets/stages) dan [gambar pilihan arena](assets/ui/stages) | Latar panggung, platform, lapisan paralaks dan pratinjau |
| [Efek Aron](assets/vfx/aron) dan [efek pertarungan](src/combat) | Penekanan gerak, lompatan kedua dan kontak pukulan |
| [Musik](assets/musics/bgm) | Tema menu utama, prolog dunia dan enam tema arena |
| [Efek suara](assets/musics/sfx) dan [intro duel](assets/musics/match_intro) | Navigasi, teks dialog, gerak, blok, KO, kemunculan kembali, hitung mundur dan kemenangan |

AudioManager mengatur perpindahan musik dan memisahkan bus Master, BGM dan SFX. Bila ID arena tidak memiliki pemetaan, pemutar musik arena menghentikan BGM sebelumnya. Tabel arena mencatat pemetaan kode. Kualitas suara dan keseimbangan volume memerlukan uji dengar.

## Produksi

### Tim Noxvera Game Design

Kredit mengikuti GDD referensi.

| Anggota | Tanggung jawab |
|---|---|
| Muhammad Mikail Musa | Manajemen proyek, jadwal dan integrasi tim |
| Nanda Ilham Fadlika | Pemrograman utama, sistem pertarungan dan integrasi engine |
| Galang Saputra | Rekayasa 2D, desain sistem, arena dan penulisan |
| Riani Aprianti | Penulisan utama, dunia cerita dan dialog |
| Rano Alamsyah | Mekanik permainan, kontrol dan antarmuka |
| Kemal Fazani | Aset visual, integrasi audio, pengujian dan keseimbangan |

### Peta implementasi

| Area | Sumber acuan |
|---|---|
| Godot 4.7, GDScript, Forward Plus, scene awal dan autoload | [project.godot](project.godot) |
| Mode, pemain, aturan, pemuatan, progres | [GameManager](src/core/GameManager.gd) dan [SaveManager](src/core/SaveManager.gd) |
| Input dan pilihan perangkat | [PlayerInput](src/core/PlayerInput.gd), [CharacterSelect](src/ui/CharacterSelect.gd), [CampaignCharacterSelect](src/ui/CampaignCharacterSelect.gd) |
| Menu dan alur pembelajaran | [MainMenu](src/ui/MainMenu.gd), [TutorialOverlay](src/ui/TutorialOverlay.gd), [PauseMenu](src/ui/PauseMenu.gd) |
| Gerak, pertahanan, statistik dan serangan | [FighterBase](src/characters/FighterBase.gd), [skrip karakter](src/characters), [CombatData](src/combat/CombatData.gd), [Hitbox](src/combat/Hitbox.gd), [Hurtbox](src/combat/Hurtbox.gd) |
| AI dan transformasi bos | [FighterAIController](src/core/FighterAIController.gd), [TheFirstFallen](src/characters/TheFirstFallen.gd) |
| Arena, eliminasi, waktu dan tampilan | [StageSelect](src/ui/StageSelect.gd), [BaseStage](src/stages/BaseStage.gd), [HUD](src/ui/HUD.gd), [kamera](src/core/BrawlhallaCamera.gd) |
| Cerita dan bahasa | [StoryDatabase](src/core/StoryDatabase.gd), [VisualNovelPlayer](src/ui/cutscenes/VisualNovelPlayer.gd), [LocalizationManager](src/core/LocalizationManager.gd) |
| Musik, efek dan volume | [AudioManager](src/core/AudioManager.gd), [AudioSettingsGroup](src/ui/AudioSettingsGroup.gd) |

**Batas verifikasi.** Edisi ini mendokumentasikan konfigurasi, aset dan logika proyek lokal. Angka adalah parameter kode. Uraian strategi merupakan interpretasi dari parameter tersebut. Dukungan sistem operasi rilis, performa, kenyamanan kontrol bersama, hasil uji dengar dan keseimbangan pertandingan belum disertifikasi dalam dokumen ini.

## Naskah

**Peringatan spoiler.** Lampiran memuat prolog umum dan delapan jalur cerita dari teks Indonesia di [StoryDatabase.gd](src/core/StoryDatabase.gd). Urutan per jalur mengikuti perjalanan pemain. Tanda kutip pembungkus dialog dilepas dan label pembicara pada percakapan bos ditambahkan untuk memudahkan pembacaan.

### Prolog dunia

1. Dunia dalam kekacauan... Alam ini telah lama kehilangan sang penguasa.
2. Namun, sebuah legenda purba tetap bertahan melintasi zaman.
3. Sebuah takhta kekuasaan legendaris... yang hanya dikenal sebagai The Fallen.
4. Dikisahkan bahwa barang siapa yang berhasil mendudukinya akan dianugerahi kekuatan mutlak... dan pengabulan tanpa syarat atas ambisi terdalam mereka.
5. Para penantang dari setiap sudut dunia yang hancur. Mereka dikenal sebagai... The Claimants.
6. Mereka berkumpul di atas arena melayang yang brutal dan tanpa ampun.
7. Seorang penguasa tidak dipilih oleh garis darah atau moralitas, melainkan oleh keahlian bertarung jarak dekat, presisi, dan tekad bertahan hidup di atas platform.
8. Satu kesalahan, satu langkah ceroboh, dapat melempar petarung ke dalam jurang kehampaan abadi... sang Death Zone.
9. Mereka bertarung bukan demi satu tujuan yang sama. Setiap Claimant memikul masa lalu mereka, tujuan mereka... dan ambisi gelap mereka masing-masing.
10. Satu takhta... begitu banyak ambisi yang saling berbenturan.
11. Di dunia ini, kekuasaan tak pernah diwariskan. Kekuasaan... harus direbut!

### Jalur Aron

**Prolog**

Setiap pagi aku bangun jam lima, memasang handwrap, dan memukul samsak sampai buku jariku kebas. Di dinding kamarku, tatapan para pahlawan anime laga ini selalu mengingatkanku... bahwa takdir besar sedang menungguku.

Hahaha! Lihat si Aron, masih saja main tinju-tinjuan sendirian pakai kacamata tebal itu! Sadar diri woy, kau itu cuma anak culun yang kebanyakan nonton kartun!

(Mengepalkan tangan, menunduk getir) 'Mereka menertawakanku. Latihan keras bertahun-tahun dianggap lelucon, dan keringatku dicap delusi murahan. Tak seorang pun mau melihat siapa aku sebenarnya...'

Baiklah. Kalau dunia menganggapku gila, maka aku akan rebut takhta itu dan membuktikan pada kalian semua... bahwa akulah sang karakter utama!

**Pertemuan di singgasana**

**The First Fallen** — Bocah dengan sarung tinju dan delusi kepahlawanan... Kau kira takhta penciptaan ini panggung dongengmu? Tunjukkan padaku apakah jiwamu layak, atau kau hanya sampah fana yang akan terlempar ke jurang!

**Aron** — Protagonis tidak pernah lari di babak klimaks! Pasang kudakudamu, Raja Tua!

**Perubahan wujud**

**The First Fallen** — ROOOAAARRR! KAU PIKIR BISA MENUMBANGKANKU DENGAN PUKULAN MAINAN ITU?! SAKSIKAN KEKUATAN SEJATI THE FALLEN!

**Aron** — Mau kau berubah jadi monster sebesar apa pun... di babak akhir, pahlawanlah yang berdiri tegak!

**Epilog**

Dengan satu dentuman tinju terakhir yang memecah hening koloseum, sang penguasa purba terhempas ke jurang ketiadaan.

Lihat ini, dunia. Figuran yang dulu kalian remehkan... sekarang memegang takdir kalian semua.

### Jalur Mike

**Prolog**

Empat tahun... ratusan cangkir kopi sachet, revisi bab empat sebanyak tiga belas kali, dan ribuan jam tidur yang kukorbankan. Hari ini, draf skripsi bersampul tebal ini akhirnya selesai dijilid rapi. Tinggal selangkah lagi menuju toga dan kebebasan.

Mohon maaf, Saudara Mike. Karena ruang sidang lantai tiga hancur tertimpa petarung liar turnamen Fallen, jadwal ujian Anda dibatalkan. Sesuai regulasi sistem, Anda wajib membayar UKT semester sembilan besok pagi, atau status Anda resmi Drop Out.

(Mencengkeram kerangka besi kursi lipat kuliah dan menyandarkannya di pundak) 'Empat tahun begadang, dan sekarang kalian mau DO-kan aku begitu saja?! Persetan dengan birokrasi kampus! Kalau Takhta Fallen bisa mengabulkan apa saja... maka kursi lipat ini yang akan meratakan siapa pun di atas sana demi ijazah kelulusanku!'

**Pertemuan di singgasana**

**The First Fallen** — Membawa kursi lipat besi ke hadapan takhta penciptaan... Betapa hinanya manusia fana selemah dirimu.

**Mike** — Tanda tangan kelulusan dan ganti rugi biaya UKT-ku! Minggir dari kursi itu sebelum kepalamu kupukul rata!

**Perubahan wujud**

**The First Fallen** — KEMARAHAN SEPELE DARI HEWAN TERNAK BIROKRASI! AKU AKAN MEMBAKAR SEGALA HARAPANMU MENJADI ABU!

**Mike** — Kau tidak tahu rasanya begadang bertahun-tahun cuma untuk dihancurkan begitu saja... MAJU SINI KAU MONSTER SKRIPSI!

**Epilog**

Dengan satu hantaman kursi lipat besi yang menggema ke seluruh semesta, wujud purba The First Fallen hancur lebur dan terhempas ke jurang ketiadaan.

(Duduk di takhta Fallen sambil menyandarkan kursi besi berlumur debu) 'Dengar ini, semesta! Dengan kuasa mutlak takhta ini... skripsiku resmi LULUS predikat Dengan Pujian tanpa revisi, dan birokrasi kampus resmi kububarkan!'

### Jalur Rin

**Prolog**

Dari fajar hingga senja, jemariku diajarkan hanya untuk memintal benang dan menatap lantai kayu yang sama. Mereka bilang batas tertinggi seorang perempuan adalah dinding rumah ini... Tapi dari balik jendela, aku selalu mendengar panggilan langit yang tak bertepi.

Berhenti di situ, Rin! Kau berani membawa langkahmu ke gelanggang luar?! Tempatmu adalah merajut kain, bukan menumpahkan darah di arena pertarungan kotor! Tradisi keluarga ini pantang dinodai oleh pembangkang sepertimu!

(Membuka peti rahasia pusaka neneknya yang memancarkan pendar nebula kosmik) 'Kalian menenun benang hanya untuk membelenggu sayap kami... tapi nenek mewariskan kain ini untuk membebaskanku. Jika tradisi kalian hanya melahirkan sangkar, maka dengan selendang bintang ini, aku sendiri yang akan menenun takdirku!'

(Selendang leluhur melilit lembut di tangannya memancarkan pendar energi kosmik yang membara) 'Ikatan tradisi ini resmi berakhir. Dengan selendang pusaka ini, tak ada lagi yang bisa mendikte batas langkahku. Takhta The Fallen... aku datang untuk merebutmu!'

**Pertemuan di singgasana**

**The First Fallen** — Gadis penenun dengan sehelai kain sutra rapuh... Kau berani menantang takdir yang dijaga ribuan bilah kehancuran?

**Rin** — Kain ini bukan sekadar rajutan benang, melainkan titian martabat dan keadilan. Waktunya keangkuhanmu berakhir di sini.

**Perubahan wujud**

**The First Fallen** — KEADILAN ADALAH ILUSI PARA PENGECUT! KEPALAMU AKAN MEREMUK DI BAWAH CAKARKU!

**Rin** — Bahkan bintang paling terang pun terbit dari kegelapan yang pekat. Rehatlah, monster nestapa... selendang ini yang akan menyucikanmu!

**Epilog**

Pusaran cahaya nebula selendang kosmik Rin membelah angkasa dengan keanggunan mutlak. Sang penguasa purba terhempas dari takhtanya, hancur terkubur ke dalam kehampaan jurang ketiadaan.

(Duduk anggun dan bermartabat di Takhta The Fallen, membiarkan selendang sutra kosmiknya menyelimuti singgasana) 'Untuk kalian yang pernah membelenggu dan meremehkan langkah kami, saksikanlah. Era baru peradaban kini bermula di bawah naungan takhta ini.'

### Jalur Muslan

**Prolog**

Bagiku, musik bukan sekadar susunan nada... tapi napas dan kejujuran hidup. Di panggung kayu beraroma asin laut ini, di hadapan orang-orang sederhana yang mendengarkan dengan hati, aku merasa laguku benar-benar memiliki jiwa.

Bawa pulang sampah ini, Anak Pantai! Lirikmu terlalu idealis dan aransemenmu kampungan, tidak ada nilai jualnya di industri! Pasar hanya butuh lagu pop instan, bukan rintihan sok puitis dari pengamen!

(Mengencangkan tali hardcase gitarnya di pundak) 'Jika telinga industri kalian terlalu tuli untuk mendengar kejujuran... maka aku akan menduduki Takhta The Fallen. Kan kujadikan seluruh semesta ini panggung pribadiku, dan kalian semua dipaksa untuk mendengarkan!'

**Pertemuan di singgasana**

**The First Fallen** — Pengamen jalanan berpenampilan lusuh... Tempat ini dibangun di atas tumpukan tulang, bukan nyanyian cengeng penyesalan!

**Muslan** — Darah atau musik, sama saja, Bos. Dua-duanya butuh rasa sakit biar orang mau dengar. Ayo selesaikan lagu ini.

**Perubahan wujud**

**The First Fallen** — AKU AKAN MEREMUKKAN SETIAP SENAR DAN TULANG DI TUBUHMU! KEMATIAN ADALAH SATU-SATUNYA NADA YANG TERSISA!

**Muslan** — Distorsi suaramu jelek banget. Biar kubereskan aransemennya!

**Epilog**

Dengan satu hantaman hardcase dan dentuman akord nada distorsi terakhir yang membelah semesta, sang penguasa purba terhempas ke jurang ketiadaan. Panggung para dewa kini sunyi... menyisakan petikan senar sang musisi jalanan.

(Duduk santai di Takhta The Fallen sambil menyandarkan tas gitarnya di singgasana batu) 'Akhirnya... sebuah panggung megah tanpa ada produser serakah yang bisa mematikan mikrofonku. Tarik napas, pasang telinga kalian baik-baik... Dengarkan laguku, seluruh semesta!'

### Jalur Kemet

**Prolog**

Di dalam keheningan cairan hijau ini, aku tidak punya nama... hanya nomor subjek K-07. Mesin-mesin dingin ini terus menyuntikkan serum ke urat nadiku, memaksaku bermutasi menjadi senjata hidup pesanan mereka.

PERINGATAN! Mutasi genetik K-07 tidak stabil! Cakar bio-metalik menolak kode kendali! Subjek dicap 'PRODUK GAGAL', aktifkan protokol pemusnahan sekarang juga!

(Kaca tabung meledak hancur! Kemet menyeringai buas memperlihatkan taringnya) 'Produk gagal?! Kalian yang menanamkan taring dan cakar ini ke tubuhku, dan sekarang kalian takut melihat ciptaan kalian sendiri?! Mulai detik ini, aku bukan kelinci percobaan... akulah pemangsa puncak!'

(Menatap ke arah pusaran koloseum langit The Fallen sambil mencengkeram cakar berurat merahnya) 'Kudengar di atas sana ada singgasana yang menjanjikan kuasa mutlak bagi siapa pun yang bertahan hidup. Takhta itu akan kujadikan puncak rantai makananku!'

**Pertemuan di singgasana**

**The First Fallen** — Ciptaan rusak yang merangkak keluar dari tabung buangan... Logam karatan di tanganmu itu adalah simbol aib kegagalan!

**Kemet** — Logam ini... yang akan merobek lehermu dan merebut singgasanamu! RRRGH!

**Perubahan wujud**

**The First Fallen** — KAU INGIN MELIHAT MONSTER SEJATI?! BENTUK CACATMU ITU BUKAN TANDINGAN BAGI KUTUKAN KEHAMPANANKU!

**Kemet** — Bagus... monster lawan monster. Kita buktikan cakar siapa yang lebih dalam menembus daging!

**Epilog**

Dengan satu terobosan cakar mematikan, The First Fallen terhempas ke jurang ketiadaan. Di atas singgasana purba, sang pemangsa puncak kini memegang takdir semesta.

(Duduk congkak di atas Takhta The Fallen sambil menancapkan cakar logamnya ke singgasana batu hitam) 'Siapa sekarang yang kalian sebut produk gagal?! Biarkan para ilmuwan itu gemetar di balik sangkar mereka... Karena dari takhta ini, seluruh semesta resmi menjadi wilayah perburuanku!'

### Jalur Butler

**Prolog**

Keramahan, ketepatan rasa, dan dedikasi tanpa cela. Selama bertahun-tahun, aku menuangkan jiwa ke dalam setiap tetes koktail di balik meja bar marmer ini. Semua tamu memuji keanggunanku... dan aku mengira kerja keras ini dihargai.

Kau dipecat, Butler! Mulai besok ada keponakanku yang menggantikan posisimu. Pesangon? Jangan bermimpi! Kau itu cuma pelayan rendahan yang gampang diganti. Ambil serbet bekasmu dan enyah dari tempatku!

(Menatap serbet kain di lengannya yang tiba-tiba meluap dalam pusaran api magis) 'Keanggunan tanpa kekuasaan hanyalah kesia-siaan seorang budak. Jika melayani manusia tamak hanya berujung penghinaan, maka aku akan menduduki Takhta The Fallen. Mulai hari ini, seluruh semesta yang akan melayaniku!'

**Pertemuan di singgasana**

**The First Fallen** — Pelayan yang terbiasa menuangkan anggur untuk orang lain... Takhta ini bukan panggung bagi budak yang tak berdaya.

**Butler** — Justru karena aku telah melihat betapa rakusnya para majikan, aku tahu nilai mutlak dari kekuasaan. Mari kita selesaikan pesanan Anda.

**Perubahan wujud**

**The First Fallen** — KAU HANYA SERANGGA BERPAKAIAN RAPI! RASAKAN KEPUTUSASAAN DARI KEHAMPANAN MUTLAK!

**Butler** — Pelayanan sekasar ini tidak ada dalam daftar menu saya. Waktunya melunasi seluruh tagihan Anda!

**Epilog**

Dengan satu kibasan cambukan api mutlak, The First Fallen terhempas ke jurang ketiadaan. Pelayanan kasar sang penguasa purba telah usai... berganti keanggunan sang tuan baru.

(Duduk bersilang kaki anggun di singgasana Takhta The Fallen sambil memegang piala anggur emas) 'Mulai detik ini, tak ada lagi tuan yang bisa membuangku. Seluruh kemewahan dan takdir semesta kini resmi tunduk di bawah telunjukku.'

### Jalur Om Hami

**Prolog**

Segelas kopi hitam panas, sebatang rokok, dan angin malam yang tenang. Bagi orang seusiaku, tugas paling berharga adalah memastikan anak-anak kampung bisa tidur nyenyak tanpa rasa takut.

Gawat, Om Hami! Ada dua makhluk misterius saling hantam di gang depan! Gerobak dagangan warga hancur lebur, pagar rumah roboh semua! Mereka tidak mau berhenti!

(Mengisap rokoknya dalam-dalam sambil menyandarkan tongkat kayu ronda di pundaknya) 'Sudah lewat jam sepuluh malam masih bikin onar sampai merusak lapak warga. Di kampung ini aturan tetap aturan. Waktunya takhta itu kutertibkan sendiri!'

**Pertemuan di singgasana**

**The First Fallen** — Pria beraroma tembakau dengan sebatang kayu lapuk... Kau datang ke altar suci para penguasa tanpa rasa hormat sedikit pun.

**Om Hami** — Suci apaan? Berisiknya kedengaran sampai ke RT sebelah, tongkrongan warga jadi kacau. Cepat turun, jangan bikin masalah lagi.

**Perubahan wujud**

**The First Fallen** — LANCANG! AKU AKAN MENCABIK DAGINGMU HINGGA TAK ADA LAGI YANG MENGENALIMU!

**Om Hami** — Nah kan, dibilangin baik-baik malah ngamuk kayak orang kesurupan. Waktunya jam malam, Tong!

**Epilog**

Dengan satu ketukan tegas tongkat kayu rondanya, The First Fallen terhempas ke jurang ketiadaan. Jam malam semesta kini resmi ditegakkan.

(Duduk selonjoran santai di Takhta The Fallen sambil mengisap rokok dan menyandarkan tongkat kayunya) 'Kursinya lumayan empuk juga buat ronda malam. Nah... sekarang seluruh wilayah aman, tertib, dan tidak ada lagi bocah nakal yang bikin keributan. Waktunya istirahat.'

### Jalur Sunkibo

**Prolog**

Menghabiskan hari dengan tidur siang di atas awan, makan buah persik manis, dan menikmati semilir angin surgawi. Bagiku, hidup di kahyangan ini sudah cukup damai... sebelum para dewa tua itu mulai membuka mulut.

Hahaha! Lihatlah kera kecil keturunan Sun Wukong itu. Memakai kacamata culun dan hanya bisa bermalas-malasan! Dia hanyalah aib keluarga yang tidak punya bakat sedikit pun!

(Menyandarkan tongkat saktinya di pundak, menyeringai nakal penuh percaya diri) 'Terus saja kalian memuji kakek buyutku! Jika langit ini terlalu sombong untuk melihatku... maka aku akan rebut Takhta The Fallen dan memaksa kalian semua menunduk padaku!'

**Pertemuan di singgasana**

**The First Fallen** — Darah kera mitologi yang kekanakan... Takhta ini bukan arena sirkus untuk memuaskan rasa haus pengakuan dari kaum langitmu.

**Sunkibo** — Haha! Sirkus atau bukan, penontonnya megah banget, kan? Ayo buktikan apakah gelarmu sebagai raja tua bukan sekadar omong kosong!

**Perubahan wujud**

**The First Fallen** — KERA KURANG AJAR! AKU AKAN MEREMUKKAN MAHKOTA ITU BERSAMA TENGKORAK KEPALAMU!

**Sunkibo** — Wah, akhirnya wujud monstermu keluar juga! Kakekku dulu menghajar ratusan monster sepertimu. Sekarang giliranku!

**Epilog**

Dengan satu ayunan tongkat emas yang memanjang membelah angkasa, The First Fallen terhempas ke jurang ketiadaan. Takhta para dewa kini dikuasai oleh sang pewaris kera sakti.

(Duduk bersila santai di Takhta The Fallen sambil mengunyah buah persik manis, tertawa puas menantang langit) 'Woy, para dewa di kahyangan! Buka mata kalian lebar-lebar! Lihat siapa sekarang penguasa baru semesta... Masih berani mengabaikan Sunkibo?! Hahaha!'
