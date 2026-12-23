# FALLEN — Audit alur pertandingan

## Kondisi awal

Godot 4.7.2 stable ed1daf0bf, branch main, HEAD 0f26da0. Sebelum audit ada delapan file tracked yang berubah di GameManager, CampaignCharacterSelect, CharacterSelect (script dan scene), MainMenu, PlayerCard (script dan scene) dan TrainingSelect. Empat file untracked mencakup CharacterPreviewSprite beserta UID dan dua berkas sementara Effekseer. Perubahan tersebut dipertahankan, termasuk pemilihan Training yang baru.

## Alur dan kepemilikan data

- MainMenu memanggil GameManager yang bertahan lintas scene. VS Player dan VS COM memakai CharacterSelect. Pada VS COM, P1 memilih lawan dan kesulitan. Roster membawa ID pemain, karakter dan perangkat ke StageSelect. Penanda transisi dan validasi roster melindungi perpindahan scene.
- StageSelect mengunci pilihan sebelum launch_match. GameManager meminta pemuatan threaded, LoadingScreen menunggu resource dan transisi visual, kemudian memasang PackedScene arena. BaseStage menghubungkan fighter, input, HP, stok dan HUD. Timer pertandingan berjalan di jalur fisika.
- TrainingSelect memilih karakter dan arena langsung, memasangkan P1 dengan Dummy dan menonaktifkan timer. Pemilihan dari menu pause memakai overlay.
- CampaignCharacterSelect menentukan hero dan perangkat. CampaignStoryScene mengantar ke rangkaian arena dan lawan. Progres disimpan terpisah dari sesi yang aktif.
- PauseMenu mengatur pause, resume dan rematch. BaseStage memakai match_over untuk menjaga hasil tunggal dan menampilkan banner HUD. CampaignDefeatOverlay menjaga aksi ulang dengan _action_emitted. Kemenangan Campaign meneruskan ke trial berikutnya. Rematch VS memuat ulang arena tanpa melewati Main Menu.

## Diagnosis dan perubahan produksi

| File | Temuan dan perbaikan |
|---|---|
| [GameManager.gd](src/core/GameManager.gd) | go_to_main_menu sebelumnya hanya mengganti scene. Simulasi keluar Campaign menyisakan dua peserta, indeks 3, Mad Lab dan batas 120 detik. Training mewarisi pilihan dan VS menerima 120 detik. Sekarang hanya saat keluar ke menu, sesi dilepas, pause dimatikan, target dikosongkan dan default VS 99 detik, 3 stok dipulihkan. Data simpan Campaign tidak dihapus. |
| [StageSelect.gd](src/ui/StageSelect.gd) | Navigasi vertikal menganggap baris kedua hanya indeks 7. Kini memakai kolom grid dan membatasi kolom terakhir ke pilihan yang tersedia. Tombol F tertahan saat panel ditutup sempat mengunci arena. Pembaca input kini disinkronkan saat panel ditutup dan konfirmasi ditolak selama terkunci atau panel terbuka. |
| [PauseMenu.gd](src/ui/PauseMenu.gd) | Pause dan restart dikonsumsi sebelum aksi. Sinyal internal before_resume menggantikan practice_resumed agar tombol yang ditahan dapat disampel sebelum permainan berjalan kembali. |
| [BaseStage.gd](src/stages/BaseStage.gd) | Hubungkan pembaca PlayerInput manusia ke before_resume. Sebelumnya F yang ditahan saat pause memicu ATTACK setelah resume. Hapus jalur R kedua karena PauseMenu juga menangani restart. Ini risiko pemanggilan ganda, belum terbukti terjadi dua kali. Timer tunggu respawn biasa dan Tutorial kini ikut pause, durasi tetap. |
| [CampaignDefeatOverlay.gd](src/ui/CampaignDefeatOverlay.gd) | Uji render menghasilkan error di baris 225 ketika Retry melepas scene sebelum pemanggilan get_viewport().set_input_as_handled(). Sekarang input dikonsumsi sebelum Retry atau aktivasi tombol yang dapat memindahkan scene. |

Tidak ada perubahan pada mekanisme combat, statistik, AI, audio, aset, Effekseer, desain hasil maupun Settings.

## Pengujian otomatis dan runtime

