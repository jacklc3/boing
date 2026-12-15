import 'dart:math';

import 'package:material_ui/material_ui.dart';

class GoogleMark extends StatelessWidget {
  const GoogleMark({super.key});

  @override
  Widget build(BuildContext context) {
    return const CustomPaint(size: Size.square(18), painter: GooglePainter());
  }
}

class GooglePainter extends CustomPainter {
  const GooglePainter();

  static const blue = Color(0xFF4285F4);

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.2;
    final rect = Offset.zero & size;
    final arc = rect.deflate(stroke / 2);
    double rad(double degrees) => degrees * pi / 180;
    for (final (colour, start, sweep) in [
      (blue, -8.0, 53.0),
      (const Color(0xFF34A853), 45.0, 90.0),
      (const Color(0xFFFBBC05), 135.0, 75.0),
      (const Color(0xFFEA4335), 210.0, 105.0),
    ]) {
      canvas.drawArc(arc, rad(start), rad(sweep), false, Paint()
        ..color = colour
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke);
    }
    canvas.drawRect(Rect.fromLTRB(size.width / 2, (size.height - stroke) / 2,
      size.width - stroke * 0.05, (size.height + stroke) / 2),
      Paint()..color = blue);
  }

  @override
  bool shouldRepaint(GooglePainter oldDelegate) => false;
}
