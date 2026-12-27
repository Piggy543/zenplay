import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Crteži za ekrane koji su inače prazni. Svi dijele isti motiv: mirno more
/// noću. Crtaju se kodom, pa prate temu i oštri su na svakom ekranu.
enum Illustration { record, playlists, favorites, search }

class IllustrationView extends StatelessWidget {
  const IllustrationView(this.illustration, {super.key, this.width = 240});

  final Illustration illustration;
  final double width;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(
      width,
      width * _RoundPainter.area.height / _RoundPainter.area.width,
    ),
    painter: _RoundPainter(illustration, _Palette.of(context)),
  );
}

/// Mjesec iznad mora. Kako [progress] ide od 0 do 1, mjesec tone u more.
class NightSea extends StatelessWidget {
  const NightSea({super.key, this.progress = 0});

  final double progress;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(double.infinity, 130),
    painter: _NightSeaPainter(progress, _Palette.of(context)),
  );
}

class _Palette {
  const _Palette({
    required this.sky,
    required this.star,
    required this.moon,
    required this.heart,
    required this.waves,
    required this.glint,
    required this.lens,
    required this.card,
    required this.accent,
  });

  factory _Palette.of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _dark : _light;

  static const _light = _Palette(
    sky: [Color(0xFFD9CEFA), Color(0xFFF9E1EE)],
    star: Color(0xFFFFFFFF),
    moon: [Color(0xFFC2347F), Color(0xFF7C5CE0)],
    heart: [Color(0xFFC2347F), Color(0xFF9A4FB8)],
    waves: [Color(0xFFB9A6F2), Color(0xFF9179E2), Color(0xFF6F58C9)],
    glint: Color(0xFFFFFFFF),
    lens: [Color(0xFFF3EEFF), Color(0xFFFBE6F1)],
    card: Color(0xFFFFFFFF),
    accent: Color(0xFF6D4BD8),
  );

  static const _dark = _Palette(
    sky: [Color(0xFF4A3F86), Color(0xFF232A4C)],
    star: Color(0xFFF1E9FF),
    moon: [Color(0xFFF472B6), Color(0xFFA78BFA)],
    heart: [Color(0xFFF472B6), Color(0xFFA35BD0)],
    waves: [Color(0xFF5A4FA3), Color(0xFF40397C), Color(0xFF2C2C5C)],
    glint: Color(0xFFC9B8FF),
    lens: [Color(0xFF5D4FA8), Color(0xFF36386C)],
    card: Color(0xFF1E2540),
    accent: Color(0xFFA78BFA),
  );

  final List<Color> sky;
  final Color star;
  final List<Color> moon;
  final List<Color> heart;
  final List<Color> waves;
  final Color glint;
  final List<Color> lens;
  final Color card;
  final Color accent;
}

// Znakovi na mreži 24 × 24, kao i ikone u aplikaciji.
final _note = Path()
  ..moveTo(12, 3)
  ..lineTo(12, 13.55)
  ..arcToPoint(
    const Offset(14, 17),
    radius: const Radius.circular(4),
    largeArc: true,
    clockwise: false,
  )
  ..lineTo(14, 7)
  ..lineTo(18, 7)
  ..lineTo(18, 3)
  ..close();

final _heart = Path()
  ..moveTo(12, 21.35)
  ..lineTo(10.55, 20.03)
  ..cubicTo(5.4, 15.36, 2, 12.28, 2, 8.5)
  ..cubicTo(2, 5.42, 4.42, 3, 7.5, 3)
  ..cubicTo(9.24, 3, 10.91, 3.81, 12, 5.09)
  ..cubicTo(13.09, 3.81, 14.76, 3, 16.5, 3)
  ..cubicTo(19.58, 3, 22, 5.42, 22, 8.5)
  ..cubicTo(22, 12.28, 18.6, 15.36, 13.45, 20.04)
  ..close();

final _crescent = Path()
  ..moveTo(21, 12.79)
  ..arcToPoint(
    const Offset(11.21, 3),
    radius: const Radius.circular(9),
    largeArc: true,
  )
  ..arcToPoint(
    const Offset(21, 12.79),
    radius: const Radius.circular(7),
    clockwise: false,
  )
  ..close();

final _star = Path()
  ..moveTo(0, -5)
  ..quadraticBezierTo(0.7, -0.7, 5, 0)
  ..quadraticBezierTo(0.7, 0.7, 0, 5)
  ..quadraticBezierTo(-0.7, 0.7, -5, 0)
  ..quadraticBezierTo(-0.7, -0.7, 0, -5)
  ..close();

Paint _gradient(
  List<Color> colors,
  Rect bounds, {
  Alignment begin = Alignment.topLeft,
  Alignment end = Alignment.bottomRight,
}) => Paint()
  ..shader = LinearGradient(
    begin: begin,
    end: end,
    colors: colors,
  ).createShader(bounds);

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round;

