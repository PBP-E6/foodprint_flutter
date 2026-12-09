import 'package:material_ui/material_ui.dart';

import '../../../shared/theme/app_colors.dart';

class BowlIllustration extends StatelessWidget {
  final double size;
  const BowlIllustration({super.key, this.size = 64});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _BowlPainter());
}

class _BowlPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 70);
    final bowl = Path()
      ..moveTo(8, 30)
      ..lineTo(62, 30)
      ..cubicTo(62, 47, 50, 58, 35, 58)
      ..cubicTo(20, 58, 8, 47, 8, 30)
      ..close();
    canvas.drawPath(bowl, Paint()..color = AppColors.bg);
    canvas.drawCircle(
      const Offset(29, 24),
      5,
      Paint()..color = AppColors.tinggi,
    );
    final leaf = Path()
      ..moveTo(36, 28)
      ..cubicTo(38, 22, 44, 20, 50, 22)
      ..cubicTo(48, 27, 42, 30, 36, 28)
      ..close();
    canvas.drawPath(leaf, Paint()..color = AppColors.box);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
