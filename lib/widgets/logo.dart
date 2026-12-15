import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';

class BoingLogo extends StatelessWidget {
  const BoingLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: "Boing logo",
      image: true,
      child: Center(
        child: CustomPaint(
          size: const Size(148, 104),
          painter: const LogoPainter(),
        ),
      ),
    );
  }
}

class LogoPainter extends CustomPainter {
  const LogoPainter();

  static const Color fade = Color(0x00C9B5F5);

  @override
  void paint(Canvas canvas, Size size) {
    trail(canvas, Path()
      ..moveTo(6, 100)
      ..cubicTo(34, 82, 52, 66, 68, 52)
      ..cubicTo(54, 40, 40, 30, 30, 24),
      Alignment.bottomLeft, Alignment.topRight);
    trail(canvas, Path()
      ..moveTo(142, 4)
      ..cubicTo(114, 22, 96, 38, 80, 52)
      ..cubicTo(94, 64, 106, 72, 116, 78),
      Alignment.topRight, Alignment.bottomLeft);
    ball(canvas, const Offset(26, 21), BoingColors.primary, 0.35);
    ball(canvas, const Offset(122, 82), BoingColors.accent, 0.4);
  }

  void trail(Canvas canvas, Path path, Alignment from, Alignment to) {
    final bounds = path.getBounds();
    final paint = Paint()
      ..shader = LinearGradient(begin: from, end: to,
        colors: const [fade, BoingColors.accent]).createShader(bounds)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final metric in path.computeMetrics()) {
      for (double d = 0; d < metric.length; d += 10) {
        final start = metric.getTangentForOffset(d)!.position;
        final end = metric.getTangentForOffset(
          (d + 1).clamp(0, metric.length))!.position;
        canvas.drawLine(start, end, paint);
      }
    }
  }

  void ball(Canvas canvas, Offset centre, Color color, double shine) {
    canvas.drawCircle(centre, 13, Paint()..color = color);
    canvas.drawCircle(centre - const Offset(4.5, 4.5), 4,
      Paint()..color = Colors.white.withValues(alpha: shine));
  }

  @override
  bool shouldRepaint(LogoPainter oldDelegate) => false;
}
