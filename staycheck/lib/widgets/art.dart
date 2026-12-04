import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data.dart';

/// 목업 sc(t,k,pal) 객실 일러스트. k=0 객실, 1 욕실/주방, 2 외관.
class RoomArt extends StatelessWidget {
  final Room room;
  final int k;
  const RoomArt(this.room, {super.key, this.k = 0});

  @override
  Widget build(BuildContext context) => Semantics(
    label: '객실 일러스트',
    child: ClipRect(
      child: CustomPaint(
        painter: _RoomPainter(room.t, k, room.pal),
        size: Size.infinite,
      ),
    ),
  );
}

class _Svg {
  final Canvas c;
  _Svg(this.c);

  void rect(
    double x,
    double y,
    double w,
    double h,
    Color col, [
    double r = 0,
    double o = 1,
  ]) {
    final p = Paint()..color = col.withValues(alpha: col.a * o);
    final rr = math.min(r, math.min(w, h) / 2);
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(rr)),
      p,
    );
  }

  void circle(double x, double y, double r, Color col, [double o = 1]) =>
      c.drawCircle(Offset(x, y), r, Paint()..color = col.withValues(alpha: o));

  void lines(List<List<double>> segs, Color col, [double w = 3, double o = 1]) {
    final p = Paint()
      ..color = col.withValues(alpha: o)
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final s in segs) {
      c.drawLine(Offset(s[0], s[1]), Offset(s[2], s[3]), p);
    }
  }

  void poly(List<Offset> pts, Color col) =>
      c.drawPath(Path()..addPolygon(pts, true), Paint()..color = col);

  void win(double x, double y, double w, double h) {
    rect(x, y, w, h, const Color(0xFFBFE4F7), 4);
    final x1 = x + w * .35, y1 = y + h * .65 - h * .25;
    final x2 = x1 + w * .3, y2 = y1 + h * .15;
    final x3 = x2 + w * .35, y3 = y2 - h * .2;
    poly([
      Offset(x, y + h),
      Offset(x, y + h * .65),
      Offset(x1, y1),
      Offset(x2, y2),
      Offset(x3, y3),
      Offset(x3, y + h),
    ], const Color(0xFF8FD09A));
    lines([
      [x + w / 2, y, x + w / 2, y + h],
      [x, y + h / 2, x + w, y + h / 2],
    ], Colors.white);
  }
}

const _w = Colors.white;

class _RoomPainter extends CustomPainter {
  final String t;
  final int k;
  final List<Color> pal;
  _RoomPainter(this.t, this.k, this.pal);

