import 'dart:math';

import 'package:flutter/material.dart';

import '../../theme/design_tokens.dart';

/// "Go back" mark for the Settings tab button, drawn with a painter so no
/// image asset ships in the APK and the strokes follow the theme's primary
/// color exactly.
///
/// Morph: the settings gear (ring + eight teeth) spins and collapses into
/// the center while a back arrow draws out over [kSettingsBackDuration]
/// with an ease-out curve, then holds still — no looping.
const Duration kSettingsBackDuration = Duration(milliseconds: 360);

class SettingsBackIcon extends StatefulWidget {
  final double size;
  final Color? color;

  const SettingsBackIcon({
    super.key,
    this.size = 28,
    this.color,
  });

  @override
  State<SettingsBackIcon> createState() => _SettingsBackIconState();
}

class _SettingsBackIconState extends State<SettingsBackIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: kSettingsBackDuration,
  )..forward();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.of(context, kSettingsBackDuration) == Duration.zero) {
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).primaryColor;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t =
              Curves.easeOutCubic.transform(_controller.value).clamp(0.0, 1.0);
          return CustomPaint(
            painter: _SettingsBackPainter(progress: t, color: color),
          );
        },
      ),
    );
  }
}

class _SettingsBackPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _SettingsBackPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final s = min(size.width, size.height);
    final cx = size.width / 2;
    final cy = size.height / 2;

    // Gear fades and shrinks during the first part of the morph.
    final gearT = (progress / 0.55).clamp(0.0, 1.0);
    final gearAlpha = (1.0 - gearT).clamp(0.0, 1.0);
    if (gearAlpha > 0) {
      final gearPaint = Paint()
        ..color = color.withValues(alpha: gearAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.085
        ..strokeCap = StrokeCap.round;
      final gearScale = (1.0 - 0.28 * gearT) * s;
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(gearT * pi / 4);
      // Ring.
      canvas.drawCircle(Offset.zero, gearScale * 0.27, gearPaint);
      // Eight teeth.
      for (var i = 0; i < 8; i++) {
        final a = i * pi / 4;
        final inner = Offset(cos(a), sin(a)) * (gearScale * 0.34);
        final outer = Offset(cos(a), sin(a)) * (gearScale * 0.43);
        canvas.drawLine(inner, outer, gearPaint);
      }
      canvas.restore();
    }

    // Back arrow draws out of the gear's center.
    final arrowT = ((progress - 0.2) / 0.8).clamp(0.0, 1.0);
    if (arrowT > 0) {
      final arrowPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.095
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final tipX = cx - s * 0.21;
      final shaft = Path()
        ..moveTo(cx + s * 0.25, cy)
        ..lineTo(tipX, cy);
      final wingTop = Offset(cx - s * 0.01, cy - s * 0.2);
      final wingBottom = Offset(cx - s * 0.01, cy + s * 0.2);
      final chevron = Path()
        ..moveTo(wingTop.dx, wingTop.dy)
        ..lineTo(tipX, cy)
        ..lineTo(wingBottom.dx, wingBottom.dy);

      canvas.drawPath(_trim(shaft, arrowT), arrowPaint);
      canvas.drawPath(_trim(chevron, arrowT), arrowPaint);
    }
  }

  Path _trim(Path path, double t) {
    if (t >= 1) return path;
    final out = Path();
    for (final metric in path.computeMetrics()) {
      out.addPath(metric.extractPath(0, metric.length * t), Offset.zero);
    }
    return out;
  }

  @override
  bool shouldRepaint(covariant _SettingsBackPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
