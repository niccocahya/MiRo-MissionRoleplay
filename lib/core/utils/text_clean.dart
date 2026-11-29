/// Buang emoji dari teks server lama (notifikasi trigger memakai emoji,
/// CLAUDE.md aturan 2). Spasi ganda dirapikan.
String stripEmoji(String s) => s
    .replaceAll(
      RegExp(
        r'[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{2B00}-\u{2BFF}\u{FE0F}\u{200D}]',
        unicode: true,
      ),
      '',
    )
    .replaceAll(RegExp(r'\s{2,}'), ' ')
    .trim();
