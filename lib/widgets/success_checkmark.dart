import 'package:flutter/material.dart';

/// Лёгкая анимация "успех" — круг + галочка, нарисованные через CustomPainter.
/// Заменяет Lottie-анимацию: не требует ассетов и интернета,
/// поэтому проект гарантированно собирается и работает офлайн.
class SuccessCheckmark extends StatefulWidget {
  final double size;
  const SuccessCheckmark({super.key, this.size = 96});

  @override
  State<SuccessCheckmark> createState() => _SuccessCheckmarkState();
}

class _SuccessCheckmarkState extends State<SuccessCheckmark> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return CustomPaint(
          size: Size.square(widget.size),
          painter: _CheckPainter(progress: _controller.value),
        );
      },
    );
  }
}

class _CheckPainter extends CustomPainter {
  final double progress; // 0..1
  _CheckPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;

    final circleProgress = (progress / 0.6).clamp(0.0, 1.0);
    final checkProgress = ((progress - 0.45) / 0.55).clamp(0.0, 1.0);

    final circlePaint = Paint()
      ..color = const Color(0xFF2ECC71)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.07
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - circlePaint.strokeWidth / 2),
      -1.5708, // начинаем сверху
      6.2832 * circleProgress,
      false,
      circlePaint,
    );

    if (checkProgress > 0) {
      final p1 = Offset(center.dx - radius * 0.45, center.dy);
      final p2 = Offset(center.dx - radius * 0.12, center.dy + radius * 0.35);
      final p3 = Offset(center.dx + radius * 0.5, center.dy - radius * 0.35);

      final path = Path()..moveTo(p1.dx, p1.dy);
      if (checkProgress < 0.5) {
        final t = checkProgress / 0.5;
        path.lineTo(p1.dx + (p2.dx - p1.dx) * t, p1.dy + (p2.dy - p1.dy) * t);
      } else {
        path.lineTo(p2.dx, p2.dy);
        final t = (checkProgress - 0.5) / 0.5;
        path.lineTo(p2.dx + (p3.dx - p2.dx) * t, p2.dy + (p3.dy - p2.dy) * t);
      }

      final checkPaint = Paint()
        ..color = const Color(0xFF2ECC71)
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.08
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      canvas.drawPath(path, checkPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CheckPainter oldDelegate) => oldDelegate.progress != progress;
}
