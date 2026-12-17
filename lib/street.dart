import 'package:flutter/material.dart';

const ink = Color(0xff162244);
const blue = Color(0xff2445d8);
const paper = Color(0xfffffcf5);
const muted = Color(0xff606881);
const line = Color(0xffe1e2de);
const orange = Color(0xffff935a);

class Street extends CustomPainter {
  const Street();
  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 240, size.height / 156);
    final p = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    const sky = Color(0xffc7d6fc);
    const shade = Color(0xff92acf2);
    const navy = Color(0xff1b328c);
    void box(double x, double y, double w, double h, Color color) {
      c.drawRect(
        Rect.fromLTWH(x, y, w, h),
        p
          ..color = color
          ..style = PaintingStyle.fill,
      );
    }

    void dot(double x, double y, double r, Color color) {
      c.drawCircle(
        Offset(x, y),
        r,
        p
          ..color = color
          ..style = PaintingStyle.fill,
      );
    }

    void stroke(double x, double y, double a, double b, [Color color = navy, double width = 1.4]) {
      c.drawLine(
        Offset(x, y),
        Offset(a, b),
        p
          ..color = color
          ..strokeWidth = width,
      );
    }

    void shape(Path path, Color color) {
      c.drawPath(
        path,
        p
          ..style = PaintingStyle.fill
          ..color = color,
      );
    }

    dot(169, 45, 34, orange);
    for (int i = 0; i < 6; i++) {
      final x = 8.0 + i * 38;
      final h = [52, 76, 66, 45, 65, 83][i].toDouble();
      box(x, 140 - h, 34, h, sky);
      for (int j = 0; j < 3; j++) {
        box(x + 5 + j * 9, 148 - h, 5, 10, paper);
      }
    }
    box(40, 14, 3, 125, navy);
    stroke(32, 22, 51, 22, navy, 3);
    for (double y in [18, 23]) {
      c.drawPath(
        Path()
          ..moveTo(0, y + 13)
          ..quadraticBezierTo(24, y + 13, 41, y)
          ..quadraticBezierTo(91, y + 30, 145, y - 12),
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = navy,
      );
    }
    for (double x in [76, 88, 96]) {
      dot(x, 31 + (x % 3), 2, navy);
      stroke(x - 1, 32, x - 4, 35);
    }
    for (double x in [23, 213]) {
      dot(x, 89, 19, shade);
      dot(x + 4, 72, 13, shade);
      stroke(x, 75, x, 140, navy, 2);
      stroke(x, 109, x - 10, 90);
      stroke(x, 99, x + 10, 82);
    }
    box(59, 48, 130, 93, blue);
    box(67, 52, 114, 86, paper);
    box(54, 43, 140, 6, navy);
    box(58, 39, 132, 5, blue);
    for (int i = 0; i < 5; i++) {
      box(94 + i * 13, 55, 8, 4, blue);
    }
    box(75, 86, 52, 43, navy);
    box(136, 86, 37, 52, navy);
    box(140, 90, 29, 32, shade);
    stroke(145, 102, 151, 96, paper);
    stroke(145, 109, 158, 96, paper);
    for (int i = 0; i < 6; i++) {
      final x = 79.0 + i * 7;
      box(x, 103 - i % 3 * 3, 5, 9 + i % 3 * 3, i.isEven ? orange : sky);
    }
    box(72, 112, 58, 5, blue);
    box(72, 117, 58, 13, shade);
    for (int i = 0; i < 11; i++) {
      final x = 47.0 + i * 14;
      final a = 58.0 + i * 12;
      final color = i.isEven ? blue : paper;
      shape(
        Path()
          ..moveTo(a, 65)
          ..relativeLineTo(12, 0)
          ..lineTo(x + 14, 82)
          ..lineTo(x, 82)
          ..close(),
        color,
      );
      dot(x + 7, 83, 7, i.isEven ? navy : sky);
      box(x, 81, 14, 3, i.isEven ? navy : sky);
    }
    for (double x in [54, 188]) {
      for (int i = -2; i <= 2; i++) {
        stroke(x, 132, x + i * 4, 111 + i.abs() * 5, navy, 4);
      }
      box(x - 8, 126, 16, 14, orange);
      box(x - 10, 125, 20, 4, blue);
    }
    stroke(3, 141, 237, 141, navy, 2);
    stroke(31, 147, 110, 147, shade);
    stroke(121, 147, 138, 147, shade);
    stroke(172, 151, 202, 151, shade);
  }

  @override
  bool shouldRepaint(Street oldDelegate) => false;
}
