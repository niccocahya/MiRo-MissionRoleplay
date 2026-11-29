import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:path_provider/path_provider.dart';

/// Hasil buram wajah (Abadikan versi Guru 51).
class BlurResult {
  const BlurResult(
      {required this.bytes, required this.faces, this.failed = false,});

  /// JPEG hasil (atau asli jika tidak ada wajah / gagal).
  final Uint8List bytes;
  final int faces;

  /// Deteksi gagal di perangkat: UI menawarkan buram manual.
  final bool failed;
}

/// Buram wajah di perangkat SEBELUM unggah (SECURITY_PRIVACY). Deteksi
/// memakai ML Kit (tanpa kirim ke server), buram memakai `dart:ui`.
abstract interface class FaceBlurService {
  Future<BlurResult> blurFaces(Uint8List jpeg);

  /// Cadangan manual: buram seluruh foto.
  Future<Uint8List> blurAll(Uint8List jpeg);
}

class MlKitFaceBlurService implements FaceBlurService {
  static const _sigma = 28.0;

  @override
  Future<BlurResult> blurFaces(Uint8List jpeg) async {
    File? tmp;
    final detector = FaceDetector(
      options: FaceDetectorOptions(performanceMode: FaceDetectorMode.accurate),
    );
    try {
      final dir = await getTemporaryDirectory();
      tmp =
          File('${dir.path}/face_${DateTime.now().microsecondsSinceEpoch}.jpg');
      await tmp.writeAsBytes(jpeg, flush: true);
      final faces =
          await detector.processImage(InputImage.fromFilePath(tmp.path));
      if (faces.isEmpty) return BlurResult(bytes: jpeg, faces: 0);
      final rects = [
        for (final f in faces)
          f.boundingBox.inflate(f.boundingBox.shortestSide * 0.25),
      ];
      return BlurResult(bytes: await _blur(jpeg, rects), faces: faces.length);
    } catch (_) {
      return BlurResult(bytes: jpeg, faces: 0, failed: true);
    } finally {
      await detector.close();
      if (tmp != null && tmp.existsSync()) tmp.deleteSync();
    }
  }

  @override
  Future<Uint8List> blurAll(Uint8List jpeg) => _blur(jpeg, null);

  /// Buram [rects] (atau seluruh gambar jika `null`), hasil JPEG tanpa EXIF.
  Future<Uint8List> _blur(Uint8List jpeg, List<ui.Rect>? rects) async {
    final codec = await ui.instantiateImageCodec(jpeg);
    final image = (await codec.getNextFrame()).image;
    final full = ui.Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, full);
    canvas.drawImage(image, ui.Offset.zero, ui.Paint());
    final blur = ui.Paint()
      ..imageFilter = ui.ImageFilter.blur(
        sigmaX: _sigma,
        sigmaY: _sigma,
        tileMode: ui.TileMode.clamp,
      );
    for (final r in rects ?? [full]) {
      final area = r.intersect(full);
      if (area.isEmpty) continue;
      canvas
        ..save()
        ..clipRect(area)
        ..saveLayer(area, blur)
        ..drawImage(image, ui.Offset.zero, ui.Paint())
        ..restore()
        ..restore();
    }
    final out =
        await recorder.endRecording().toImage(image.width, image.height);
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    out.dispose();
    return FlutterImageCompress.compressWithList(
      png!.buffer.asUint8List(),
      format: CompressFormat.jpeg,
      quality: 85,
      keepExif: false,
    );
  }
}

final faceBlurServiceProvider =
    Provider<FaceBlurService>((ref) => MlKitFaceBlurService());