Skrip uji lokal di .godot memakai sinyal tombol menu, event keyboard sintetis dan scene proyek. Hasil pertandingan dipercepat lewat trigger_ring_out pada fighter. Tidak ada penggantian rumus combat. Uji Campaign menggunakan salinan SaveManager dalam memori dengan jalur simpan terisolasi. Audio memakai driver Dummy.

- Pemeriksaan kompilasi Godot memeriksa 69 script, 0 gagal. Startup headless 120 frame keluar dengan kode 0. git diff --check lulus dengan peringatan LF/CRLF pada empat script seleksi lama.
- flow_baseline dan flow_edges membandingkan kondisi sebelum dan sesudah. Roster menu kini kosong, indeks Campaign 0, Training kembali ke pilihan awal dan VS 99 detik. Turun dari 1 menuju 8, naik dari 7/8/9 menuju 0/1/2. F tertahan tidak mengunci arena atau memicu serangan saat resume. Fighter tetap DEAD selama pause dan kembali aktif setelah resume.
- flow_rounds dijalankan headless dan diulang dengan render Vulkan untuk VS COM → Main Menu → VS Player → Main Menu → Training → Main Menu. Masing-masing mencatat tiga loading, lima arena termasuk dua rematch, nol pemeriksaan gagal.
- flow_story dengan render Vulkan menguji Training → Main Menu → Campaign → Main Menu → VS Player. Setelah perbaikan Retry, enam loading dan enam arena termasuk retry, trial kedua dan rematch, nol pemeriksaan gagal dan tanpa error script. Screenshot kemenangan diperiksa langsung, banner Stage 1 dan hitung mundur trial 2 terlihat.

| Mode | Hasil runtime |
|---|---|
| VS COM | Om Hami melawan Butler di Mad Lab. Slot kedua AI, label HUD sesuai, COM menang. Rematch memuat arena sekali dengan pilihan sama. |
| VS Player | Om Hami dan Kemet di Ruined School. Roster dan label sesuai, P1 menang. Pada kedua jalur VS, HP dan timer stabil saat pause, timer berlanjut sesudah resume. Ring-out dipanggil dua kali pada stok terakhir, stok berakhir di 0 dan banner sesuai. R membuka satu arena baru, stok kembali 1 sesuai pilihan uji. |
| Training | Pilihan baru dimulai dari Temple Ruin. Om Hami dan Dummy masuk Ruined School tanpa timer aktif. Keluar ke menu melepaskan scene. |
| Campaign | Easy dengan perangkat keyboard kedua, Om Hami melawan Sunkibo di Heaven Secret, waktu 120 detik. Kalah, Retry di arena yang sama, menang dan lanjut Grand Velvet Lounge. Simpan uji mencatat trial 2. VS berikutnya tidak mewarisi sesi Campaign. |

Pada jalur yang diuji, referensi lemah scene lama kosong setelah kembali ke menu dan rematch VS. Tidak ada transisi macet atau loading VS ganda yang teramati.

## Bukti render lokal

Tangkapan Godot berada di cache .godot yang tidak ikut Git. Salin terpisah jika perlu dibagikan.

[VS COM](.godot/flow_com.png) · [Hasil VS COM](.godot/flow_com_result.png) · [Training](.godot/flow_training.png)

[Campaign](.godot/flow_story.png) · [Kalah](.godot/flow_defeat.png) · [Menang](.godot/flow_story_win.png) · [Pause](.godot/flow_pause.png) · [VS Player](.godot/flow_pvp.png) · [Hasil VS Player](.godot/flow_pvp_result.png)

## Keterbatasan dan tindak lanjut

- Belum ada sesi manual dengan controller fisik, P3/P4, pertandingan penuh lewat serangan biasa, TIME OVER, boss, epilog, seluruh arena, atau uji kegagalan file loading. Input sintetis dan pemanggilan sinyal tidak membuktikan semua jalur fokus tombol atau kualitas audio.
- Godot melaporkan lima objek ObjectDB saat proses uji lintas scene ditutup. Beberapa uji singkat juga melaporkan resource masih digunakan. Pelepasan node arena sudah terukur, tetapi penyebab objek tersisa dan pertumbuhannya dalam sesi panjang belum terbukti. Bandingkan log verbose untuk satu dan banyak siklus sebelum mengubah lifecycle pemuatan.
- Uji manual berikutnya sebaiknya mengulang pergantian mode memakai controller, termasuk tahan tombol saat resume, lalu menyelesaikan Campaign dan menguji TIME OVER. Tidak ada commit atau push.
