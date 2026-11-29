# Audit visual: desain vs app (390x844)

Dibuat dari perbandingan berdampingan `design/screens/NN-*.png` dengan golden `test/goldens/**/NN-*.390x844.png`, plus nilai px dari `design/source/NN-*.html`. Status: [ ] belum, [x] selesai.

## Pola berulang (perbaiki di komponen dulu)

- [ ] P1 Judul bagian ("Pilih peran", "Anak-anak", "Lencana Rafi", "Hari ini" di 10) memakai `h2` 24 px; desain 20 px (`h3`).
- [ ] P2 Judul baris di kartu daftar memakai `title` 17 px; desain 15 px w900 (Tantangan, Pengaturan, Kelola anak, Notifikasi).
- [ ] P3 Banner info memakai nada navy gelap; desain memakai biru muda (08, 36, 11, 50 dan lain-lain).
- [ ] P4 Pil keahlian/XP terlalu kecil (11 px); desain chip 13 sampai 14 px dengan ikon dan garis (03, 05, 18, 34).
- [ ] P5 Latar halaman Daftar/Masuk (15) memakai gradien onboarding; desain latar polos app.
- [ ] P6 Judul grup di Notifikasi (54) 20 px; desain label 13 px abu, kartu grup berisi beberapa baris.

## Per layar

| Layar | Selisih |
|---|---|
| 02 Beranda | [x] header rata kanan. Judul "Pilih peran" (P1). Kartu misi berikutnya teks lebih besar dari desain |
| 03 Peserta | Kartu anak terpilih: cincin coral + centang; chip hadiah (P4) |
| 04 Langkah | Panel "Siapkan dulu" berlatar biru muda dengan sudut bawah bulat |
| 05 Perayaan | Chip keahlian dan lencana (P4) |
| 06 Profil | Judul "Anak-anak" (P1); ukuran teks kartu anak |
| 07 Abadikan | Header berlatar biru muda; tips sebagai kartu putih bergaris; banner XP bergaris amber |
| 08 Refleksi | Perasaan dalam kartu putih (judul + label "Seru banget"), wajah abu dengan cincin terpilih; "Sama untuk semua"; banner biru muda (P3); chip misi dengan ikon |
| 10 Tantangan | Judul baris 15 px (P2), ukuran ikon dan baris lebih rapat |
| 11 Kalender streak | Header: ikon + judul + tombol tutup satu baris; kalender di kartu bergaris; banner pembeku biru muda |
| 12 Beranda Guru | Kartu streak ringkas tanpa baris minggu; tile lebih kecil |
| 13 Mulai di kelas | Subjudul di dalam kartu misi; stepper kelompok saat aktif; baris hadiah ungu; banner kamera biru |
| 14 Splash | Titik halaman + teks memuat di tengah bawah; maskot lebih kecil |
| 15 Daftar/Masuk | Latar polos (P5) |
| 17 Target harian | Maskot + gelembung; tile menit coral muda tanpa radio |
| 18 Detail misi | Deskripsi, chip usia, "Yang dibutuhkan" tanpa latar |
| 20 Perkembangan | Nama 24 px; kartu radar; label "Komunikasi" tidak ada (5 skill, F2 benar) |
| 21 Level naik | Kotak level lebih kecil; tile statistik putih angka di atas |
| 23 Bahasa | Tombol kembali; subjudul tiap pilihan; ID terpilih bawaan; teks bantuan di atas pilihan |
| 27 Tambah anak | Kartu profil di tengah; tombol utama "Tambah anak" |
| 28 Izin notif | Maskot di tengah dengan lonceng; jam sebagai 3 tombol sejajar |
| 29 Setup kelas | Latar gradien + progres + maskot; warna kelas solid; stepper ringkas |
| 30 Statistik kelas | Tombol unduh; radar dalam kartu; peran sebagai bar dalam kartu |
| 31 Lencana baru | Cincin halo di sekitar lencana; label Perunggu/Perak di bar |
| 36 Kelola anak | Banner biru muda dengan maskot (P3); level di kanan |
| 38 Paket | Dua kartu harga berdampingan dengan harga besar; linimasa horizontal |
| 40 Hapus anak | Ikon kecil di tengah; jumlah misi/lencana/foto; tautan unduh foto |
| 41 Pendamping | Kode undangan di kartu navy dengan kotak huruf |
| 42 Privasi | Banner hijau dengan ikon kotak; daftar izin lebih lengkap |
| 44 Ubah profil | Tombol kamera di avatar; segmen sapaan berupa tombol terpisah |
| 47 Misi Puncak | Deskripsi |
| 48 Beranda kosong | Kartu sapaan lebih ringkas |
| 49 Memori kosong | Ilustrasi polaroid; daftar langkah tebal |
| 53 Statistik kosong | Kartu kunci terpisah, maskot di samping judul |
| 54 Notifikasi | (P6) |
