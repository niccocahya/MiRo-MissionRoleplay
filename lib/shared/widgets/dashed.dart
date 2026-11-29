import 'dart:ui' show PathMetric;

import 'package:flutter/widgets.dart';

/// Garis putus-putus vertikal (garis timeline Beranda, DESIGN_SYSTEM §7.12).
/// Dekorasi saja: tidak terbaca pembaca layar.
class DashedLine extends StatelessWidget {
  const DashedLine({
    super.key,
    required this.color,
    this.width = 3,
    this.dash = 6,
    this.gap = 5,
  });

  final Color color;
  final double width;
  final double dash;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(width, double.infinity),
        painter: _LinePainter(color, width, dash, gap),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.color, this.width, this.dash, this.gap);

  final Color color;
  final double width;
  final double dash;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    final x = size.width / 2;
    for (var y = 0.0; y < size.height; y += dash + gap) {
      final end = (y + dash).clamp(0.0, size.height);
      canvas.drawLine(Offset(x, y), Offset(x, end), paint);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.color != color || old.width != width;
}

/// Border putus-putus membulat (kartu terkunci, slot foto kosong, tombol
/// "Tambah anak"). Membungkus [child] tanpa mengubah ukurannya.
class DashedBorder extends StatelessWidget {
  const DashedBorder({
    super.key,
    required this.child,
    required this.color,
    required this.radius,
    this.width = 2,
    this.dash = 7,
    this.gap = 5,
  });

  final Widget child;
  final Color color;
  final double radius;
  final double width;
  final double dash;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _BorderPainter(color, radius, width, dash, gap),
      child: child,
    );
  }
}

class _BorderPainter extends CustomPainter {
  _BorderPainter(this.color, this.radius, this.width, this.dash, this.gap);

  final Color color;
  final double radius;
  final double width;
  final double dash;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = width / 2;
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(inset, inset, size.width - width, size.height - width),
      Radius.circular(radius),
    );
    final paint = Paint()
      ..color = color
      ..strokeWidth = width
      ..style = PaintingStyle.stroke;
    final path = Path()..addRRect(rect);
    for (final PathMetric m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += dash + gap) {
        canvas.drawPath(m.extractPath(d, d + dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_BorderPainter old) =>
      old.color != color || old.radius != radius || old.width != width;
}