Path _dashed(Path path, double dash, double gap) {
  final result = Path();
  for (final metric in path.computeMetrics()) {
    // Razmak se malo prilagodi, da se crtice na spoju ne preklope.
    final step = metric.length / (metric.length / (dash + gap)).round();
    for (var at = 0.0; at < metric.length - 0.01; at += step) {
      result.addPath(metric.extractPath(at, at + dash), Offset.zero);
    }
  }
  return result;
}

abstract class _Painter extends CustomPainter {
  const _Painter(this.palette);

  final _Palette palette;

  void sky(Canvas canvas, Rect area) => canvas.drawRect(
    area,
    _gradient(
      palette.sky,
      area,
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    ),
  );

  void stars(Canvas canvas, List<(double x, double y, double scale)> places) {
    for (final (x, y, scale) in places) {
      canvas
        ..save()
        ..translate(x, y)
        ..scale(scale)
        ..drawPath(_star, Paint()..color = palette.star)
        ..restore();
    }
  }

  void wave(
    Canvas canvas,
    Size size,
    Color color, {
    required double y,
    required double length,
    required double phase,
    double height = 5,
  }) {
    final path = Path()..moveTo(0, size.height);
    for (var x = 0.0; x < size.width + 4; x += 4) {
      path.lineTo(x, y + height * sin(x / length * 2 * pi + phase));
    }
    path.lineTo(size.width + 4, size.height);
    canvas.drawPath(path, Paint()..color = color);
  }

  /// Odsjaj na vodi.
  void glint(Canvas canvas, Offset center, double width, double opacity) =>
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: center, width: width, height: 3),
          const Radius.circular(1.5),
        ),
        Paint()..color = palette.glint.withValues(alpha: opacity),
      );

  void symbol(
    Canvas canvas,
    Path path,
    Offset center,
    double scale,
    Paint paint, {
    double degrees = 0,
  }) {
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(degrees * pi / 180)
      ..scale(scale)
      ..translate(-12, -12)
      ..drawPath(path, paint)
      ..restore();
  }
}

class _RoundPainter extends _Painter {
  const _RoundPainter(this.illustration, super.palette);

  static const area = Size(240, 220);

