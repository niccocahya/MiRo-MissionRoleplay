import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../providers/tts_speed_provider.dart';

/// Pembaca langkah misi (TTS, DECISIONS B8). Pengaturan sama dengan layar
/// lama: bahasa id-ID/en-US (fallback kode bahasa), kecepatan dari
/// Pengaturan, pitch 1.0. Error plugin tidak pernah membuat layar crash.
abstract interface class StepReader {
  Future<void> speak(String text, {required String lang});
  Future<void> stop();
}

class TtsStepReader implements StepReader {
  TtsStepReader(this._ref);

  final Ref _ref;
  final FlutterTts _tts = FlutterTts();
  String? _lang;

  @override
  Future<void> speak(String text, {required String lang}) async {
    try {
      if (_lang != lang) {
        final target = lang == 'id' ? 'id-ID' : 'en-US';
        final ok = await _tts.isLanguageAvailable(target) == true;
        await _tts.setLanguage(ok ? target : lang);
        await _tts.setVolume(1);
        await _tts.setPitch(1);
        _lang = lang;
      }
      await _tts.stop();
      // Disetel ulang tiap kali: sebagian TTS Android lupa kecepatannya
      // setelah stop() (catatan layar lama).
      await _tts.setSpeechRate(_ref.read(ttsSpeedProvider).rate);
      await _tts.speak(text);
    } catch (_) {
      // Mesin TTS tidak tersedia di perangkat: tombol tidak berbuat apa-apa.
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {
      // Sama seperti speak: plugin tidak tersedia = tidak ada yang dihentikan.
    }
  }
}

final stepReaderProvider = Provider<StepReader>((ref) {
  final reader = TtsStepReader(ref);
  ref.onDispose(reader.stop);
  return reader;
});
