import 'strings_teacher_id.dart';
import 'strings_profile_id.dart';
import 'strings_memories_id.dart';
import 'strings_play_id.dart';

/// Kamus Bahasa Indonesia. Kunci dikelompokkan per area dengan awalan
/// (`common.`, `nav.`, `onboarding.`, …). Teks persis dari mockup
/// (`design/source/*.html`). Setiap kunci di sini wajib ada juga di
/// `strings_en.dart` (dicek oleh `test/core/l10n/strings_test.dart`).
const Map<String, String> kStringsId = {
  ...kStringsTeacherId,
  ...kStringsProfileId,
  ...kStringsMemoriesId,
  ...kStringsPlayId,
  // Umum
  'common.next': 'LANJUT',
  'common.save': 'SIMPAN',
  'common.back': 'Kembali',
  'common.close': 'Tutup',
  'common.later': 'Nanti saja',
  'common.skip': 'Lewati',
  'common.retry': 'Coba lagi',
  'common.loading': 'Memuat',
  'common.errorTitle': 'Ada yang tidak beres',
  'common.errorBody': 'Coba lagi sebentar lagi. Datamu aman.',

  // Navigasi bawah (DECISIONS B2)
  'nav.adventure': 'Petualangan',
  'nav.challenges': 'Tantangan',
  'nav.memories': 'Memori',
  'nav.profile': 'Profil',

  // Field
  'field.showPassword': 'Tampilkan kata sandi',
  'field.hidePassword': 'Sembunyikan kata sandi',

  // Onboarding
  'onboarding.stepOf': 'Langkah {n} dari {total}',

  // Top bar
  'topbar.switchProfile': 'Ganti anak: {name}',
  'topbar.fish': '{n} ikan',
  'topbar.search': 'Cari misi',
  'topbar.notifications': 'Notifikasi',

  // Splash dan bahasa (14, 23)
  'splash.tagline': 'Petualangan seru tanpa layar gawai',
  'splash.loading': 'Memuat petualangan...',
  'lang.question': 'Halo! Pilih bahasa dulu, ya.',
  'lang.note': 'Bisa diubah kapan saja di Pengaturan',

  // Tipe akun (01)
  'account.question': 'Hai, aku {mascot}! Siapa yang akan bermain bersamaku?',
  'account.parentTitle': 'Orang Tua',
  'account.parentDesc':
      'Bermain bersama si kecil di rumah. Bisa untuk beberapa anak.',
  'account.parentExample':
      'Contoh: Rafi, Nara, dan Dimas main di satu akun, masing-masing punya level sendiri.',
  'account.teacherTitle': 'Guru',
  'account.teacherDesc':
      'Kegiatan seru di kelas. Cukup daftarkan kelasnya, tanpa data siswa.',
  'account.teacherExample':
      'Contoh: TK B Melati, 24 siswa. Yang tercatat hanya jumlah, bukan nama.',
  'account.note':
      'Tipe akun tidak bisa diubah setelah dibuat. Akun guru tidak menyimpan data siswa.',

  // Daftar atau masuk (15)
  'auth.tabRegister': 'Daftar',
  'auth.tabLogin': 'Masuk',
  'auth.titleRegisterParent': 'Buat akun Orang Tua',
  'auth.titleRegisterTeacher': 'Buat akun Guru',
  'auth.titleLogin': 'Selamat datang kembali!',
  'auth.subRegister': 'Hanya butuh satu menit.',
  'auth.subLogin': 'Lanjutkan petualangan si kecil.',
  'auth.name': 'Nama panggilan',
  'auth.namePlaceholder': 'Contoh: Dinda',
  'auth.email': 'Email',
  'auth.emailPlaceholder': 'Contoh: bunda@email.com',
  'auth.password': 'Kata sandi',
  'auth.passwordHelper': 'Minimal 8 karakter',
  'auth.forgot': 'Lupa kata sandi?',
  'auth.ctaRegister': 'Buat akun',
  'auth.ctaLogin': 'Masuk',
  'auth.or': 'atau',
  'auth.recent': 'Masuk lagi sebagai',
  'auth.errName': 'Isi nama panggilanmu dulu, ya.',
  'auth.errEmail': 'Ups, emailnya belum lengkap. Contoh: nama@gmail.com',
  'auth.errPassword': 'Kata sandi minimal 8 karakter.',
  'auth.errEmailTaken': 'Email ini sudah terdaftar. Coba masuk saja.',
  'auth.errInvalidCredentials':
      'Email atau kata sandi belum cocok. Coba lagi, ya.',
  'auth.errProfileSetup':
      'Akunmu sudah dibuat, tapi datanya belum lengkap. Coba masuk dengan email dan kata sandi tadi.',
  'auth.errNetwork': 'Koneksi sedang tidak stabil. Coba lagi sebentar lagi.',
  'auth.errGeneric': 'Belum berhasil. Coba lagi sebentar lagi.',

  // Lupa kata sandi (43)
  'forgot.title': 'Lupa kata sandi?',
  'forgot.body': 'Tenang, {mascot} kirim link untuk membuat kata sandi baru.',
  'forgot.email': 'Email akun',
  'forgot.cta': 'Kirim link reset',
  'forgot.sentTitle': 'Link sudah dikirim',
  'forgot.sentBody':
      'Cek kotak masuk {email}. Tidak ada? Lihat folder spam atau kirim ulang dalam {time}.',
  'forgot.resend': 'Kirim ulang',
  'forgot.back': 'Kembali ke halaman masuk',

  // Setup anak (16, 24, 25, 26, 27)
  'child.question': 'Siapa nama pahlawan kecilmu?',
  'child.avatar': 'Pilih avatar',
  'child.avatarN': 'Avatar {n}',
  'child.name': 'Nama panggilan',
  'child.namePlaceholder': 'Contoh: Rafi',
  'child.nameHelper': 'Cukup nama panggilan. Bisa diubah kapan saja.',
  'child.age': 'Berapa usianya?',
  'child.years': 'tahun',
  'child.ageN': '{n} tahun',
  'interests.question': 'Apa kegiatan kesukaan {name}?',
  'interests.hint': 'Pilih hingga 3',
  'interests.count': '{n} dari 3 dipilih',
  'interests.max': 'Maksimal 3 pilihan',
  'interest.gambar': 'Menggambar',
  'interest.baca': 'Membaca',
  'interest.bicara': 'Berbicara',
  'interest.musik': 'Musik',
  'interest.olahraga': 'Olahraga',
  'interest.masak': 'Memasak',
  'learning.question': 'Bagaimana {name} paling mudah belajar?',
  'learning.hint': 'Boleh lebih dari satu',
  'learning.count': '{n} dari 3 dipilih',
  'learning.visual': 'Visual',
  'learning.visualDesc': 'Lewat gambar, warna, dan contoh',
  'learning.auditory': 'Auditori',
  'learning.auditoryDesc': 'Lewat cerita, lagu, dan obrolan',
  'learning.kinesthetic': 'Kinestetik',
  'learning.kinestheticDesc': 'Lewat gerak dan mencoba langsung',
  'learning.unsureTitle': 'Belum yakin? Tidak apa-apa',
  'learning.unsureBody':
      'Kebanyakan anak belajar dengan campuran ketiganya. {mascot} akan belajar dari refleksi setelah tiap misi.',
  'skills.question': 'Keahlian apa yang ingin dikembangkan {name}?',
  'skills.hint': 'Pilih hingga 3. {mascot} menyesuaikan misi',
  'skill.cognitive': 'Kognitif',
  'skill.empathy': 'Empati',
  'skill.creativity': 'Kreativitas',
  'skill.literacy': 'Literasi',
  'skill.motoric': 'Motorik',
  'more.title': '{name} siap berpetualang!',
  'more.edit': 'Ubah data {name}',
  'more.question':
      'Ada si kecil lain di rumah? Mereka bisa ikut misi bersama {name}.',
  'more.note':
      'Satu akun bisa untuk sampai 5 anak. Saat mulai misi, kamu bisa pilih siapa saja yang ikut.',
  'more.add': 'Tambah anak',
  'more.saving': 'Menyimpan data si kecil',
  'more.saveFailed': 'Data si kecil belum tersimpan. Coba lagi, ya.',

  // Target harian (17)
  'goal.question': 'Berapa lama mau main bersama {name} setiap hari?',
  'goal.minutes': 'menit',
  'goal.recommended': 'Disarankan',
  'goal.note':
      'Target ini mengisi kristal streak. Bisa diubah kapan saja di Pengaturan.',
  'goal.santai': 'Santai',
  'goal.santaiDesc': 'Sedikit tapi rutin, cocok untuk hari sibuk',
  'goal.rutin': 'Rutin',
  'goal.rutinDesc': 'Satu misi pendek setiap hari',
  'goal.serius': 'Serius',
  'goal.seriusDesc': 'Dua misi atau satu misi panjang',
  'goal.penuh': 'Penuh',
  'goal.penuhDesc': 'Untuk akhir pekan yang longgar',

  // Izin notifikasi (28)
  'notif.title': 'Boleh {mascot} mengingatkan?',
  'notif.body':
      'Satu pengingat sehari, hanya kalau target belum tercapai. Tidak ada pesan yang bikin merasa bersalah.',
  'notif.preview': 'Contoh pengingat',
  'notif.previewText':
      '{mascot} sudah pakai celemek. Masak bola biskuit bareng {name} sore ini?',
  'notif.time': 'Jam pengingat',
  'notif.morning': 'Pagi',
  'notif.afternoon': 'Sore',
  'notif.evening': 'Malam',
  'notif.allow': 'Izinkan',

  // Setup kelas (29, placeholder sampai Fase 7)
  'class.placeholderTitle': 'Kelasmu disiapkan sebentar lagi',
  'class.placeholderBody':
      'Pengaturan kelas untuk akun Guru sedang kami siapkan. Untuk sementara kamu bisa melihat misi lebih dulu.',
  'class.placeholderCta': 'Lihat misi',

  // Galeri debug
  'dev.galleryTitle': 'Galeri widget',
  'dev.reduceMotion': 'Kurangi animasi',
};
