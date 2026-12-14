import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Original onboarding illustration: patterned green backdrop, an arched
/// frame, hanging lanterns, a mosque silhouette and clouds.
class OnboardingArtPainter extends CustomPainter {
  const OnboardingArtPainter();

  static const _pale = Color(0xFFDDF1E6);
  static const _mint = Color(0xFFA9D8BF);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.primaryDeep, AppColors.primaryDark],
        ).createShader(rect),
    );
    _pattern(canvas, size);

    // Arched frame (onion arch) behind the mosque.
    final archTop = h * 0.2;
    final archLeft = w * 0.12;
    final archRight = w * 0.88;
    final archBottom = h * 0.86;
    final arch = Path()
      ..moveTo(archLeft, archBottom)
      ..lineTo(archLeft, archTop + h * 0.16)
      ..cubicTo(
        archLeft,
        archTop + h * 0.06,
        w * 0.42,
        archTop + h * 0.06,
        w * 0.5,
        archTop - h * 0.03,
      )
      ..cubicTo(
        w * 0.58,
        archTop + h * 0.06,
        archRight,
        archTop + h * 0.06,
        archRight,
        archTop + h * 0.16,
      )
      ..lineTo(archRight, archBottom)
      ..close();
    canvas.drawPath(
      arch,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0E7A4E), Color(0xFF0B6542)],
        ).createShader(rect),
    );
    canvas.drawPath(
      arch,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: 0.12),
    );

    _mosque(canvas, size);
    _clouds(canvas, size);

    // Lanterns hanging from the top.
    _lantern(canvas, Offset(w * 0.1, 0), h * 0.14, w * 0.075);
    _lantern(canvas, Offset(w * 0.2, 0), h * 0.06, w * 0.06);
    _lantern(canvas, Offset(w * 0.8, 0), h * 0.07, w * 0.06);
    _lantern(canvas, Offset(w * 0.91, 0), h * 0.16, w * 0.075);

    // Crescent near the right lanterns.
    _crescent(canvas, Offset(w * 0.87, h * 0.1), w * 0.045, _pale);
  }

  void _pattern(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = Colors.white.withValues(alpha: 0.05);
    const step = 46.0;
    for (var y = -step / 2; y < size.height; y += step) {
      for (var x = -step / 2; x < size.width + step; x += step) {
        final c = Offset(x, y);
        // Eight-point star made of two rotated squares.
        for (final a in [0.0, math.pi / 4]) {
          final path = Path();
          for (var i = 0; i < 4; i++) {
            final ang = a + i * math.pi / 2;
            final pt = c + Offset(math.cos(ang), math.sin(ang)) * 13;
            i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
          }
          path.close();
          canvas.drawPath(path, p);
        }
        canvas.drawCircle(c, 5, p);
      }
    }
  }

  void _mosque(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final base = h * 0.9;
    final rect = Rect.fromLTWH(0, h * 0.25, w, base - h * 0.25);
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFEAF7EF), _mint],
      ).createShader(rect);
    final shade = Paint()..color = const Color(0xFF8CC7A8);

    // Main hall.
    canvas.drawRect(
      Rect.fromLTRB(w * 0.27, base - h * 0.17, w * 0.73, base),
      paint,
    );
    // Big dome.
    _dome(canvas, Offset(w * 0.5, base - h * 0.17), w * 0.17, paint, shade);
    // Side domes.
    _dome(canvas, Offset(w * 0.33, base - h * 0.14), w * 0.07, paint, shade);
    _dome(canvas, Offset(w * 0.67, base - h * 0.14), w * 0.07, paint, shade);
    // Crescent above dome.
    _crescent(
      canvas,
      Offset(w * 0.5, base - h * 0.17 - w * 0.25),
      w * 0.045,
      _pale,
    );

    // Minarets.
    for (final (x, top, mw) in [
      (0.17, 0.38, 0.065),
      (0.27, 0.53, 0.05),
      (0.73, 0.53, 0.05),
      (0.83, 0.38, 0.065),
    ]) {
      final cx = w * x;
      final half = w * mw / 2;
      final t = h * top;
      canvas.drawRect(Rect.fromLTRB(cx - half, t, cx + half, base), paint);
      canvas.drawRect(
        Rect.fromLTRB(cx + half * 0.3, t, cx + half, base),
        shade,
      );
      for (final f in [0.12, 0.42]) {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(cx, t + (base - t) * f),
            width: half * 2.8,
            height: h * 0.012,
          ),
          paint,
        );
      }
      final cap = Path()
        ..moveTo(cx - half * 1.1, t)
        ..quadraticBezierTo(cx - half, t - half * 2, cx, t - half * 3.6)
        ..quadraticBezierTo(cx + half, t - half * 2, cx + half * 1.1, t)
        ..close();
      canvas.drawPath(cap, paint);
      _crescent(canvas, Offset(cx, t - half * 4.6), half * 0.75, _pale);
    }
  }

  void _dome(Canvas canvas, Offset b, double r, Paint fill, Paint shade) {
    final path = Path()
      ..moveTo(b.dx - r, b.dy)
      ..cubicTo(
        b.dx - r,
        b.dy - r,
        b.dx - r * 0.3,
        b.dy - r,
        b.dx,
        b.dy - r * 1.3,
      )
      ..cubicTo(b.dx + r * 0.3, b.dy - r, b.dx + r, b.dy - r, b.dx + r, b.dy)
      ..close();
    canvas.drawPath(path, fill);
  }

  void _clouds(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Rect.fromLTWH(0, h * 0.72, w, h * 0.28);
    final p = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFFF2FBF6),
          const Color(0xFFCDE9D9),
          AppColors.primaryDark.withValues(alpha: 0),
        ],
        stops: const [0, 0.55, 1],
      ).createShader(rect);
    final rnd = math.Random(3);
    for (var i = 0; i < 9; i++) {
      final cx = w * (i / 8);
      final cy = h * (0.84 + rnd.nextDouble() * 0.04);
      canvas.drawCircle(
        Offset(cx, cy),
        w * (0.09 + rnd.nextDouble() * 0.05),
        p,
      );
    }
    canvas.drawRect(Rect.fromLTWH(0, h * 0.88, w, h * 0.12), p);
  }

  void _lantern(Canvas canvas, Offset top, double cord, double width) {
    final line = Paint()
      ..color = const Color(0xFFBFE3CF)
      ..strokeWidth = 1.2;
    final body = top.translate(0, cord);
    canvas.drawLine(top, body, line);
    final glow = Paint()
      ..color = const Color(0xFF7FE0AE).withValues(alpha: 0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.drawCircle(body.translate(0, width * 1.3), width * 0.9, glow);

    final metal = Paint()..color = const Color(0xFFE7F4EC);
    final glass = Paint()..color = const Color(0xFF2FA36B);
    final dark = Paint()..color = const Color(0xFF0E5A3A);
    // Cap.
    final cap = Path()
      ..moveTo(body.dx - width * 0.45, body.dy + width * 0.6)
      ..quadraticBezierTo(
        body.dx,
        body.dy - width * 0.3,
        body.dx + width * 0.45,
        body.dy + width * 0.6,
      )
      ..close();
    canvas.drawPath(cap, metal);
    // Body.
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        body.dx - width / 2,
        body.dy + width * 0.6,
        width,
        width * 1.5,
      ),
      Radius.circular(width * 0.25),
    );
    canvas.drawRRect(bodyRect, metal);
    canvas.drawRRect(bodyRect.deflate(width * 0.12), glass);
    for (final f in [-0.18, 0.18]) {
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(body.dx + width * f, body.dy + width * 1.35),
          width: width * 0.06,
          height: width * 1.2,
        ),
        dark,
      );
    }
    // Base.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          body.dx - width * 0.55,
          body.dy + width * 2.05,
          width * 1.1,
          width * 0.2,
        ),
        Radius.circular(width * 0.1),
      ),
      metal,
    );
    canvas.drawCircle(body.translate(0, width * 2.45), width * 0.12, metal);
  }

  void _crescent(Canvas canvas, Offset c, double r, Color color) {
    final path = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: c, radius: r)),
      Path()..addOval(
        Rect.fromCircle(
          center: c.translate(r * 0.45, -r * 0.25),
          radius: r * 0.85,
        ),
      ),
    );
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(OnboardingArtPainter oldDelegate) => false;
}
