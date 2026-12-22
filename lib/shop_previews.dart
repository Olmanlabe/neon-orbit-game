import 'dart:math';
import 'package:flutter/material.dart';
import 'skins_missions.dart';
import 'themes.dart';

class CosmeticPreviewBox extends StatefulWidget {
  final GameTheme theme;
  final OrbSkinType? orb;
  final TrailStyleType? trail;
  final NodeStyleType? node;
  final ImpactStyleType? impact;

  const CosmeticPreviewBox({
    super.key,
    required this.theme,
    this.orb,
    this.trail,
    this.node,
    this.impact,
  });

  @override
  State<CosmeticPreviewBox> createState() => _CosmeticPreviewBoxState();
}

class _CosmeticPreviewBoxState extends State<CosmeticPreviewBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: widget.theme.bgBottom.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: widget.theme.accent.withValues(alpha: 0.45),
          width: 1.0,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            return CustomPaint(
              painter: _CosmeticPreviewPainter(
                theme: widget.theme,
                t: _ctrl.value,
                orb: widget.orb,
                trail: widget.trail,
                node: widget.node,
                impact: widget.impact,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CosmeticPreviewPainter extends CustomPainter {
  final GameTheme theme;
  final double t;
  final OrbSkinType? orb;
  final TrailStyleType? trail;
  final NodeStyleType? node;
  final ImpactStyleType? impact;

  _CosmeticPreviewPainter({
    required this.theme,
    required this.t,
    this.orb,
    this.trail,
    this.node,
    this.impact,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final angle = t * 2 * pi;

    if (orb != null) {
      _paintOrb(canvas, cx, cy, 10.5, angle, orb!);
    } else if (trail != null) {
      _paintTrail(canvas, size, angle, trail!);
    } else if (node != null) {
      _paintNode(canvas, cx, cy, 13.5, angle, node!);
    } else if (impact != null) {
      _paintImpact(canvas, cx, cy, size.width * 0.42, t, impact!);
    }
  }

  Path _poly(double cx, double cy, double r, int sides, double rot) {
    final p = Path();
    for (int i = 0; i < sides; i++) {
      final a = rot + i * 2 * pi / sides;
      final x = cx + cos(a) * r;
      final y = cy + sin(a) * r;
      if (i == 0) {
        p.moveTo(x, y);
      } else {
        p.lineTo(x, y);
      }
    }
    p.close();
    return p;
  }

  void _paintOrb(
      Canvas canvas, double sx, double sy, double r, double ang, OrbSkinType s) {
    final col = theme.primary;
    canvas.drawCircle(
      Offset(sx, sy),
      r * 1.45,
      Paint()
        ..color = col.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    switch (s) {
      case OrbSkinType.diamond:
        final p = Path()
          ..moveTo(sx, sy - r * 1.2)
          ..lineTo(sx + r * 0.95, sy)
          ..lineTo(sx, sy + r * 1.2)
          ..lineTo(sx - r * 0.95, sy)
          ..close();
        canvas.drawPath(p, Paint()..color = col);
        canvas.drawCircle(Offset(sx - 2, sy - 2), r * 0.32,
            Paint()..color = Colors.white);
        break;
      case OrbSkinType.star:
        final p = Path();
        for (int i = 0; i < 8; i++) {
          final rad = i.isEven ? r * 1.25 : r * 0.52;
          final a = i * pi / 4 + ang;
          if (i == 0) {
            p.moveTo(sx + cos(a) * rad, sy + sin(a) * rad);
          } else {
            p.lineTo(sx + cos(a) * rad, sy + sin(a) * rad);
          }
        }
        p.close();
        canvas.drawPath(p, Paint()..color = col);
        canvas.drawCircle(Offset(sx, sy), r * 0.38, Paint()..color = Colors.white);
        break;
      case OrbSkinType.nova:
        canvas.drawCircle(Offset(sx, sy), r * 1.05, Paint()..color = theme.nodeBody);
        canvas.drawCircle(Offset(sx, sy), r * 0.78, Paint()..color = col);
        canvas.drawCircle(Offset(sx - 2, sy - 2), r * 0.34,
            Paint()..color = Colors.white);
        break;
      case OrbSkinType.saturn:
        canvas.drawCircle(Offset(sx, sy), r * 0.82, Paint()..color = col);
        canvas.save();
        canvas.translate(sx, sy);
        canvas.rotate(-0.45);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: r * 2.8, height: r * 0.85),
          Paint()
            ..color = theme.gold
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
        canvas.restore();
        break;
      case OrbSkinType.hexagon:
        final hex = _poly(sx, sy, r * 1.08, 6, ang);
        canvas.drawPath(hex, Paint()..color = theme.nodeBody);
        canvas.drawPath(
          hex,
          Paint()
            ..color = col
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
        canvas.drawCircle(Offset(sx, sy), r * 0.4, Paint()..color = theme.gold);
        break;
      case OrbSkinType.atomic:
        canvas.drawCircle(Offset(sx, sy), r * 0.56, Paint()..color = col);
        final ep = Paint()
          ..color = theme.gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4;
        for (final tilt in [0.6, -0.6]) {
          canvas.save();
          canvas.translate(sx, sy);
          canvas.rotate(tilt + ang);
          canvas.drawOval(
            Rect.fromCenter(center: Offset.zero, width: r * 2.4, height: r * 0.9),
            ep,
          );
          canvas.restore();
        }
        break;
      case OrbSkinType.solarCrown:
        final rp = Paint()
          ..color = theme.gold
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round;
        for (int i = 0; i < 12; i++) {
          final a = i * 2 * pi / 12 + ang * 0.5;
          canvas.drawLine(
            Offset(sx + cos(a) * r * 0.8, sy + sin(a) * r * 0.8),
            Offset(sx + cos(a) * r * 1.38, sy + sin(a) * r * 1.38),
            rp,
          );
        }
        canvas.drawCircle(Offset(sx, sy), r * 0.82, Paint()..color = col);
        canvas.drawCircle(Offset(sx, sy), r * 0.42, Paint()..color = Colors.white);
        break;
      case OrbSkinType.classic:
        canvas.drawCircle(
          Offset(sx, sy),
          r,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.35, -0.35),
              colors: [Colors.white, col],
            ).createShader(Rect.fromCircle(center: Offset(sx, sy), radius: r)),
        );
        break;
    }
  }

  void _paintTrail(Canvas canvas, Size size, double ang, TrailStyleType s) {
    final pts = <Offset>[];
    for (int i = 0; i <= 10; i++) {
      final f = i / 10.0;
      final x = 7 + f * (size.width - 14);
      final y = size.height - 9 - f * (size.height - 18) + sin(f * pi) * 5;
      pts.add(Offset(x, y));
    }

    for (int i = 1; i < pts.length; i++) {
      final f = i / (pts.length - 1);
      final p0 = pts[i - 1];
      final p1 = pts[i];
      final w = 6.5 * f;
      switch (s) {
        case TrailStyleType.pixel:
          canvas.drawRect(
            Rect.fromCenter(center: p1, width: w, height: w),
            Paint()..color = theme.primary.withValues(alpha: f),
          );
          break;
        case TrailStyleType.lightning:
          final j = (i.isEven ? 3.5 : -3.5) * f;
          canvas.drawLine(
            p0,
            Offset(p1.dx, p1.dy + j),
            Paint()
              ..color = (i.isEven ? theme.primary : theme.gold)
              ..strokeWidth = 2.0,
          );
          break;
        case TrailStyleType.rainbow:
          final rc = HSVColor.fromAHSV(1, (i * 32 + ang * 40) % 360, 0.85, 0.95)
              .toColor();
          canvas.drawLine(
            p0,
            p1,
            Paint()
              ..color = rc
              ..strokeWidth = w
              ..strokeCap = StrokeCap.round,
          );
          break;
        case TrailStyleType.stardust:
          if (i % 2 == 0) {
            final sr = 2.0 + f * 3.0;
            final sp = Paint()
              ..color = i % 4 == 0 ? theme.gold : theme.primary
              ..strokeWidth = 1.4;
            canvas.drawLine(Offset(p1.dx - sr, p1.dy), Offset(p1.dx + sr, p1.dy), sp);
            canvas.drawLine(Offset(p1.dx, p1.dy - sr), Offset(p1.dx, p1.dy + sr), sp);
          }
          break;
        case TrailStyleType.flame:
          canvas.drawCircle(
            p1,
            w * 0.58,
            Paint()..color = Color.lerp(theme.danger, theme.gold, f)!,
          );
          break;
        case TrailStyleType.helix:
          final wave = sin(i * 1.1 + ang * 2) * 5.0 * f;
          canvas.drawCircle(
            Offset(p1.dx, p1.dy + wave),
            2.2,
            Paint()..color = theme.primary,
          );
          canvas.drawCircle(
            Offset(p1.dx, p1.dy - wave),
            2.2,
            Paint()..color = theme.gold,
          );
          break;
        case TrailStyleType.prismRibbon:
          final pc = HSVColor.fromAHSV(1, (i * 25 + ang * 50) % 360, 0.65, 1.0)
              .toColor();
          canvas.drawLine(
            p0,
            p1,
            Paint()
              ..color = pc.withValues(alpha: 0.7)
              ..strokeWidth = w * 1.1
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawLine(
            p0,
            p1,
            Paint()
              ..color = Colors.white
              ..strokeWidth = w * 0.3
              ..strokeCap = StrokeCap.round,
          );
          break;
        case TrailStyleType.classic:
          canvas.drawLine(
            p0,
            p1,
            Paint()
              ..color = Color.lerp(theme.ink, theme.accent, f)!.withValues(alpha: 0.75)
              ..strokeWidth = w
              ..strokeCap = StrokeCap.round,
          );
          break;
      }
    }
    canvas.drawCircle(pts.last, 3.8, Paint()..color = theme.primary);
  }

  void _paintNode(
      Canvas canvas, double sx, double sy, double r, double ang, NodeStyleType s) {
    final center = Offset(sx, sy);
    final body = Paint()..color = theme.nodeBody;
    final bezel = Paint()
      ..color = theme.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    if (s == NodeStyleType.hexSeal) {
      final h = _poly(sx, sy, r, 6, pi / 6);
      canvas.drawPath(h, body);
      canvas.drawPath(h, bezel);
    } else {
      canvas.drawCircle(center, r, body);
      canvas.drawCircle(center, r, bezel);
    }

    switch (s) {
      case NodeStyleType.watchwork:
        final tp = Paint()
          ..color = theme.accent.withValues(alpha: 0.7)
          ..strokeWidth = 1.0;
        for (int i = 0; i < 12; i++) {
          final a = i * 2 * pi / 12;
          canvas.drawLine(
            Offset(sx + cos(a) * r * 0.68, sy + sin(a) * r * 0.68),
            Offset(sx + cos(a) * r * 0.88, sy + sin(a) * r * 0.88),
            tp,
          );
        }
        break;
      case NodeStyleType.compass:
        final cp = Paint()..color = theme.accent;
        for (int i = 0; i < 4; i++) {
          final a = i * pi / 2;
          final p = Path()
            ..moveTo(sx + cos(a) * r * 0.9, sy + sin(a) * r * 0.9)
            ..lineTo(sx + cos(a + 0.3) * r * 0.35, sy + sin(a + 0.3) * r * 0.35)
            ..lineTo(sx + cos(a - 0.3) * r * 0.35, sy + sin(a - 0.3) * r * 0.35)
            ..close();
          canvas.drawPath(p, cp);
        }
        break;
      case NodeStyleType.clockGear:
        final gp = Paint()
          ..color = theme.accent
          ..strokeWidth = 2.4;
        for (int i = 0; i < 10; i++) {
          final a = ang * 0.5 + i * 2 * pi / 10;
          canvas.drawLine(
            Offset(sx + cos(a) * (r - 1), sy + sin(a) * (r - 1)),
            Offset(sx + cos(a) * (r + 3.2), sy + sin(a) * (r + 3.2)),
            gp,
          );
        }
        break;
      case NodeStyleType.mandala:
        final mp = Paint()
          ..color = theme.accent.withValues(alpha: 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0;
        for (int i = 0; i < 6; i++) {
          final a = i * pi / 3 + ang * 0.2;
          canvas.save();
          canvas.translate(sx + cos(a) * r * 0.45, sy + sin(a) * r * 0.45);
          canvas.rotate(a);
          canvas.drawOval(
            Rect.fromCenter(center: Offset.zero, width: r * 0.6, height: r * 0.28),
            mp,
          );
          canvas.restore();
        }
        break;
      case NodeStyleType.astrolabe:
        final ap = Paint()
          ..color = theme.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2;
        canvas.drawArc(Rect.fromCircle(center: center, radius: r * 0.78), ang, 4.0, false, ap);
        canvas.drawArc(Rect.fromCircle(center: center, radius: r * 0.55), -ang, 3.6, false, ap);
        break;
      case NodeStyleType.hexSeal:
        break;
    }
    canvas.drawCircle(center, 3.2, Paint()..color = theme.accent);
  }

  void _paintImpact(
      Canvas canvas, double sx, double sy, double maxR, double phase, ImpactStyleType s) {
    final r = 4.0 + phase * (maxR - 4.0);
    final alpha = (1.0 - phase).clamp(0.15, 1.0);
    final p = Paint()
      ..color = theme.primary.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    switch (s) {
      case ImpactStyleType.hexPulse:
        canvas.drawPath(_poly(sx, sy, r, 6, phase * 1.5), p);
        break;
      case ImpactStyleType.starburst:
        final path = Path();
        for (int i = 0; i < 16; i++) {
          final rad = i.isEven ? r : r * 0.7;
          final a = i * pi / 8;
          if (i == 0) {
            path.moveTo(sx + cos(a) * rad, sy + sin(a) * rad);
          } else {
            path.lineTo(sx + cos(a) * rad, sy + sin(a) * rad);
          }
        }
        path.close();
        canvas.drawPath(path, p);
        break;
      case ImpactStyleType.doubleResonance:
        canvas.drawCircle(Offset(sx, sy), r, p);
        canvas.drawCircle(
          Offset(sx, sy),
          r * 0.68,
          Paint()
            ..color = theme.gold.withValues(alpha: alpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.3,
        );
        break;
      case ImpactStyleType.supernovaRays:
        canvas.drawCircle(Offset(sx, sy), r * 0.85, p);
        for (int i = 0; i < 8; i++) {
          final a = i * pi / 4;
          canvas.drawLine(
            Offset(sx + cos(a) * r * 0.6, sy + sin(a) * r * 0.6),
            Offset(sx + cos(a) * r * 1.05, sy + sin(a) * r * 1.05),
            Paint()
              ..color = theme.gold.withValues(alpha: alpha)
              ..strokeWidth = 1.4,
          );
        }
        break;
      case ImpactStyleType.classicRing:
        canvas.drawCircle(Offset(sx, sy), r, p);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _CosmeticPreviewPainter oldDelegate) => true;
}
