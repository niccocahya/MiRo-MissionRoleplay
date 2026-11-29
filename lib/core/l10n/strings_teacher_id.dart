/// Kamus Bahasa Indonesia Fase 7: versi Guru (12, 13, 29, 30, 51, 52, 53)
/// dan kunci `.teacher` untuk copy yang berganti otomatis (`copy.dart`).
const Map<String, String> kStringsTeacherId = {
  // Setup kelas (29)
  'class.setupTitle': 'Kelas mana yang akan berpetualang, {who}?',
  'class.name': 'Nama kelas',
  'class.nameHint': 'Contoh: TK B Melati',
  'class.nameError': 'Isi nama kelas dulu, ya.',
  'class.color': 'Ikon dan warna kelas',
  'class.colorN': 'Warna kelas {n}',
  'class.age': 'Usia siswa',
  'class.ageRange': '{a} sampai {b} tahun',
  'class.students': 'Perkiraan jumlah siswa',
  'class.noNames': 'Tanpa nama siswa',
  'class.studentsCount': '{n} siswa',
  'class.serverWait':
      'Fitur kelas aktif setelah pembaruan server. Sementara itu kamu bisa melihat semua misi.',

  // Beranda Guru (12) dan Pilih kelas (52)
  'thome.level': 'Level kelas',
  'thome.students': 'Siswa terdaftar',
  'thome.weekSessions': 'Sesi minggu ini',
  'thome.noClassTitle': 'Buat kelas pertamamu',
  'thome.noClassBody':
      'Satu kelas cukup untuk mulai. Nama siswa tidak pernah dicatat.',
  'thome.noClassCta': 'BUAT KELAS',
  'thome.stats': 'Statistik kelas',
  'home.start.teacher': 'MULAI DI KELAS',
  'home.switchProfile.teacher': 'Ganti kelas, sekarang {name}',
  'classes.title': 'Pilih kelas',
  'classes.meta': '{n} siswa, usia {ages}, level {level}',
  'classes.add': 'Tambah kelas',

  // Mulai misi di kelas (13)
  'classRun.mode': 'Mode kelas',
  'classRun.where': '{role} di {class}',
  'classRun.attendQ': 'Berapa siswa yang hadir?',
  'classRun.attendNote': 'Cukup jumlahnya. Nama siswa tidak dicatat.',
  'classRun.of': 'dari {n} siswa',
  'classRun.groupWork': 'Kerja kelompok',
  'classRun.groupNote': 'Tips langkah disesuaikan untuk kelompok',
  'classRun.groups': '{n} kelompok',
  'classRun.perGroup': 'sekitar {n} siswa per kelompok',
  'classRun.reward': 'Kelas dapat',
  'classRun.photoNote':
      'Foto kelas hanya bisa diunduh, tidak bisa dibagikan publik. Pastikan sekolah sudah punya izin orang tua.',
  'classRun.cta': 'MULAI DENGAN {n} SISWA',

  // Abadikan versi Guru (51)
  'capture.allDone.teacher': 'Sesi kelas selesai',
  'capture.title.teacher': 'Abadikan karya kelas',
  'capture.body.teacher':
      'Masuk ke Memori {names}. Fokus ke hasil karya, bukan wajah.',
  'capture.slot.teacher': 'Karya {n}',
  'capture.blurred': 'Wajah diburamkan',
  'capture.blurToggle': 'Buramkan wajah otomatis',
  'capture.blurBody': 'Wajah murid diburamkan sebelum tersimpan',
  'capture.classWarning':
      'Foto hanya untuk Memori kelas, tanpa nama murid. Pastikan sekolah sudah punya izin foto dari orang tua.',
  'capture.blurFailed':
      'Wajah tidak bisa dideteksi otomatis. Buramkan seluruh foto?',
  'capture.blurAll': 'Buramkan seluruh foto',
  'capture.keepPhoto': 'Biarkan',
  'capture.photoActions': 'Foto ini',

  // Perayaan, Refleksi, Mainkan versi Guru
  'done.subtitle.teacher': '{names} hebat hari ini!',
  'done.peopleCount': '{n} siswa',
  'reflect.info.teacher':
      'Jawabanmu membantu {mascot} memilih misi yang paling disukai {names} berikutnya.',

  // Statistik kelas (30) dan belum cukup data (53)
  'stats.title': 'Statistik kelas',
  'stats.sub': '{class}, {month}',
  'stats.sessions': 'Sesi',
  'stats.minutes': 'Menit',
  'stats.attendance': 'Rata-rata hadir',
  'stats.skills': 'Keahlian yang sudah dilatih',
  'stats.skillsNote':
      'Menunjukkan seberapa sering keahlian dilatih di kelas, bukan nilai siswa.',
  'stats.roles': 'Peran yang dimainkan',
  'stats.roleSessions': '{n} sesi',
  'stats.unplayed': '{role} belum pernah dimainkan. Coba minggu depan, ya.',
  'statsEmpty.title': 'Statistik {class}',
  'statsEmpty.locked': 'Terbuka setelah 3 sesi',
  'statsEmpty.heading': 'Statistik sedang disiapkan',
  'statsEmpty.body':
      '{mascot} butuh minimal 3 sesi agar angkanya bermakna dan tidak bisa menunjuk satu anak.',
  'statsEmpty.progress': 'Progres',
  'statsEmpty.count': '{n} dari 4',
  'statsEmpty.created': 'Kelas dibuat',
  'statsEmpty.first': 'Sesi pertama selesai',
  'statsEmpty.second': 'Sesi kedua',
  'statsEmpty.third': 'Sesi ketiga',
  'statsEmpty.cta': 'MULAI SESI BERIKUTNYA',
  'capture.save.teacher': 'SIMPAN KE MEMORI KELAS',
};
