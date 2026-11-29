import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Hasil memilih foto momen (07).
sealed class PhotoPick {
  const PhotoPick();
}

class PhotoReady extends PhotoPick {
  const PhotoReady(this.bytes);

  /// JPEG terkompres tanpa EXIF (lokasi GPS ikut terhapus).
  final Uint8List bytes;
}

enum PhotoError { tooBig, unreadable }

class PhotoFailed extends PhotoPick {
  const PhotoFailed(this.error);
  final PhotoError error;
}

/// Ambil foto dari kamera atau galeri, lalu kompres dan hapus EXIF di
/// perangkat sebelum diunggah (SECURITY_PRIVACY: foto anak minimal).
abstract interface class ImageService {
  /// `null` = pengguna membatalkan.
  Future<PhotoPick?> pick({required bool camera});
}

class DeviceImageService implements ImageService {
  DeviceImageService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Batas berkas asli (HANDOFF 50).
  static const maxBytes = 15 * 1024 * 1024;

  @override
  Future<PhotoPick?> pick({required bool camera}) async {
    final XFile? file;
    try {
      file = await _picker.pickImage(
        source: camera ? ImageSource.camera : ImageSource.gallery,
        requestFullMetadata: false,
      );
    } catch (_) {
      return const PhotoFailed(PhotoError.unreadable);
    }
    if (file == null) return null;
    try {
      if (await file.length() > maxBytes) {
        return const PhotoFailed(PhotoError.tooBig);
      }
      final raw = await file.readAsBytes();
      final out = await FlutterImageCompress.compressWithList(
        raw,
        minWidth: 1600,
        minHeight: 1600,
        quality: 80,
        keepExif: false,
      );
      if (out.isEmpty) return const PhotoFailed(PhotoError.unreadable);
      return PhotoReady(out);
    } catch (_) {
      return const PhotoFailed(PhotoError.unreadable);
    }
  }
}

final imageServiceProvider =
    Provider<ImageService>((ref) => DeviceImageService());