  @override
  void paint(Canvas canvas, Size size) {
    // viewBox 320x200, preserveAspectRatio xMidYMid slice
    final sc = math.max(size.width / 320, size.height / 200);
    canvas.save();
    canvas.translate((size.width - 320 * sc) / 2, (size.height - 200 * sc) / 2);
    canvas.scale(sc);
    final s = _Svg(canvas);
    final w = pal[0], f = pal[1], a = pal[2];

    if (k == 2) {
      s.rect(0, 0, 320, 200, const Color(0xFFBFE6FA));
      s.circle(268, 40, 18, const Color(0xFFFFF2A8));
      s.poly(const [
        Offset(0, 130),
        Offset(80, 85),
        Offset(150, 125),
        Offset(230, 75),
        Offset(320, 130),
        Offset(320, 200),
        Offset(0, 200),
      ], const Color(0xFF8FD09A));
      s.circle(40, 122, 22, const Color(0xFF4FAE6C));
      s.circle(72, 128, 16, const Color(0xFF6BC283));
      s.circle(288, 120, 20, const Color(0xFF4FAE6C));
      s.rect(0, 140, 320, 60, f);
      if (t == 'pool') {
        s.rect(36, 152, 248, 38, const Color(0xFF4CC3EA), 10);
        s.lines(
          [
            [52, 164, 268, 164],
            [52, 176, 268, 176],
          ],
          _w,
          2,
          .6,
        );
        s.rect(240, 146, 6, 18, const Color(0xFFD9DEE3), 3);
      } else {
        const g = Color(0xFF2B2F33);
        s.rect(40, 150, 70, 8, a, 3);
        s.rect(48, 158, 5, 26, a);
        s.rect(97, 158, 5, 26, a);
        s.rect(190, 148, 64, 22, g, 8);
        s.rect(198, 170, 5, 20, g);
        s.rect(240, 170, 5, 20, g);
        s.circle(205, 142, 6, const Color(0xFFFF9D5C));
        s.circle(228, 140, 5, const Color(0xFFFFCF6B));
      }
    } else if (k == 1 && (t == 'bed' || t == 'pool')) {
      s.rect(0, 0, 320, 200, w);
      s.lines(
        [
          for (final y in [40.0, 80.0, 120.0]) [0, y, 320, y],
          for (final x in [64.0, 128.0, 192.0, 256.0]) [x, 0, x, 160],
        ],
        Colors.black,
        1,
        .08,
      );
      s.win(214, 28, 66, 56);
      s.rect(0, 160, 320, 40, f);
      s.rect(28, 108, 170, 58, _w, 26);
      s.rect(38, 116, 150, 42, const Color(0xFFDFF3FB), 20);
      s.rect(196, 96, 6, 26, const Color(0xFFAEB6BD), 3);
      s.rect(186, 94, 22, 5, const Color(0xFFAEB6BD), 2);
      s.rect(240, 118, 40, 48, a, 5);
      s.rect(240, 132, 40, 4, _w, 0, .6);
    } else if (k == 1) {
      s.rect(0, 0, 320, 200, w);
      s.rect(20, 18, 280, 50, a, 6);
      s.lines(
        [
          [160, 18, 160, 68],
        ],
        _w,
        2,
      );
      s.rect(20, 108, 280, 82, a, 6);
      s.rect(14, 100, 292, 10, const Color(0xFFF6F2EA), 3);
      s.rect(110, 94, 50, 7, const Color(0xFFB9C2C8), 3);
      s.rect(132, 80, 5, 14, const Color(0xFFAAAABB), 2);
      s.rect(208, 76, 44, 24, const Color(0xFFE3E7EA), 5);
      s.rect(204, 72, 52, 6, const Color(0xFFCFD5D9), 3);
      s.lines(
        [
          [60, 128, 100, 128],
          [220, 128, 260, 128],
        ],
        _w,
        3,
      );
    } else if (t == 'bed') {
      s.rect(0, 0, 320, 200, w);
      s.rect(0, 148, 320, 52, f);
      s.win(206, 32, 82, 66);
      s.rect(36, 66, 152, 54, a, 8);
      s.rect(30, 112, 164, 40, _w, 8);
      s.rect(30, 128, 164, 24, a, 8, .55);
      s.rect(46, 100, 52, 20, _w, 8);
      s.rect(106, 100, 52, 20, _w, 8);
      s.rect(206, 118, 34, 34, a, 4);
      s.circle(223, 108, 10, const Color(0xFFFFE9A8));
      s.rect(68, 160, 110, 18, a, 9, .35);
    } else if (t == 'ondol') {
      s.rect(0, 0, 320, 200, w);
      s.rect(0, 120, 320, 80, f);
      s.rect(206, 28, 84, 72, const Color(0xFFFFF7E8), 3);
      s.lines(
        [
          [206, 52, 290, 52],
          [206, 76, 290, 76],
          [234, 28, 234, 100],
          [262, 28, 262, 100],
        ],
        a,
        2,
      );
      s.rect(16, 76, 72, 14, const Color(0xFFF4D6E0), 5);
      s.rect(20, 90, 66, 14, const Color(0xFFCFE3F5), 5);
      s.rect(16, 104, 72, 14, const Color(0xFFFFF3C4), 5);
      s.rect(86, 136, 130, 10, a, 3);
      s.rect(96, 146, 6, 22, a);
      s.rect(200, 146, 6, 22, a);
      s.rect(56, 146, 30, 18, const Color(0xFFE4605A), 8);
      s.rect(226, 146, 30, 18, const Color(0xFF4F9BD9), 8);
    } else if (t == 'loft') {
      s.rect(0, 0, 320, 200, w);
      s.rect(0, 168, 320, 32, f);
      s.win(246, 40, 54, 84);
      s.rect(0, 88, 206, 10, a);
      s.rect(24, 62, 126, 26, _w, 7);
      s.rect(24, 52, 28, 16, _w, 7);
      s.lines(
        [
          [0, 60, 206, 60],
          for (final x in [28.0, 70.0, 112.0, 154.0, 196.0]) [x, 60, x, 88],
        ],
        a,
        3,
      );
      s.rect(208, 98, 5, 72, a);
      s.rect(224, 98, 5, 72, a);
      s.lines(
        [
          for (final y in [114.0, 132.0, 150.0]) [213, y, 224, y],
        ],
        a,
        3,
      );
      s.rect(36, 134, 132, 34, const Color(0xFF7FA6C9), 10);
      s.rect(30, 122, 144, 20, const Color(0xFF92B7D8), 9);
    } else {
      s.rect(0, 0, 320, 200, w);
      s.rect(30, 28, 260, 112, const Color(0xFFBFE4F7), 4);
      s.circle(80, 92, 18, const Color(0xFF6BC283));
      s.circle(240, 88, 22, const Color(0xFF4FAE6C));
      s.rect(30, 100, 260, 40, const Color(0xFF4CC3EA));
      s.lines(
        [
          [117, 28, 117, 140],
          [203, 28, 203, 140],
        ],
        a,
        3,
      );
      s.rect(0, 140, 320, 60, f);
      s.rect(56, 150, 74, 12, _w, 6);
      s.rect(56, 142, 26, 9, _w, 5);
      s.rect(186, 148, 100, 34, a, 10);
      s.rect(180, 138, 112, 16, a, 8);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RoomPainter o) => o.t != t || o.k != k || o.pal != pal;
}

/// 목업의 마스코트(bear) 일러스트.
class Mascot extends StatelessWidget {
  final double size;
  const Mascot({super.key, this.size = 64});

