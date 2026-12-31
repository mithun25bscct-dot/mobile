import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Custom Nightcore Shield emblem drawn entirely with Flutter [CustomPainter].
///
/// Features a faceted dark-navy shield core, electric-blue & cyan gradient rim,
/// glowing halo, inner radar arcs, and a crisp guard chevron.
class NightcoreShieldLogo extends StatelessWidget {
  const NightcoreShieldLogo({
    super.key,
    this.size = 132,
    this.glowIntensity = 0.75,
  });

  final double size;
  final double glowIntensity;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _NightcoreShieldPainter(glowIntensity: glowIntensity),
      ),
    );
  }
}

class _NightcoreShieldPainter extends CustomPainter {
  _NightcoreShieldPainter({required this.glowIntensity});

  final double glowIntensity;

  Path _buildShieldPath(Size size, {double inset = 0}) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    return Path()
      ..moveTo(cx, inset + h * 0.06)
      ..lineTo(w - inset - w * 0.14, inset + h * 0.19)
      ..quadraticBezierTo(
        w - inset - w * 0.12,
        h * 0.62,
        cx,
        h - inset - h * 0.07,
      )
      ..quadraticBezierTo(
        inset + w * 0.12,
        h * 0.62,
        inset + w * 0.14,
        inset + h * 0.19,
      )
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final outerShield = _buildShieldPath(size);
    final innerShield = _buildShieldPath(size, inset: w * 0.065);

    // 1. Subtle outer Nightcore glow halo
    final glowPaint = Paint()
      ..color = AppTheme.electricBlue.withValues(alpha: 0.32 * glowIntensity)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.14);
    canvas.drawPath(outerShield, glowPaint);

    // 2. Cyan core aura behind emblem
    final cyanAura = Paint()
      ..color = AppTheme.cyanSecondary.withValues(alpha: 0.18 * glowIntensity)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.08);
    canvas.drawCircle(Offset(cx, h * 0.48), w * 0.28, cyanAura);

    // 3. Outer gradient metallic rim
    final rimPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AppTheme.cyanSecondary,
          AppTheme.electricBlue,
          Color(0xFF0E3A7A),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(outerShield, rimPaint);

    // 4. Inner dark-navy faceted shield body
    final bodyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF102849),
          AppTheme.navyPrimary,
          Color(0xFF060E1B),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(innerShield, bodyPaint);

    // 5. Right half subtle facet highlight
    canvas.save();
    canvas.clipPath(innerShield);
    final facetPaint = Paint()
      ..color = AppTheme.electricBlue.withValues(alpha: 0.10);
    canvas.drawRect(Rect.fromLTWH(cx, 0, cx, h), facetPaint);

    // 6. Subtle watch radar arcs inside the shield
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.018
      ..strokeCap = StrokeCap.round
      ..color = AppTheme.cyanSecondary.withValues(alpha: 0.42);
    final arcCenter = Offset(cx, h * 0.43);
    canvas.drawArc(
      Rect.fromCircle(center: arcCenter, radius: w * 0.17),
      -2.35,
      1.55,
      false,
      arcPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: arcCenter, radius: w * 0.26),
      -2.25,
      1.35,
      false,
      arcPaint..color = AppTheme.electricBlue.withValues(alpha: 0.55),
    );
    canvas.restore();

    // 7. Crisp inner glowing border
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.015
      ..color = AppTheme.cyanSecondary.withValues(alpha: 0.85);
    canvas.drawPath(innerShield, strokePaint);

    // 8. Center patrol chevron + beacon dot
    final chevronPath = Path()
      ..moveTo(cx - w * 0.16, h * 0.50)
      ..lineTo(cx, h * 0.63)
      ..lineTo(cx + w * 0.16, h * 0.50);
    final chevronPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.048
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = const LinearGradient(
        colors: [AppTheme.cyanSecondary, AppTheme.electricBlue],
      ).createShader(Rect.fromLTWH(cx - w * 0.16, h * 0.45, w * 0.32, h * 0.22));
    canvas.drawPath(chevronPath, chevronPaint);

    // Top beacon pulse dot
    final dotPaint = Paint()..color = AppTheme.cyanSecondary;
    canvas.drawCircle(Offset(cx, h * 0.43), w * 0.038, dotPaint);
    canvas.drawCircle(
      Offset(cx, h * 0.43),
      w * 0.068,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.014
        ..color = AppTheme.cyanSecondary.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(covariant _NightcoreShieldPainter oldDelegate) =>
      oldDelegate.glowIntensity != glowIntensity;
}