  final Illustration illustration;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / area.width)
      ..save()
      ..clipPath(
        Path()..addOval(
          Rect.fromCircle(center: const Offset(120, 110), radius: 94),
        ),
      );
    sky(canvas, Offset.zero & area);
    // Prvo ono unutar kruga, a nakon restore() ono što viri iz njega.
    switch (illustration) {
      case Illustration.record:
        stars(canvas, [
          (66, 64, 1),
          (172, 48, 1.2),
          (92, 34, 0.7),
          (190, 92, 0.7),
        ]);
        _record(canvas);
        _sea(canvas, 126);
        _glints(canvas, 140);
        canvas.restore();
        _smallNote(canvas, const Offset(212, 62), 1.5, 10);
        _smallNote(canvas, const Offset(12, 86), 1.15, -10, opacity: 0.65);
      case Illustration.playlists:
        stars(canvas, [(64, 60, 0.9), (120, 34, 1.1), (180, 62, 0.8)]);
        _sea(canvas, 146);
        canvas.restore();
        _cards(canvas);
      case Illustration.favorites:
        stars(canvas, [
          (62, 72, 1),
          (178, 58, 1.2),
          (90, 38, 0.7),
          (192, 100, 0.6),
        ]);
        _sea(canvas, 142);
        _glints(canvas, 155);
        canvas.restore();
        symbol(
          canvas,
          _heart,
          const Offset(120, 92),
          4.6,
          _gradient(palette.heart, _heart.getBounds()),
        );
        _shine(canvas, const Offset(88, 84), const Offset(104, 67));
        _smallNote(canvas, const Offset(204, 44), 1.3, 10);
      case Illustration.search:
        stars(canvas, [(182, 60, 1.1), (150, 34, 0.7)]);
        _sea(canvas, 152);
        canvas.restore();
        _magnifier(canvas);
    }
    canvas.restore();
  }

  void _sea(Canvas canvas, double y) {
    final [far, middle, near] = palette.waves;
    wave(canvas, area, far, y: y, length: 96, phase: 0);
    wave(canvas, area, middle, y: y + 17, length: 110, phase: 2);
    wave(canvas, area, near, y: y + 36, length: 90, phase: 4);
  }

  void _glints(Canvas canvas, double y) {
    glint(canvas, Offset(120, y), 46, 0.7);
    glint(canvas, Offset(116, y + 12), 30, 0.55);
    glint(canvas, Offset(124, y + 27), 30, 0.4);
  }

  void _smallNote(
    Canvas canvas,
    Offset center,
    double scale,
    double degrees, {
    double opacity = 1,
  }) => symbol(
    canvas,
    _note,
    center,
    scale,
    Paint()..color = palette.accent.withValues(alpha: opacity),
    degrees: degrees,
  );

  void _shine(Canvas canvas, Offset from, Offset to) => canvas.drawPath(
    Path()
      ..moveTo(from.dx, from.dy)
      ..quadraticBezierTo(from.dx + 3, to.dy + 2, to.dx, to.dy),
    _stroke(Colors.white.withValues(alpha: 0.55), 5),
  );

  void _record(Canvas canvas) {
    const center = Offset(120, 98);
    canvas.drawCircle(
      center,
      52,
      _gradient(palette.moon, Rect.fromCircle(center: center, radius: 52)),
    );
    for (final radius in const [44.0, 36.0, 28.0]) {
      canvas.drawCircle(
        center,
        radius,
        _stroke(Colors.white.withValues(alpha: 0.28), 1.5),
      );
    }
    canvas
      ..drawCircle(
        center,
        18,
        Paint()..color = Colors.white.withValues(alpha: 0.92),
      )
      ..drawCircle(center, 5, Paint()..color = palette.moon.last);
  }

  void _cards(Canvas canvas) {
    final white = Paint()..color = Colors.white.withValues(alpha: 0.92);
    for (final (degrees, colors, path, x) in [
      (-27.0, const [Color(0xFF6E7FB0), Color(0xFF2E3A66)], _note, 100.0),
      (27.0, [palette.heart.first, const Color(0xFF6B3F9E)], _heart, 140.0),
    ]) {
      const card = Rect.fromLTWH(82, 62, 76, 76);
      canvas
        ..save()
        ..translate(120, 190)
        ..rotate(degrees * pi / 180)
        ..translate(-120, -190)
        ..drawRRect(
          RRect.fromRectAndRadius(card, const Radius.circular(19)),
          _gradient(colors, card),
        );
      symbol(canvas, path, Offset(x, 84), 1.05, white, degrees: -degrees);
      canvas.restore();
    }
    final empty = RRect.fromRectAndRadius(
      const Rect.fromLTWH(78, 66, 84, 84),
      const Radius.circular(21),
    );
    canvas
      ..drawRRect(empty, Paint()..color = palette.card)
      ..drawPath(
        _dashed(Path()..addRRect(empty), 9, 7),
        _stroke(palette.accent, 3),
      )
      ..drawPath(
        Path()
          ..moveTo(120, 92)
          ..lineTo(120, 124)
          ..moveTo(104, 108)
          ..lineTo(136, 108),
        _stroke(palette.accent, 5),
      );
  }

  void _magnifier(Canvas canvas) {
    const center = Offset(110, 98);
    canvas
      ..drawLine(
        const Offset(147, 137),
        const Offset(178, 168),
        _stroke(palette.accent, 15),
      )
      ..drawCircle(
        center,
        50,
        _gradient(
          palette.lens,
          Rect.fromCircle(center: center, radius: 50),
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      )
      ..drawCircle(center, 50, _stroke(palette.accent, 9));
    symbol(
      canvas,
      _dashed(_note, 2, 1.6),
      const Offset(111, 98),
      2.7,
      _stroke(palette.accent.withValues(alpha: 0.85), 1),
    );
    _shine(canvas, const Offset(76, 86), const Offset(98, 63));
  }

  @override
  bool shouldRepaint(_RoundPainter old) =>
      old.illustration != illustration || old.palette != palette;
}

class _NightSeaPainter extends _Painter {
  const _NightSeaPainter(this.progress, super.palette);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final Size(:width, :height) = size;
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    sky(canvas, Offset.zero & size);
    stars(canvas, [
      (width * 0.13, 34, 1),
      (width * 0.28, 58, 0.7),
      (width * 0.375, 24, 0.9),
      (width * 0.56, 20, 0.6),
      (width * 0.79, 66, 0.6),
      (width * 0.875, 30, 1.1),
    ]);
    final moon = Offset(
      width * (0.68 - 0.3 * progress),
      // Sve brže prema kraju, da se mjesec većinu vremena vidi cijel.
      46 + (height - 16 - 46) * progress * progress,
    );
    symbol(
      canvas,
      _crescent,
      moon,
      2.9,
      _gradient(palette.moon, _crescent.getBounds()),
    );
    final [far, middle, near] = palette.waves;
    final y = height - 52;
    wave(canvas, size, far, y: y, length: 150, phase: 0);
    wave(canvas, size, middle, y: y + 16, length: 170, phase: 2);
    wave(canvas, size, near, y: y + 33, length: 130, phase: 4, height: 4);
    // Odsjaj blijedi zajedno s mjesecom.
    final light = 1 - progress;
    glint(canvas, Offset(moon.dx, y + 11), 40, 0.7 * light);
    glint(canvas, Offset(moon.dx - 5, y + 23), 26, 0.5 * light);
    glint(canvas, Offset(moon.dx + 4, y + 38), 34, 0.35 * light);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_NightSeaPainter old) =>
      old.progress != progress || old.palette != palette;
}
