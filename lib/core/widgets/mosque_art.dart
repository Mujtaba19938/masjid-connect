import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Shows a mosque photo when one has been uploaded, otherwise an original
/// vector illustration (sky, clouds and a white mosque) so cards never look
/// empty.
class MosqueImage extends StatelessWidget {
  const MosqueImage({
    super.key,
    this.url,
    this.seed = 0,
    this.fit = BoxFit.cover,
    this.sky = true,
  });

  final String? url;
  final int seed;
  final BoxFit fit;
  final bool sky;

  @override
  Widget build(BuildContext context) {
    final art = CustomPaint(
      painter: MosqueScenePainter(seed: seed, sky: sky),
      child: const SizedBox.expand(),
    );
    if (url == null || url!.isEmpty) return art;
    return Image.network(
      url!,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, _, _) => art,
      loadingBuilder: (_, child, progress) => progress == null ? child : art,
    );
  }
}

/// Day-time mosque scene.
class MosqueScenePainter extends CustomPainter {
  MosqueScenePainter({this.seed = 0, this.sky = true});

  final int seed;
  final bool sky;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (sky) {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3E8FDB), Color(0xFF8CC6F2), Color(0xFFDDEFFC)],
          ).createShader(rect),
      );
      final rnd = math.Random(seed + 7);
      final cloud = Paint()..color = Colors.white.withValues(alpha: 0.9);
      for (var i = 0; i < 3; i++) {
        final cx = size.width * (0.1 + rnd.nextDouble() * 0.8);
        final cy = size.height * (0.08 + rnd.nextDouble() * 0.22);
        _cloud(canvas, Offset(cx, cy), size.width * 0.08, cloud);
      }
    }

    final w = size.width;
    final h = size.height;
    final ground = h * 0.86;
    final white = Paint()..color = Colors.white;
    final shade = Paint()..color = const Color(0xFFE3E9F1);
    final accent = Paint()
      ..color = seed.isEven ? const Color(0xFF6E8FB8) : const Color(0xFF7FA7C9);
    final dark = Paint()..color = const Color(0xFF9DB0C6);

    // Ground / courtyard.
    canvas.drawRect(
      Rect.fromLTWH(0, ground, w, h - ground),
      Paint()..color = const Color(0xFFF1F4F8),
    );

    final scale = math.min(w / 360, h / 220);
    final centerX = w * 0.5;
    final baseW = 210 * scale;
    final bodyTop = ground - 62 * scale;

    // Side wings with arches.
    final body = Rect.fromLTRB(
      centerX - baseW / 2,
      bodyTop,
      centerX + baseW / 2,
      ground,
    );
    canvas.drawRect(body, white);
    canvas.drawRect(
      Rect.fromLTRB(body.left, ground - 6 * scale, body.right, ground),
      shade,
    );
    final archCount = 7;
    final archW = baseW / (archCount * 1.6);
    for (var i = 0; i < archCount; i++) {
      final ax = body.left + baseW * (i + 0.5) / archCount;
      final arch = RRect.fromRectAndCorners(
        Rect.fromCenter(
          center: Offset(ax, ground - 22 * scale),
          width: archW,
          height: 28 * scale,
        ),
        topLeft: Radius.circular(archW / 2),
        topRight: Radius.circular(archW / 2),
      );
      canvas.drawRRect(arch, i == archCount ~/ 2 ? accent : dark);
    }

    // Small side domes.
    for (final dx in [-0.3, 0.3]) {
      final c = Offset(centerX + baseW * dx, bodyTop);
      _dome(canvas, c, 22 * scale, white, shade);
    }

    // Central drum + dome.
    final drum = Rect.fromCenter(
      center: Offset(centerX, bodyTop - 12 * scale),
      width: 74 * scale,
      height: 26 * scale,
    );
    canvas.drawRect(drum, white);
    _dome(canvas, Offset(centerX, drum.top), 44 * scale, white, shade);
    // Crescent finial.
    final tip = Offset(centerX, drum.top - 44 * scale * 1.08);
    canvas.drawLine(
      tip,
      tip.translate(0, -12 * scale),
      Paint()
        ..color = AppColors.sun
        ..strokeWidth = 2 * scale,
    );
    canvas.drawCircle(
      tip.translate(0, -14 * scale),
      3.2 * scale,
      Paint()..color = AppColors.sun,
    );

    // Minarets.
    for (final dx in [-0.62, -0.5, 0.5, 0.62]) {
      final outer = dx.abs() > 0.55;
      final mx = centerX + baseW * dx;
      final mh = (outer ? 150 : 118) * scale;
      final mw = (outer ? 11 : 9) * scale;
      final top = ground - mh;
      canvas.drawRect(
        Rect.fromLTRB(mx - mw / 2, top, mx + mw / 2, ground),
        white,
      );
      canvas.drawRect(
        Rect.fromLTRB(mx + mw * 0.1, top, mx + mw / 2, ground),
        shade,
      );
      for (final f in [0.3, 0.62]) {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(mx, top + mh * f),
            width: mw * 1.7,
            height: 3.5 * scale,
          ),
          white,
        );
      }
      final cap = Path()
        ..moveTo(mx - mw * 0.65, top)
        ..quadraticBezierTo(mx - mw * 0.6, top - mw * 1.2, mx, top - mw * 2.4)
        ..quadraticBezierTo(mx + mw * 0.6, top - mw * 1.2, mx + mw * 0.65, top)
        ..close();
      canvas.drawPath(cap, accent);
    }
  }

  void _dome(Canvas canvas, Offset base, double r, Paint fill, Paint shade) {
    final path = Path()
      ..moveTo(base.dx - r, base.dy)
      ..cubicTo(
        base.dx - r,
        base.dy - r * 0.9,
        base.dx - r * 0.3,
        base.dy - r * 0.95,
        base.dx,
        base.dy - r * 1.08,
      )
      ..cubicTo(
        base.dx + r * 0.3,
        base.dy - r * 0.95,
        base.dx + r,
        base.dy - r * 0.9,
        base.dx + r,
        base.dy,
      )
      ..close();
    canvas.drawPath(path, fill);
    canvas.save();
    canvas.clipPath(path);
    canvas.drawRect(
      Rect.fromLTRB(
        base.dx + r * 0.25,
        base.dy - r * 1.2,
        base.dx + r,
        base.dy,
      ),
      shade,
    );
    canvas.restore();
  }

  void _cloud(Canvas canvas, Offset c, double r, Paint p) {
    canvas
      ..drawCircle(c, r, p)
      ..drawCircle(c.translate(r * 0.9, r * 0.2), r * 0.75, p)
      ..drawCircle(c.translate(-r * 0.9, r * 0.25), r * 0.7, p)
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(c.dx - r * 1.6, c.dy, c.dx + r * 1.7, c.dy + r * 0.8),
          Radius.circular(r * 0.4),
        ),
        p,
      );
  }

  @override
  bool shouldRepaint(MosqueScenePainter old) =>
      old.seed != seed || old.sky != sky;
}

/// Mosque avatar for the story row: photo or a small illustration.
class MosqueAvatar extends StatelessWidget {
  const MosqueAvatar({
    required this.seed,
    super.key,
    this.url,
    this.size = 58,
    this.live = false,
    this.selected = false,
  });

  final String? url;
  final int seed;
  final double size;
  final bool live;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size + (live ? 6 : 0),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Container(
            width: size,
            height: size,
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(
                color: selected || live ? AppColors.primary : AppColors.divider,
                width: selected || live ? 1.8 : 1,
              ),
            ),
            child: ClipOval(
              child: MosqueImage(url: url, seed: seed),
            ),
          ),
          if (live) const Positioned(bottom: 0, child: LiveBadgeSmall()),
        ],
      ),
    );
  }
}

class LiveBadgeSmall extends StatelessWidget {
  const LiveBadgeSmall({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: AppColors.live,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: Colors.white, width: 1.2),
      ),
      child: const Text(
        '• Live',
        style: TextStyle(
          color: Colors.white,
          fontSize: 8.5,
          fontWeight: FontWeight.w600,
          height: 1.3,
        ),
      ),
    );
  }
}