  @override
  /// assets/images/mascot.png 캐릭터 그림. 파일이 없으면 예전 그림으로 그린다.
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Image.asset(
      'assets/images/mascot.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) =>
          CustomPaint(size: Size.square(size), painter: _MascotPainter()),
    ),
  );
}

class _MascotPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 80);
    const dk = Color(0xFF0F3D3A), gold = Color(0xFFE8B84A);
    final s = _Svg(canvas);
    canvas.drawPath(
      Path()
        ..moveTo(17, 78)
        ..cubicTo(17, 65, 27, 59, 40, 59)
        ..cubicTo(53, 59, 63, 65, 63, 78)
        ..close(),
      Paint()..color = dk,
    );
    s.circle(33, 68, 1.8, gold);
    s.circle(47, 68, 1.8, gold);
    s.poly(const [
      Offset(22, 28),
      Offset(14, 18),
      Offset(26, 20),
    ], const Color(0xFF2FA86B));
    s.poly(const [
      Offset(58, 28),
      Offset(66, 18),
      Offset(54, 20),
    ], const Color(0xFF2FA86B));
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(40, 42), width: 42, height: 36),
      Paint()..color = const Color(0xFF4CC98A),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(40, 50), width: 22, height: 15),
      Paint()..color = const Color(0xFF9BE8BD),
    );
    s.circle(36, 49, 1.2, dk);
    s.circle(44, 49, 1.2, dk);
    s.circle(30, 40, 3, dk);
    s.circle(50, 40, 3, dk);
    s.circle(31, 39, 1, Colors.white);
    s.circle(51, 39, 1, Colors.white);
    s.circle(24, 47, 3, const Color(0xFFFF9FB0), .7);
    s.circle(56, 47, 3, const Color(0xFFFF9FB0), .7);
    canvas.drawPath(
      Path()
        ..moveTo(34, 54)
        ..quadraticBezierTo(40, 58, 46, 54),
      Paint()
        ..color = dk
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    s.rect(22, 10, 36, 16, dk, 5);
    s.rect(22, 21, 36, 3, gold);
    s.circle(40, 9, 3, gold);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
