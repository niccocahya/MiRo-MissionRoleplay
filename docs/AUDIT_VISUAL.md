# Audit visual: desain vs app (390x844)

Dibuat dari perbandingan berdampingan `design/screens/NN-*.png` dengan golden `test/goldens/**/NN-*.390x844.png`, plus nilai px dari `design/source/NN-*.html`. Status: [ ] belum, [x] selesai.

## Pola berulang (perbaiki di komponen dulu)

- [x] P1 Judul bagian ("Pilih peran", "Anak-anak", "Lencana Rafi", "Hari ini" di 10) memakai `h2` 24 px; desain 20 px (`h3`).
- [x] P2 Judul baris di kartu daftar memakai `title` 17 px; desain 15 px w900 (Tantangan, Pengaturan, Kelola anak, Notifikasi).
- [x] P3 Banner info memakai nada navy gelap; desain memakai biru muda (08, 36, 11, 50 dan lain-lain).
- [x] P4 Pil keahlian/XP terlalu kecil (11 px); desain chip 13 sampai 14 px dengan ikon dan garis (03, 05, 18, 34).
- [x] P5 Latar halaman Daftar/Masuk (15) memakai gradien onboarding; desain latar polos app.
- [x] P6 Judul grup di Notifikasi (54) 20 px; desain label 13 px abu, kartu grup berisi beberapa baris.

## Per layar

| Layar | Selisih |
|---|---|
| 02 Beranda | [x] header rata kanan, judul 20 px, tile peran 60 px dibagi rata, judul misi berikutnya 20 px |
| 03 Peserta | [x] chip hadiah besar 15 px. Sisa: cincin coral di kartu anak terpilih sudah ada (golden tanpa anak terpilih) |
| 04 Langkah | [x] panel biru muda di belakang "Siapkan dulu" |
| 05 Perayaan | [x] chip keahlian dan lencana besar bergaris |
| 06 Profil | [x] judul "Anak-anak" 20 px |
| 07 Abadikan | [x] panel biru muda, tips putih bergaris, banner XP bergaris amber |
| 08 Refleksi | [x] kartu perasaan, wajah abu + cincin terpilih, "Sama untuk semua" berlabel, banner biru muda, judul 28 px |
| 10 Tantangan | [x] judul baris 15 px, padding dan bar 8 px |
| 11 Kalender streak | [x] header satu baris dengan tombol tutup, kalender dalam kartu, banner biru muda |
| 12 Beranda Guru | Kartu streak ringkas tanpa baris minggu; tile lebih kecil |
| 13 Mulai di kelas | [x] baris hadiah ungu muda, banner kamera biru muda. Sisa: subjudul di dalam kartu misi |
| 14 Splash | [x] titik halaman + teks memuat di tengah bawah |
| 15 Daftar/Masuk | [x] latar polos |
| 17 Target harian | [x] maskot + gelembung, tile coral muda tanpa radio |
| 18 Detail misi | [x] chip 13 px, deskripsi 15 px, alat tanpa kotak (dipecah ke mission_detail_parts.dart) |
| 20 Perkembangan | [x] nama 24 px, label bar 13 px |
| 21 Level naik | [x] tile putih angka di atas, lencana disorot krem. Kotak level sudah 132 px sesuai sumber |
| 23 Bahasa | [x] bawaan bahasa aktif, subjudul, catatan di atas pilihan |
| 27 Tambah anak | [x] kartu profil di tengah, tombol utama "Tambah anak" |
| 28 Izin notif | [x] maskot + lonceng di tengah, kartu contoh dengan logo, jam 3 tombol sejajar |
| 29 Setup kelas | [x] kerangka onboarding, warna kelas solid, stepper ringkas dalam kartu |
| 30 Statistik kelas | [x] radar dan bar peran dalam kartu. Sisa: tombol unduh |
| 31 Lencana baru | [x] cincin halo amber |
| 36 Kelola anak | [x] banner biru muda bergaris dengan maskot, level di kanan, pensil kecil |
| 38 Paket | [x] dua kartu harga berdampingan, linimasa horizontal |
| 40 Hapus anak | [x] ikon, judul, isi rata tengah |
| 41 Pendamping | Kode undangan di kartu navy dengan kotak huruf |
| 42 Privasi | Banner hijau dengan ikon kotak; daftar izin lebih lengkap |
| 44 Ubah profil | [x] sapaan tiga tombol terpisah. Sisa: tombol kamera di avatar |
| 47 Misi Puncak | Deskripsi |
| 48 Beranda kosong | Kartu sapaan lebih ringkas |
| 49 Memori kosong | [x] ilustrasi bingkai foto, judul 24 px, langkah tebal |
| 53 Statistik kosong | Kartu kunci terpisah, maskot di samping judul |
| 54 Notifikasi | [x] judul grup 13 px abu, titik belum dibaca, jam di bawah |

## Belum (prioritas rendah, dicatat untuk Fase 9)

- 12 Beranda Guru: kartu streak ringkas tanpa baris minggu.
- 13 Mulai di kelas: subjudul "Koki Kecil di TK B Melati" di dalam kartu misi.
- 30 Statistik kelas: tombol unduh di header.
- 41 Pendamping: golden memakai keadaan sebelum kode dibuat; tampilan kode sudah navy dengan kotak huruf.
- 42 Privasi: banner hijau dengan ikon kotak.
- 44 Ubah profil: tombol kamera di avatar.
- 48 Beranda kosong, 53 Statistik kosong: kerapatan kartu.
- 22 Lencana: perbedaan isi karena data uji (bukan gaya).
