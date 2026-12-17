# AGENTS.md — FALLEN

Pedoman kerja AI coding agent untuk proyek game FALLEN.

## 1. Konteks proyek
- Engine: Godot 4.7
- Bahasa utama: GDScript
- Gaya visual: modern high-quality 16-bit / 32-bit pixel art
- Arah permainan: game fighting 2D PvP dengan elemen isekai
- Repository: https://github.com/nandailhamfadlika/Fallen.git
- Branch utama yang diketahui: main
- Folder kerja lokal: C:\PemGame

Informasi ini adalah konteks awal. Periksa project.godot, struktur folder, scene, script, dan konfigurasi aktual sebelum mengambil keputusan. Jangan menganggap fitur atau struktur yang disebutkan pasti masih sama.

## 2. Keamanan proyek dan Git
Jangan melakukan tindakan Git atau perubahan destruktif tanpa persetujuan eksplisit pengguna.

Dilarang tanpa persetujuan:
- git commit, git push, git push --force, atau git push --force-with-lease
- git reset --hard, git clean, menghapus file/folder atau branch
- git rebase, cherry-pick, merge, atau mengubah riwayat commit
- mengganti branch atau remote repository
- menimpa perubahan lokal yang sudah ada
- menjalankan migrasi, batch edit, atau operasi massal berisiko

Sebelum mengedit:
1. Periksa git status --short --branch.
2. Periksa branch aktif dan perubahan lokal.
3. Jangan menghapus atau menimpa perubahan yang bukan bagian tugas.
4. Jika ada perubahan yang tidak dipahami, berhenti dan laporkan.
5. Untuk perubahan besar/berisiko, jelaskan file dan dampaknya terlebih dahulu.

Default: kerjakan lokal saja. Jangan commit atau push. Pengguna menentukan kapan perubahan di-commit dan di-push.

## 3. Pertahankan fitur dan arsitektur
- Inspeksi implementasi yang ada sebelum membuat sistem baru.
- Utamakan perubahan sekecil mungkin.
- Jangan mengganti nama, memindahkan, menghapus, atau membuat ulang scene, node, script, resource, autoload, input action, atau folder tanpa alasan jelas.
- Jangan membuat sistem duplikat jika fungsi serupa sudah tersedia.
- Pertahankan kompatibilitas scene, signal, resource path, dan autoload.
- Jangan mengubah fitur yang tidak terkait.
- Jangan menghapus kode/aset yang tampak tidak digunakan sebelum memeriksa seluruh referensinya.
- Refactor besar harus dijelaskan beserta risiko dan alternatif minimalnya.

## 4. Standar Godot 4.7
- Targetkan Godot 4.7, bukan Godot 3 atau versi lama.
- Gunakan API, properti, signal, dan sintaks yang sesuai Godot 4.7.
- Jangan menebak nama API; periksa dokumentasi/definisi yang tersedia.
- Ikuti pola kode proyek jika masih valid.
- Hindari perubahan format atau konfigurasi otomatis yang tidak diperlukan.
- Jangan mengubah versi proyek atau pengaturan rendering/input global tanpa izin.
- Gunakan tipe data dan return type yang jelas sesuai pola proyek.
- Pastikan referensi node, signal, resource path res://, autoload, dan input action benar.
- Jangan mengedit .tscn, .tres, project.godot, atau konfigurasi secara massal tanpa memeriksa dampaknya.

## 5. Aset visual dan identitas FALLEN
- Pertahankan gaya modern high-quality 16-bit / 32-bit pixel art.
- Jangan mengganti sprite/desain karakter, logo, background, font, UI, atau aset tanpa persetujuan.
- Jangan membuat ulang karakter dari referensi jika tugasnya hanya mengintegrasikan aset yang sudah ada.
- Jika detail karakter harus tetap persis, gunakan sprite asli sebagai aset terpisah; jangan mengandalkan generasi ulang gambar komposit.
- Background tidak boleh berisi teks menu/tombol jika seharusnya berupa UI interaktif Godot.
- Pertahankan font dan aset UI yang ada kecuali diminta berubah.
- Jangan mengubah ukuran, pivot, filtering, compression, atau import settings aset tanpa memeriksa dampaknya.
- Jangan menghapus aset sebelum memastikan tidak ada referensi.

