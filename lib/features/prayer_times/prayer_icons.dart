import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models.dart';

/// Sun / moon glyph per prayer, matching the reference's yellow icons.
class PrayerIcon extends StatelessWidget {
  const PrayerIcon({required this.prayer, super.key, this.size = 30});

  final PrayerName prayer;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _PrayerIconPainter(prayer)),
      ),
    );
  }
}

class _PrayerIconPainter extends CustomPainter {
  _PrayerIconPainter(this.prayer);

  final PrayerName prayer;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final sun = Paint()
      ..shader = const RadialGradient(
        colors: [AppColors.sunLight, AppColors.sun],
      ).createShader(Offset.zero & size);
    final ray = Paint()
      ..color = AppColors.sun
      ..strokeWidth = s * 0.06
      ..strokeCap = StrokeCap.round;
    final horizon = Paint()
      ..color = AppColors.primary
      ..strokeWidth = s * 0.07
      ..strokeCap = StrokeCap.round;

    void rays(Offset c, double r, double from, double to, int n) {
      for (var i = 0; i <= n; i++) {
        final a = from + (to - from) * i / n;
        final dir = Offset(math.cos(a), math.sin(a));
        canvas.drawLine(c + dir * r * 1.35, c + dir * r * 1.75, ray);
      }
    }

    switch (prayer) {
      case PrayerName.fajr || PrayerName.maghrib:
        final c = Offset(s / 2, s * 0.62);
        final r = s * 0.24;
        canvas.save();
        canvas.clipRect(Rect.fromLTWH(0, 0, s, c.dy));
        canvas.drawCircle(c, r, sun);
        canvas.restore();
        rays(c, r, math.pi, 2 * math.pi, 6);
        canvas.drawLine(
          Offset(s * 0.08, c.dy),
          Offset(s * 0.92, c.dy),
          horizon,
        );
        final lines = prayer == PrayerName.fajr ? 2 : 1;
        for (var i = 1; i <= lines; i++) {
          final y = c.dy + s * 0.1 * i;
          canvas.drawLine(
            Offset(s * (0.2 + 0.08 * i), y),
            Offset(s * (0.8 - 0.08 * i), y),
            horizon..strokeWidth = s * 0.05,
          );
        }
      case PrayerName.dhuhr || PrayerName.jumuah:
        final c = Offset(s / 2, s / 2);
        final r = s * 0.22;
        canvas.drawCircle(c, r, sun);
        rays(c, r, 0, 2 * math.pi * 11 / 12, 11);
      case PrayerName.asr:
        final c = Offset(s / 2, s * 0.66);
        final r = s * 0.26;
        canvas.save();
        canvas.clipRect(Rect.fromLTWH(0, 0, s, c.dy));
        canvas.drawCircle(c, r, sun);
        canvas.restore();
        rays(c, r, math.pi * 1.08, math.pi * 1.92, 5);
        canvas.drawLine(
          Offset(s * 0.12, c.dy),
          Offset(s * 0.88, c.dy),
          Paint()
            ..color = AppColors.sun
            ..strokeWidth = s * 0.06
            ..strokeCap = StrokeCap.round,
        );
      case PrayerName.isha:
        final c = Offset(s * 0.46, s * 0.54);
        final r = s * 0.32;
        final moon = Path.combine(
          PathOperation.difference,
          Path()..addOval(Rect.fromCircle(center: c, radius: r)),
          Path()..addOval(
            Rect.fromCircle(
              center: c.translate(r * 0.55, -r * 0.35),
              radius: r * 0.85,
            ),
          ),
        );
        canvas.drawPath(moon, sun);
        _star(canvas, Offset(s * 0.72, s * 0.3), s * 0.1, sun);
        _star(canvas, Offset(s * 0.62, s * 0.56), s * 0.06, sun);
    }
  }

  void _star(Canvas canvas, Offset c, double r, Paint p) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rr = i.isEven ? r : r * 0.45;
      final a = -math.pi / 2 + i * math.pi / 5;
      final pt = c + Offset(math.cos(a), math.sin(a)) * rr;
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    canvas.drawPath(path..close(), p);
  }

  @override
  bool shouldRepaint(_PrayerIconPainter old) => old.prayer != prayer;
}
