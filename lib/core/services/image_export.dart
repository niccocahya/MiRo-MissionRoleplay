import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Ekspor widget ke PNG (kolase 35, sertifikat 32): simpan ke galeri
/// (`gal`) atau bagikan (`share_plus`). Semua gagal dibungkus `false`.
abstract final class ImageExport {
  /// Ambil isi [key] (sebuah `RepaintBoundary`) sebagai PNG.
  static Future<Uint8List?> capture(GlobalKey key, {double pixelRatio = 3}) async {
    try {
      final boundary =
          key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  static Future<File> _temp(Uint8List png, String name) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$name.png');
    return file.writeAsBytes(png, flush: true);
  }

  static Future<bool> saveToGallery(Uint8List png, String name) async {
    try {
      if (!await Gal.hasAccess()) await Gal.requestAccess();
      final file = await _temp(png, name);
      await Gal.putImage(file.path);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> share(Uint8List png, String name, String text) async {
    try {
      final file = await _temp(png, name);
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], text: text),
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}