## 6. Audio
- Pertahankan BGM dan SFX asli.
- Jika audio tidak berbunyi, telusuri file audio, node pemutar, AudioStream, bus routing, mute, volume, autoplay, loop, lifecycle scene, dan AudioManager.
- Jangan mengganti, membuat ulang, atau mengunduh audio pengganti kecuali diminta secara eksplisit.
- Jangan mengubah preferensi volume tanpa izin.
- Hindari beberapa pemutar BGM berjalan bersamaan.
- Periksa transisi scene, pause, restart, dan perpindahan menu.
- Gunakan AudioManager dan bus yang sudah ada jika masih sesuai.
- Uji BGM dan SFX secara terpisah setelah perubahan audio.

## 7. UI, menu, dan gameplay
- Tombol harus berupa kontrol UI Godot yang benar-benar interaktif.
- Pertahankan navigasi keyboard/controller, focus neighbors, hover/focus state, dan feedback audio yang sudah ada.
- Telusuri scene, signal, script, dan fungsi tujuan sebelum menghubungkan tombol.
- Jangan mengubah multiplayer, lobby, pemilihan karakter, atau jumlah pemain jika tugas hanya menyentuh tampilan menu.
- Jangan mengarahkan fitur ke scene/fungsi yang belum ada.
- Jika fitur belum tersedia, tampilkan status yang jujur atau minta keputusan pengguna.
- Pastikan UI tidak merusak layout/container atau menutupi kontrol lain.

## 8. Prosedur kerja
Sebelum mengedit:
1. Baca project.godot dan struktur folder terkait.
2. Identifikasi scene, script, resource, autoload, dan aset terkait.
3. Baca implementasi sebelum menulis ulang.
4. Periksa status Git dan lindungi perubahan lokal.
5. Tentukan perubahan minimal.

Saat mengedit:
1. Ubah hanya file yang diperlukan.
2. Pertahankan pola penamaan dan struktur proyek.
3. Jangan melakukan format ulang massal.
4. Jangan menambah dependency/plugin/addon tanpa persetujuan.
5. Jangan mengubah file di luar folder proyek.
6. Laporkan masalah di luar cakupan; jangan otomatis memperluas pekerjaan.

Setelah mengedit:
1. Tinjau diff untuk menemukan perubahan tak disengaja.
2. Jalankan pemeriksaan/linter yang tersedia.
3. Jika Godot CLI tersedia, jalankan pemeriksaan headless yang relevan.
4. Uji scene/alur yang terdampak.
5. Periksa error dan warning baru.
6. Laporkan file yang diubah, alasan, pengujian yang benar-benar dijalankan, hasil, risiko, dan pekerjaan tersisa.

## 9. Batas klaim
- Bedakan antara sudah dilakukan, sudah diperiksa, belum diuji, dan rekomendasi.
- Jangan mengklaim game berjalan normal hanya dari pemeriksaan teks.
- Jangan mengklaim audio terdengar benar tanpa playback.
- Jangan mengklaim multiplayer bekerja tanpa pengujian relevan.
- Jika tool, engine, atau file tidak tersedia, jelaskan keterbatasannya.

## 10. Prioritas keputusan
Jika instruksi bertentangan:
1. Instruksi terbaru dan eksplisit dari pengguna.
2. Keamanan repository dan perlindungan perubahan lokal.
3. Struktur, pola, dan perilaku aktual proyek.
4. Pedoman file ini.
5. Rekomendasi umum dari skill/sumber eksternal.

Jika ada risiko kehilangan pekerjaan, perubahan perilaku besar, atau ketidakjelasan yang dapat mengubah hasil, berhenti dan minta persetujuan.
