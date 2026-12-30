import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Custom painter combining a Location Pin, the letter 'A', and a botanical Leaf
/// in Forest Green and Brushed Gold.
class AssetraLogoPainter extends CustomPainter {
  const AssetraLogoPainter({
    this.darkSurface = false,
  });

  final bool darkSurface;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final ox = (size.width - s) / 2;
    final oy = (size.height - s) / 2;

    canvas.save();
    canvas.translate(ox, oy);

    final cx = s * 0.50;

    // 1. Subtle ground pin ripple shadow
    final rippleRect = Rect.fromCenter(
      center: Offset(cx, s * 0.935),
      width: s * 0.34,
      height: s * 0.08,
    );
    canvas.drawOval(
      rippleRect,
      Paint()
        ..color = (darkSurface ? AppColors.goldBright : AppColors.forestDeep)
            .withValues(alpha: 0.22),
    );

    // 2. Location Pin outer teardrop silhouette
    final pinPath = Path()
      ..moveTo(cx, s * 0.92)
      ..cubicTo(
        s * 0.26,
        s * 0.67,
        s * 0.13,
        s * 0.52,
        s * 0.13,
        s * 0.37,
      )
      ..arcToPoint(
        Offset(s * 0.87, s * 0.37),
        radius: Radius.circular(s * 0.37),
        clockwise: true,
      )
      ..cubicTo(
        s * 0.87,
        s * 0.52,
        s * 0.74,
        s * 0.67,
        cx,
        s * 0.92,
      )
      ..close();

    final pinFill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AppColors.forest,
          AppColors.forestDeep,
        ],
      ).createShader(Rect.fromLTWH(0, 0, s, s));
    canvas.drawPath(pinPath, pinFill);

    // Inner subtle botanical highlight glow inside top of pin
    final innerGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.25, -0.35),
        radius: 0.65,
        colors: [
          AppColors.forestSoft.withValues(alpha: 0.55),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, s, s));
    canvas.drawPath(pinPath, innerGlow);

    // Gold border framing the Location Pin
    final goldShader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        AppColors.goldBright,
        AppColors.gold,
        AppColors.goldDeep,
      ],
    ).createShader(Rect.fromLTWH(0, 0, s, s));

    canvas.drawPath(
      pinPath,
      Paint()
        ..shader = goldShader
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, s * 0.042)
        ..strokeJoin = StrokeJoin.round,
    );

    // 3. Stylized architectural letter 'A' centered inside the Location Pin
    final aLegs = Path()
      ..moveTo(s * 0.31, s * 0.61)
      ..lineTo(cx, s * 0.17)
      ..lineTo(s * 0.69, s * 0.61);

    canvas.drawPath(
      aLegs,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.goldBright,
            AppColors.gold,
          ],
        ).createShader(Rect.fromLTWH(s * 0.25, s * 0.15, s * 0.50, s * 0.50))
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2.0, s * 0.072)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Small gold crossbar segment anchoring the left leg to the leaf stem
    canvas.drawLine(
      Offset(s * 0.385, s * 0.48),
      Offset(s * 0.47, s * 0.48),
      Paint()
        ..color = AppColors.goldBright
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, s * 0.048)
        ..strokeCap = StrokeCap.round,
    );

    // 4. Botanical Leaf sweeping diagonally across the 'A' crossbar
    final leafStart = Offset(s * 0.40, s * 0.525);
    final leafTip = Offset(s * 0.72, s * 0.335);
    final leafPath = Path()
      ..moveTo(leafStart.dx, leafStart.dy)
      ..quadraticBezierTo(
        s * 0.46,
        s * 0.31,
        leafTip.dx,
        leafTip.dy,
      )
      ..quadraticBezierTo(
        s * 0.64,
        s * 0.55,
        leafStart.dx,
        leafStart.dy,
      )
      ..close();

    canvas.drawPath(
      leafPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [
            AppColors.sage,
            AppColors.goldBright,
          ],
        ).createShader(Rect.fromPoints(leafStart, leafTip)),
    );

    canvas.drawPath(
      leafPath,
      Paint()
        ..color = AppColors.forestDeep.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.9, s * 0.018),
    );

    // Leaf central midrib vein
    final veinPath = Path()
      ..moveTo(s * 0.43, s * 0.505)
      ..quadraticBezierTo(
        s * 0.55,
        s * 0.43,
        s * 0.67,
        s * 0.365,
      );
    canvas.drawPath(
      veinPath,
      Paint()
        ..color = AppColors.forestDeep
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, s * 0.020)
        ..strokeCap = StrokeCap.round,
    );

    // 5. Gold pin anchor jewel near bottom point
    canvas.drawCircle(
      Offset(cx, s * 0.76),
      math.max(1.5, s * 0.028),
      Paint()..color = AppColors.goldBright,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant AssetraLogoPainter oldDelegate) =>
      oldDelegate.darkSurface != darkSurface;
}

/// Brand mark widget with optional ASSETRA wordmark and tagline.
class AssetraLogo extends StatelessWidget {
  const AssetraLogo({
    super.key,
    this.size = 72,
    this.showWordmark = false,
    this.darkSurface = false,
    this.subtitle,
  });

  final double size;
  final bool showWordmark;
  final bool darkSurface;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final mark = SizedBox(
      key: const Key('assetra-logo-mark'),
      width: size,
      height: size,
      child: CustomPaint(
        painter: AssetraLogoPainter(darkSurface: darkSurface),
      ),
    );

    if (!showWordmark) return mark;

    final titleColor =
        darkSurface ? AppColors.ivoryCard : AppColors.forestDeep;
    final subColor =
        darkSurface ? AppColors.goldBright : AppColors.inkMuted;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(height: 14),
        Text(
          'ASSETRA',
          style: TextStyle(
            color: titleColor,
            fontSize: math.max(20, size * 0.24),
            fontWeight: FontWeight.w800,
            letterSpacing: 4.2,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: subColor,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.6,
            ),
          ),
        ],
      ],
    );
  }
}
