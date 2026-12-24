import 'dart:math';
import 'package:flutter/material.dart';
import 'skins_missions.dart';
import 'themes.dart';

/// Shared live animated diorama preview for Themes in the Shop.
/// Shows the theme's full gradient atmosphere, animated ambiance particles,
/// orbital track, miniature node disc, and an actively orbiting glowing orb with comet trail.
class ThemeScenePreview extends StatelessWidget {
  final GameTheme pal;
  final Animation<double> anim;
  final double size;
  final int tierIndex;

  const ThemeScenePreview({
    super.key,
    required this.pal,
    required this.anim,
    this.size = 84,
    this.tierIndex = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: pal.primary.withValues(
              alpha: tierIndex >= 6 ? 0.24 : 0.10,
            ),
            blurRadius: tierIndex >= 6 ? 14 : 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _ThemeScenePainter(
              pal: pal,
              anim: anim,
              tierIndex: tierIndex,
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeScenePainter extends CustomPainter {
  final GameTheme pal;
  final Animation<double> anim;
  final int tierIndex;

  _ThemeScenePainter({
    required this.pal,
    required this.anim,
    required this.tierIndex,
  }) : super(repaint: anim);

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value;
    final rect = Offset.zero & size;
    final cx = size.width / 2;
    final cy = size.height / 2;
    final center = Offset(cx, cy);
    final ang = t * 2 * pi;

    // 1. Rich background gradient
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [pal.bgTop, pal.bgBottom],
        ).createShader(rect),
    );

    // 2. Ambient radial glow for mid/high-tier themes
    canvas.drawCircle(
      center,
      size.width * 0.48,
      Paint()
        ..shader = RadialGradient(
          colors: [
            pal.primary.withValues(alpha: tierIndex >= 5 ? 0.22 : 0.10),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: size.width * 0.48)),
    );

    // 3. Animated atmosphere particles matching ThemeAtmosphere
    final pCount = 5 + (tierIndex ~/ 2);
    for (int i = 0; i < pCount; i++) {
      final seed = i * 1.618;
      final px = ((seed * 47.0 + t * (i.isEven ? 14 : -10)) % size.width);
      final py = ((seed * 31.0 - t * (18 + (i % 3) * 8)) % size.height);
      final shimmer = 0.45 + 0.55 * sin(ang * 2 + i * 1.3);
      Color pc = pal.isLight ? pal.accent : Colors.white;
      if (pal.atmosphere == ThemeAtmosphere.aurora ||
          pal.atmosphere == ThemeAtmosphere.grid) {
        pc = pal.primary;
      } else if (pal.atmosphere == ThemeAtmosphere.royalGold) {
        pc = pal.gold;
      } else if (pal.atmosphere == ThemeAtmosphere.chronos) {
        pc = i.isEven ? pal.gold : pal.primary;
      } else if (pal.atmosphere == ThemeAtmosphere.prism) {
        pc = HSVColor.fromAHSV(1, (i * 55 + t * 360) % 360, 0.78, 1.0).toColor();
      } else if (pal.atmosphere == ThemeAtmosphere.petals) {
        pc = pal.primary.withValues(alpha: 0.75);
      }
      canvas.drawCircle(
        Offset(px < 0 ? px + size.width : px, py < 0 ? py + size.height : py),
        (1.2 + (i % 3) * 0.55),
        Paint()..color = pc.withValues(alpha: 0.55 * shimmer),
      );
    }

    if (pal.atmosphere == ThemeAtmosphere.chronos) {
      final astR = size.width * 0.42;
      canvas.drawCircle(
        center,
        astR,
        Paint()
          ..color = pal.gold.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: astR * 0.78),
        -t * 2 * pi,
        pi * 1.2,
        false,
        Paint()
          ..color = pal.primary.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..strokeCap = StrokeCap.round,
      );
    }

    // 4. Orbital track ring
    final orbitR = size.width * 0.31;
    canvas.drawCircle(
      center,
      orbitR,
      Paint()
        ..color = pal.ink.withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // 5. Miniature ceramic/obsidian node disc
    final nodeR = size.width * 0.16;
    canvas.drawCircle(
      center,
      nodeR,
      Paint()..color = pal.nodeBody,
    );
    canvas.drawCircle(
      center,
      nodeR,
      Paint()
        ..color = pal.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.drawCircle(center, nodeR * 0.34, Paint()..color = pal.gold);

    // 6. Actively orbiting orb with comet tail
    final orbAng = ang - pi / 4;
    for (int i = 1; i <= 10; i++) {
      final frac = 1.0 - i / 11.0;
      final a = orbAng - i * 0.12;
      final tx = cx + cos(a) * orbitR;
      final ty = cy + sin(a) * orbitR;
      canvas.drawCircle(
        Offset(tx, ty),
        3.4 * frac,
        Paint()
          ..color = Color.lerp(pal.gold, pal.primary, frac)!
              .withValues(alpha: 0.55 * frac),
      );
    }
    final ox = cx + cos(orbAng) * orbitR;
    final oy = cy + sin(orbAng) * orbitR;
    final orbPt = Offset(ox, oy);
    canvas.drawCircle(
      orbPt,
      10.5,
      Paint()
        ..shader = RadialGradient(
          colors: [
            pal.primary.withValues(alpha: 0.50),
            pal.primary.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: orbPt, radius: 10.5)),
    );
    canvas.drawCircle(orbPt, 4.8, Paint()..color = pal.primary);
    canvas.drawCircle(Offset(ox - 1, oy - 1), 2.0, Paint()..color = Colors.white);

    // 7. Subtle hairline inner frame
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(0.5), const Radius.circular(18)),
      Paint()
        ..color = (tierIndex >= 7 ? pal.gold : pal.ink).withValues(
          alpha: tierIndex >= 7 ? 0.36 : 0.10,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant _ThemeScenePainter oldDelegate) =>
      oldDelegate.pal.name != pal.name || oldDelegate.tierIndex != tierIndex;
}

/// Live animated preview box for Orbs, Trails, Nodes, and Impacts.
/// Uses an external shared [anim] controller when provided for smooth 60fps grid rendering.
class CosmeticPreviewBox extends StatefulWidget {
  final GameTheme theme;
  final Animation<double>? anim;
  final double size;
  final OrbSkinType? orb;
  final TrailStyleType? trail;
  final NodeStyleType? node;
  final ImpactStyleType? impact;

  const CosmeticPreviewBox({
    super.key,
    required this.theme,
    this.anim,
    this.size = 84,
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
  AnimationController? _fallbackCtrl;

  @override
  void initState() {
    super.initState();
    if (widget.anim == null) {
      _fallbackCtrl = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 4),
      )..repeat();
    }
  }

  @override
  void dispose() {
    _fallbackCtrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeAnim = widget.anim ?? _fallbackCtrl!;
    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            widget.theme.bgTop.withValues(alpha: 0.92),
            widget.theme.bgBottom,
          ],
        ),
        border: Border.all(
          color: widget.theme.ink.withValues(alpha: 0.08),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _CosmeticPreviewPainter(
              theme: widget.theme,
              anim: activeAnim,
              orb: widget.orb,
              trail: widget.trail,
              node: widget.node,
              impact: widget.impact,
            ),
          ),
        ),
      ),
    );
  }
}

class _CosmeticPreviewPainter extends CustomPainter {
  final GameTheme theme;
  final Animation<double> anim;
  final OrbSkinType? orb;
  final TrailStyleType? trail;
  final NodeStyleType? node;
  final ImpactStyleType? impact;

  _CosmeticPreviewPainter({
    required this.theme,
    required this.anim,
    this.orb,
    this.trail,
    this.node,
    this.impact,
  }) : super(repaint: anim);

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value;
    final cx = size.width / 2;
    final cy = size.height / 2;
    final angle = t * 2 * pi;

    if (orb != null) {
      _paintOrb(canvas, cx, cy, size.width * 0.21, angle, orb!);
    } else if (trail != null) {
      _paintTrail(canvas, size, angle, trail!);
    } else if (node != null) {
      _paintNode(canvas, cx, cy, size.width * 0.30, angle, node!);
    } else if (impact != null) {
      _paintImpact(canvas, cx, cy, size.width * 0.43, t, impact!);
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
    Canvas canvas,
    double sx,
    double sy,
    double r,
    double ang,
    OrbSkinType s,
  ) {
    final col = theme.primary;
    final center = Offset(sx, sy);
    final pulse = 0.5 + 0.5 * sin(ang * 2);

    // Ambient halo scales with tier richness (zero-blur-pass radial shader)
    final haloMult = s == OrbSkinType.solarCrown || s == OrbSkinType.atomic
        ? 2.25
        : 1.85;
    final haloCol = s == OrbSkinType.solarCrown ? theme.gold : col;
    final haloA = 0.34 + 0.14 * pulse;
    canvas.drawCircle(
      center,
      r * haloMult,
      Paint()
        ..shader = RadialGradient(
          colors: [
            haloCol.withValues(alpha: haloA),
            haloCol.withValues(alpha: haloA * 0.35),
            haloCol.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: r * haloMult)),
    );

    switch (s) {
      case OrbSkinType.classic:
        canvas.drawCircle(
          center,
          r,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.35, -0.35),
              colors: [Colors.white, Color.lerp(col, Colors.white, 0.22)!, col],
            ).createShader(Rect.fromCircle(center: center, radius: r)),
        );
        break;

      case OrbSkinType.star:
        // Rotating dual-layered bevelled 8-point star
        final outer = Path();
        for (int i = 0; i < 16; i++) {
          final rad = i.isEven ? r * 1.32 : r * 0.56;
          final a = i * pi / 8 + ang;
          final pt = Offset(sx + cos(a) * rad, sy + sin(a) * rad);
          if (i == 0) {
            outer.moveTo(pt.dx, pt.dy);
          } else {
            outer.lineTo(pt.dx, pt.dy);
          }
        }
        outer.close();
        canvas.drawPath(
          outer,
          Paint()
            ..shader = RadialGradient(
              colors: [Colors.white, col, theme.accent],
            ).createShader(Rect.fromCircle(center: center, radius: r * 1.3)),
        );
        canvas.drawCircle(
          center,
          r * (0.36 + 0.08 * pulse),
          Paint()..color = Colors.white,
        );
        break;

      case OrbSkinType.diamond:
        // Faceted rotating crystal prism with sparkling glints
        canvas.save();
        canvas.translate(sx, sy);
        canvas.rotate(sin(ang) * 0.22);
        final top = Offset(0, -r * 1.32);
        final right = Offset(r * 1.02, 0);
        final bottom = Offset(0, r * 1.32);
        final left = Offset(-r * 1.02, 0);
        canvas.drawPath(
          Path()..moveTo(top.dx, top.dy)..lineTo(right.dx, right.dy)..lineTo(0, 0)..close(),
          Paint()..color = Color.lerp(col, Colors.white, 0.45)!,
        );
        canvas.drawPath(
          Path()..moveTo(top.dx, top.dy)..lineTo(left.dx, left.dy)..lineTo(0, 0)..close(),
          Paint()..color = Colors.white.withValues(alpha: 0.92),
        );
        canvas.drawPath(
          Path()..moveTo(bottom.dx, bottom.dy)..lineTo(right.dx, right.dy)..lineTo(0, 0)..close(),
          Paint()..color = Color.lerp(col, theme.nodeBody, 0.28)!,
        );
        canvas.drawPath(
          Path()..moveTo(bottom.dx, bottom.dy)..lineTo(left.dx, left.dy)..lineTo(0, 0)..close(),
          Paint()..color = col,
        );
        canvas.drawPath(
          Path()
            ..moveTo(top.dx, top.dy)
            ..lineTo(right.dx, right.dy)
            ..lineTo(bottom.dx, bottom.dy)
            ..lineTo(left.dx, left.dy)
            ..close(),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.75)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1,
        );
        canvas.restore();
        // Orbiting prism glint
        final gx = sx + cos(ang * 2) * r * 1.15;
        final gy = sy + sin(ang * 2) * r * 1.15;
        canvas.drawCircle(Offset(gx, gy), 2.1, Paint()..color = Colors.white);
        break;

      case OrbSkinType.nova:
        // Pulsing obsidian-rimmed plasma core with rotating flare arcs
        final flareR = r * (1.28 + 0.12 * pulse);
        final flarePaint = Paint()
          ..color = theme.gold.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: flareR),
          ang * 1.5,
          1.35,
          false,
          flarePaint,
        );
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: flareR),
          ang * 1.5 + pi,
          1.35,
          false,
          flarePaint,
        );
        canvas.drawCircle(center, r * 1.06, Paint()..color = theme.nodeBody);
        canvas.drawCircle(
          center,
          r * (0.76 + 0.08 * pulse),
          Paint()
            ..shader = RadialGradient(
              colors: [Colors.white, col, theme.danger],
            ).createShader(Rect.fromCircle(center: center, radius: r * 0.85)),
        );
        break;

      case OrbSkinType.saturn:
        // 3D-layered ringed planet with back ring, shaded sphere, front ring & orbiting moon
        final tilt = -0.42 + sin(ang) * 0.08;
        final ringRect = Rect.fromCenter(
          center: Offset.zero,
          width: r * 3.1,
          height: r * 0.95,
        );
        // Back half of golden ring
        canvas.save();
        canvas.translate(sx, sy);
        canvas.rotate(tilt);
        canvas.drawArc(
          ringRect,
          pi,
          pi,
          false,
          Paint()
            ..color = theme.gold.withValues(alpha: 0.72)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6,
        );
        canvas.restore();
        // Shaded planet body
        canvas.drawCircle(
          center,
          r * 0.86,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.35, -0.35),
              colors: [Colors.white, col, Color.lerp(col, theme.nodeBody, 0.35)!],
            ).createShader(Rect.fromCircle(center: center, radius: r * 0.86)),
        );
        // Front half of golden ring + orbiting moon
        canvas.save();
        canvas.translate(sx, sy);
        canvas.rotate(tilt);
        canvas.drawArc(
          ringRect,
          0,
          pi,
          false,
          Paint()
            ..color = theme.gold
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.8,
        );
        final mx = cos(ang * 2) * r * 1.55;
        final my = sin(ang * 2) * r * 0.47;
        canvas.drawCircle(Offset(mx, my), 2.8, Paint()..color = Colors.white);
        canvas.restore();
        break;

      case OrbSkinType.hexagon:
        // Counter-rotating twin geometric hex seals with pulsing core
        final outerHex = _poly(sx, sy, r * 1.24, 6, ang);
        final innerHex = _poly(sx, sy, r * 0.88, 6, -ang * 1.4);
        canvas.drawPath(outerHex, Paint()..color = theme.nodeBody);
        canvas.drawPath(
          outerHex,
          Paint()
            ..color = col
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
        canvas.drawPath(
          innerHex,
          Paint()
            ..color = theme.gold.withValues(alpha: 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
        canvas.drawCircle(
          center,
          r * (0.36 + 0.08 * pulse),
          Paint()..color = Colors.white,
        );
        break;

      case OrbSkinType.atomic:
        // 3 tilted 3D electron orbits with animated glowing electrons zipping along paths
        final orbitRect = Rect.fromCenter(
          center: Offset.zero,
          width: r * 2.9,
          height: r * 1.02,
        );
        final ep = Paint()
          ..color = theme.gold.withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.25;
        for (int k = 0; k < 3; k++) {
          final tilt = k * (pi / 3) + ang * 0.35;
          canvas.save();
          canvas.translate(sx, sy);
          canvas.rotate(tilt);
          canvas.drawOval(orbitRect, ep);
          final eAng = ang * 3.0 + k * 2.1;
          final ex = cos(eAng) * r * 1.45;
          final ey = sin(eAng) * r * 0.51;
          canvas.drawCircle(
            Offset(ex, ey),
            4.5,
            Paint()
              ..color = col.withValues(alpha: 0.5),
          );
          canvas.drawCircle(Offset(ex, ey), 2.4, Paint()..color = Colors.white);
          canvas.restore();
        }
        canvas.drawCircle(
          center,
          r * (0.58 + 0.06 * pulse),
          Paint()
            ..shader = RadialGradient(
              colors: [Colors.white, col],
            ).createShader(Rect.fromCircle(center: center, radius: r * 0.65)),
        );
        break;

      case OrbSkinType.solarCrown:
        // Top-tier legendary animated royal sun-core with counter-rotating astrolabe halo,
        // 12 breathing golden rays, and 3 orbiting royal spark satellites
        canvas.drawCircle(
          center,
          r * 1.56,
          Paint()
            ..color = theme.gold.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0,
        );
        for (int i = 0; i < 12; i++) {
          final a = i * (2 * pi / 12) + ang;
          final wave = 0.85 + 0.25 * sin(ang * 3 + i * 1.1);
          final outerLen = (i.isEven ? 1.55 : 1.22) * wave;
          canvas.drawLine(
            Offset(sx + cos(a) * r * 0.78, sy + sin(a) * r * 0.78),
            Offset(sx + cos(a) * r * outerLen, sy + sin(a) * r * outerLen),
            Paint()
              ..color = i.isEven ? theme.gold : col
              ..strokeWidth = i.isEven ? 2.1 : 1.3
              ..strokeCap = StrokeCap.round,
          );
        }
        // Counter-rotating royal crown arcs
        final crownPaint = Paint()
          ..color = theme.gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.7
          ..strokeCap = StrokeCap.round;
        for (int k = 0; k < 3; k++) {
          final a = -ang * 1.5 + k * (2 * pi / 3);
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: r * 1.58),
            a,
            0.95,
            false,
            crownPaint,
          );
          final satX = sx + cos(a) * r * 1.58;
          final satY = sy + sin(a) * r * 1.58;
          canvas.drawCircle(Offset(satX, satY), 2.3, Paint()..color = Colors.white);
        }
        // Radiant core
        canvas.drawCircle(
          center,
          r * 0.86,
          Paint()
            ..shader = RadialGradient(
              colors: [Colors.white, theme.gold, col],
            ).createShader(Rect.fromCircle(center: center, radius: r * 0.86)),
        );
        canvas.drawCircle(
          center,
          r * (0.42 + 0.06 * pulse),
          Paint()..color = Colors.white,
        );
        break;

      case OrbSkinType.blackHole:
        // Gargantua-inspired tilted golden accretion disk + pitch-black singularity
        canvas.drawCircle(
          center,
          r * 1.95,
          Paint()
            ..shader = RadialGradient(
              colors: [
                const Color(0xFF8B5CF6).withValues(alpha: 0.42),
                Colors.transparent,
              ],
            ).createShader(Rect.fromCircle(center: center, radius: r * 1.95)),
        );
        canvas.save();
        canvas.translate(sx, sy);
        canvas.rotate(-0.34 + sin(ang) * 0.08);
        canvas.drawArc(
          Rect.fromCenter(center: Offset.zero, width: r * 3.4, height: r * 1.15),
          pi,
          pi,
          false,
          Paint()
            ..color = const Color(0xFFF59E0B)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6,
        );
        canvas.restore();
        canvas.drawCircle(center, r * 0.92, Paint()..color = const Color(0xFF05040A));
        canvas.drawCircle(
          center,
          r * (0.96 + 0.04 * pulse),
          Paint()
            ..color = theme.gold
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.9,
        );
        canvas.drawCircle(
          center,
          r * 0.84,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.9,
        );
        canvas.save();
        canvas.translate(sx, sy);
        canvas.rotate(-0.34 + sin(ang) * 0.08);
        canvas.drawArc(
          Rect.fromCenter(center: Offset.zero, width: r * 3.4, height: r * 1.15),
          0,
          pi,
          false,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.94)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.1
            ..strokeCap = StrokeCap.round,
        );
        canvas.restore();
        for (int i = 0; i < 3; i++) {
          final a = ang * 1.8 + i * (2 * pi / 3);
          canvas.drawCircle(
            Offset(sx + cos(a) * r * 1.48, sy + sin(a) * r * 1.48),
            1.7,
            Paint()..color = i == 0 ? Colors.white : theme.gold,
          );
        }
        break;

      case OrbSkinType.chronosCore:
        canvas.drawCircle(
          center,
          r * 2.1,
          Paint()
            ..shader = RadialGradient(
              colors: [
                const Color(0xFF00F0FF).withValues(alpha: 0.36),
                Colors.transparent,
              ],
            ).createShader(Rect.fromCircle(center: center, radius: r * 2.1)),
        );
        canvas.save();
        canvas.translate(sx, sy);
        canvas.rotate(ang * 1.4);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: r * 3.3, height: r * 1.25),
          Paint()
            ..color = theme.gold
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.9,
        );
        canvas.restore();
        canvas.save();
        canvas.translate(sx, sy);
        canvas.rotate(-ang * 1.1 + pi / 3);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: r * 3.1, height: r * 1.15),
          Paint()
            ..color = const Color(0xFF00F0FF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
        canvas.restore();
        canvas.drawCircle(
          center,
          r * 0.94,
          Paint()
            ..shader = RadialGradient(
              colors: [
                Colors.white,
                const Color(0xFF00F0FF),
                theme.gold,
                const Color(0xFF1E1B4B),
              ],
            ).createShader(Rect.fromCircle(center: center, radius: r * 0.94)),
        );
        final fl = r * (0.72 + 0.16 * pulse);
        final fp = Paint()
          ..color = Colors.white
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(Offset(sx - fl, sy), Offset(sx + fl, sy), fp);
        canvas.drawLine(Offset(sx, sy - fl), Offset(sx, sy + fl), fp);
        for (int i = 0; i < 4; i++) {
          final a = ang * 1.8 + i * (pi / 2);
          canvas.drawCircle(
            Offset(sx + cos(a) * r * 1.62, sy + sin(a) * r * 1.62),
            i.isEven ? 2.1 : 1.5,
            Paint()..color = i.isEven ? Colors.white : theme.gold,
          );
        }
        break;
    }
  }

  void _paintTrail(Canvas canvas, Size size, double ang, TrailStyleType s) {
    final pts = <Offset>[];
    for (int i = 0; i <= 14; i++) {
      final f = i / 14.0;
      final x = 10 + f * (size.width - 20);
      final y = size.height - 13 - f * (size.height - 26) +
          sin(f * pi * 1.2 + ang) * 4.5;
      pts.add(Offset(x, y));
    }

    for (int i = 1; i < pts.length; i++) {
      final f = i / (pts.length - 1);
      final p0 = pts[i - 1];
      final p1 = pts[i];
      final w = 7.5 * f;
      switch (s) {
        case TrailStyleType.classic:
          canvas.drawLine(
            p0,
            p1,
            Paint()
              ..color = Color.lerp(theme.ink, theme.accent, f)!
                  .withValues(alpha: 0.78 * f)
              ..strokeWidth = w
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawLine(
            p0,
            p1,
            Paint()
              ..color = Colors.white.withValues(alpha: 0.45 * f)
              ..strokeWidth = w * 0.3
              ..strokeCap = StrokeCap.round,
          );
          break;

        case TrailStyleType.lightning:
          final j = sin(i * 4.7 + ang * 6) * 5.2 * f;
          final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2 + j);
          canvas.drawLine(
            p0,
            mid,
            Paint()
              ..color = theme.primary.withValues(alpha: 0.45 * f)
              ..strokeWidth = 5.5 * f,
          );
          canvas.drawLine(
            p0,
            mid,
            Paint()
              ..color = i.isEven ? Colors.white : theme.gold
              ..strokeWidth = 2.0,
          );
          break;

        case TrailStyleType.pixel:
          final pulse = 0.75 + 0.25 * sin(ang * 3 + i);
          canvas.drawRect(
            Rect.fromCenter(center: p1, width: w * 1.15, height: w * 1.15),
            Paint()
              ..color = Color.lerp(theme.accent, theme.primary, f)!
                  .withValues(alpha: f * pulse),
          );
          if (i % 2 == 0) {
            canvas.drawRect(
              Rect.fromCenter(
                center: Offset(p1.dx - 4, p1.dy + 5),
                width: 2.8,
                height: 2.8,
              ),
              Paint()..color = theme.gold.withValues(alpha: f * 0.7),
            );
          }
          break;

        case TrailStyleType.rainbow:
          final rc = HSVColor.fromAHSV(
            1,
            (i * 26 + ang * 70) % 360,
            0.85,
            0.98,
          ).toColor();
          canvas.drawLine(
            p0,
            p1,
            Paint()
              ..color = rc.withValues(alpha: 0.85)
              ..strokeWidth = w * 1.1
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawLine(
            p0,
            p1,
            Paint()
              ..color = Colors.white.withValues(alpha: 0.6 * f)
              ..strokeWidth = w * 0.28
              ..strokeCap = StrokeCap.round,
          );
          break;

        case TrailStyleType.stardust:
          // Nebula mist + twinkling 4-point diamond stars
          canvas.drawLine(
            p0,
            p1,
            Paint()
              ..color = theme.primary.withValues(alpha: 0.22 * f)
              ..strokeWidth = w * 1.2
              ..strokeCap = StrokeCap.round,
          );
          if (i % 2 == 0) {
            final tw = 0.65 + 0.45 * sin(ang * 4 + i * 1.7);
            final sr = (2.4 + f * 3.8) * tw;
            final sp = Paint()
              ..color = i % 4 == 0 ? theme.gold : Colors.white
              ..strokeWidth = 1.4
              ..strokeCap = StrokeCap.round;
            canvas.drawLine(Offset(p1.dx - sr, p1.dy), Offset(p1.dx + sr, p1.dy), sp);
            canvas.drawLine(Offset(p1.dx, p1.dy - sr), Offset(p1.dx, p1.dy + sr), sp);
          }
          break;

        case TrailStyleType.flame:
          final flick = sin(ang * 5 + i * 1.4) * 3.2 * (1 - f * 0.4);
          final fc = Color.lerp(theme.danger, theme.gold, f)!;
          canvas.drawCircle(
            Offset(p1.dx, p1.dy + flick),
            w * 0.85,
            Paint()
              ..color = theme.danger.withValues(alpha: 0.35 * f),
          );
          canvas.drawCircle(
            Offset(p1.dx, p1.dy + flick * 0.6),
            w * 0.56,
            Paint()..color = fc.withValues(alpha: 0.9),
          );
          canvas.drawCircle(
            p1,
            w * 0.24,
            Paint()..color = Colors.white.withValues(alpha: 0.85 * f),
          );
          break;

        case TrailStyleType.helix:
          final wave = sin(i * 0.85 + ang * 3) * 7.0 * f;
          final aPt = Offset(p1.dx, p1.dy + wave);
          final bPt = Offset(p1.dx, p1.dy - wave);
          // Energy rung connecting strands
          if (i % 2 == 0) {
            canvas.drawLine(
              aPt,
              bPt,
              Paint()
                ..color = Colors.white.withValues(alpha: 0.38 * f)
                ..strokeWidth = 1.0,
            );
          }
          canvas.drawCircle(aPt, 2.7 * f + 0.8, Paint()..color = theme.primary);
          canvas.drawCircle(bPt, 2.7 * f + 0.8, Paint()..color = theme.gold);
          break;

        case TrailStyleType.prismRibbon:
          // Top-tier braided iridescent light-ribbon + white laser spine + diamond glints
          final hue = (i * 22 + ang * 80) % 360;
          final pc1 = HSVColor.fromAHSV(1, hue, 0.72, 1.0).toColor();
          final pc2 = HSVColor.fromAHSV(1, (hue + 140) % 360, 0.72, 1.0).toColor();
          final wv = sin(i * 0.9 + ang * 3.5) * 4.2 * f;
          canvas.drawLine(
            p0,
            p1,
            Paint()
              ..color = pc1.withValues(alpha: 0.45 * f)
              ..strokeWidth = w * 1.65
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawLine(
            Offset(p0.dx, p0.dy + wv),
            Offset(p1.dx, p1.dy - wv),
            Paint()
              ..color = pc2.withValues(alpha: 0.85 * f)
              ..strokeWidth = w * 0.55
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawLine(
            p0,
            p1,
            Paint()
              ..color = Colors.white.withValues(alpha: 0.95 * f)
              ..strokeWidth = w * 0.32
              ..strokeCap = StrokeCap.round,
          );
          if (i % 3 == 0) {
            canvas.drawCircle(
              Offset(p1.dx, p1.dy - wv * 1.4),
              1.9,
              Paint()..color = Colors.white,
            );
          }
          break;

        case TrailStyleType.supernova:
          final wv = sin(i * 0.95 + ang * 3.6) * 4.6 * f;
          canvas.drawLine(
            p0,
            p1,
            Paint()
              ..color = const Color(0xFF8B5CF6).withValues(alpha: 0.36 * f)
              ..strokeWidth = w * 1.95
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawLine(
            Offset(p0.dx, p0.dy + wv),
            Offset(p1.dx, p1.dy - wv),
            Paint()
              ..color = theme.gold.withValues(alpha: 0.92 * f)
              ..strokeWidth = w * 0.62
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawLine(
            Offset(p0.dx, p0.dy - wv * 0.7),
            Offset(p1.dx, p1.dy + wv * 0.7),
            Paint()
              ..color = const Color(0xFFF43F5E).withValues(alpha: 0.68 * f)
              ..strokeWidth = w * 0.36
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawLine(
            p0,
            p1,
            Paint()
              ..color = Colors.white.withValues(alpha: 0.96 * f)
              ..strokeWidth = w * 0.34
              ..strokeCap = StrokeCap.round,
          );
          if (i % 3 == 0) {
            canvas.drawCircle(
              Offset(p1.dx, p1.dy - wv * 1.45),
              2.2,
              Paint()..color = theme.gold,
            );
          }
          break;

        case TrailStyleType.quantumAurora:
          final dx = p1.dx - p0.dx;
          final dy = p1.dy - p0.dy;
          final len = sqrt(dx * dx + dy * dy);
          final nx = len > 0.1 ? -dy / len : 0.0;
          final ny = len > 0.1 ? dx / len : 0.0;
          final railGap = 2.6 + 2.8 * f;
          canvas.drawLine(
            p0,
            p1,
            Paint()
              ..color = const Color(0xFF0B1330).withValues(alpha: 0.62 * f)
              ..strokeWidth = railGap * 1.85
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawLine(
            Offset(p0.dx + nx * railGap, p0.dy + ny * railGap),
            Offset(p1.dx + nx * railGap, p1.dy + ny * railGap),
            Paint()
              ..color = theme.gold.withValues(alpha: 0.95 * f)
              ..strokeWidth = 1.5 * f + 0.5
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawLine(
            Offset(p0.dx - nx * railGap, p0.dy - ny * railGap),
            Offset(p1.dx - nx * railGap, p1.dy - ny * railGap),
            Paint()
              ..color = const Color(0xFF00F0FF).withValues(alpha: 0.90 * f)
              ..strokeWidth = 1.2 * f + 0.45
              ..strokeCap = StrokeCap.round,
          );
          if (i % 2 == 0) {
            canvas.drawLine(
              Offset(p1.dx - nx * railGap * 1.1, p1.dy - ny * railGap * 1.1),
              Offset(p1.dx + nx * railGap * 1.1, p1.dy + ny * railGap * 1.1),
              Paint()
                ..color = Colors.white.withValues(alpha: 0.65 * f)
                ..strokeWidth = 0.9,
            );
          }
          if (i % 4 == 0 && f > 0.3) {
            final ringR = 3.2 * f + 1.4;
            canvas.drawCircle(
              p1,
              ringR,
              Paint()
                ..color = theme.gold.withValues(alpha: 0.92 * f)
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.1,
            );
            final ha = ang * 2.5 + i;
            canvas.drawLine(
              p1,
              Offset(p1.dx + cos(ha) * ringR * 0.85,
                  p1.dy + sin(ha) * ringR * 0.85),
              Paint()
                ..color = const Color(0xFF00F0FF)
                ..strokeWidth = 1.0
                ..strokeCap = StrokeCap.round,
            );
          }
          break;
      }
    }
    canvas.drawCircle(
      pts.last,
      4.8,
      Paint()
        ..color = theme.primary,
    );
    canvas.drawCircle(pts.last, 3.6, Paint()..color = Colors.white);
  }

  void _paintNode(
    Canvas canvas,
    double sx,
    double sy,
    double r,
    double ang,
    NodeStyleType s,
  ) {
    final center = Offset(sx, sy);
    final body = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(theme.nodeBody, Colors.white, 0.14)!,
          theme.nodeBody,
          Color.lerp(theme.nodeBody, Colors.black, 0.28)!,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: r));
    final bezel = Paint()
      ..color = theme.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    if (s == NodeStyleType.hexSeal) {
      final h = _poly(sx, sy, r * 1.04, 6, pi / 6);
      canvas.drawPath(h, body);
      canvas.drawPath(h, bezel);
    } else {
      canvas.drawCircle(center, r, body);
      canvas.drawCircle(center, r, bezel);
    }

    switch (s) {
      case NodeStyleType.watchwork:
        final tp = Paint()
          ..color = theme.accent.withValues(alpha: 0.72)
          ..strokeWidth = 1.1;
        for (int i = 0; i < 12; i++) {
          final a = i * 2 * pi / 12;
          canvas.drawLine(
            Offset(sx + cos(a) * r * 0.66, sy + sin(a) * r * 0.66),
            Offset(sx + cos(a) * r * 0.88, sy + sin(a) * r * 0.88),
            tp,
          );
        }
        // Subtle sweeping chronometer hand
        canvas.drawLine(
          center,
          Offset(sx + cos(ang) * r * 0.62, sy + sin(ang) * r * 0.62),
          Paint()
            ..color = theme.primary
            ..strokeWidth = 1.3
            ..strokeCap = StrokeCap.round,
        );
        break;

      case NodeStyleType.compass:
        final wobble = sin(ang * 2) * 0.14;
        for (int i = 0; i < 4; i++) {
          final a = i * pi / 2 + wobble;
          final p = Path()
            ..moveTo(sx + cos(a) * r * 0.92, sy + sin(a) * r * 0.92)
            ..lineTo(sx + cos(a + 0.28) * r * 0.34, sy + sin(a + 0.28) * r * 0.34)
            ..lineTo(sx + cos(a - 0.28) * r * 0.34, sy + sin(a - 0.28) * r * 0.34)
            ..close();
          canvas.drawPath(
            p,
            Paint()..color = i == 0 ? theme.primary : theme.accent,
          );
        }
        break;

      case NodeStyleType.hexSeal:
        // Rotating inner sacred hexagon + corner rivets
        canvas.drawPath(
          _poly(sx, sy, r * 0.72, 6, ang * 0.5),
          Paint()
            ..color = theme.gold.withValues(alpha: 0.75)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.3,
        );
        for (int i = 0; i < 6; i++) {
          final a = pi / 6 + i * pi / 3;
          canvas.drawCircle(
            Offset(sx + cos(a) * r * 0.86, sy + sin(a) * r * 0.86),
            1.6,
            Paint()..color = theme.gold,
          );
        }
        break;

      case NodeStyleType.clockGear:
        // Outer rotating teeth + inner counter-rotating escapement gear
        final gp = Paint()
          ..color = theme.accent
          ..strokeWidth = 2.6;
        for (int i = 0; i < 12; i++) {
          final a = ang * 0.7 + i * 2 * pi / 12;
          canvas.drawLine(
            Offset(sx + cos(a) * (r - 1), sy + sin(a) * (r - 1)),
            Offset(sx + cos(a) * (r + 3.6), sy + sin(a) * (r + 3.6)),
            gp,
          );
        }
        canvas.drawCircle(
          center,
          r * 0.56,
          Paint()
            ..color = theme.gold.withValues(alpha: 0.8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
        for (int i = 0; i < 6; i++) {
          final a = -ang * 1.4 + i * pi / 3;
          canvas.drawLine(
            center,
            Offset(sx + cos(a) * r * 0.56, sy + sin(a) * r * 0.56),
            Paint()
              ..color = theme.gold.withValues(alpha: 0.7)
              ..strokeWidth = 1.2,
          );
        }
        break;

      case NodeStyleType.mandala:
        // Breathing blooming lotus petals + counter-rotating filigree
        final bloom = 0.92 + 0.14 * sin(ang * 2);
        final mp = Paint()
          ..color = theme.gold.withValues(alpha: 0.82)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2;
        for (int i = 0; i < 8; i++) {
          final a = i * pi / 4 + ang * 0.35;
          canvas.save();
          canvas.translate(
            sx + cos(a) * r * 0.44 * bloom,
            sy + sin(a) * r * 0.44 * bloom,
          );
          canvas.rotate(a);
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset.zero,
              width: r * 0.62 * bloom,
              height: r * 0.26,
            ),
            mp,
          );
          canvas.restore();
        }
        canvas.drawCircle(
          center,
          r * 0.30,
          Paint()
            ..color = theme.primary.withValues(alpha: 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
        break;

      case NodeStyleType.astrolabe:
        // Top-tier Grand Celestial Astrolabe: 3 counter-rotating rings + orbiting twin beads
        final ap1 = Paint()
          ..color = theme.gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round;
        final ap2 = Paint()
          ..color = theme.primary.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: r * 0.84),
          ang,
          4.2,
          false,
          ap1,
        );
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: r * 0.62),
          -ang * 1.4,
          3.9,
          false,
          ap2,
        );
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: r * 0.40),
          ang * 2.0,
          3.5,
          false,
          ap1,
        );
        // Orbiting golden & glowing planetoids
        canvas.drawCircle(
          Offset(sx + cos(ang) * r * 0.84, sy + sin(ang) * r * 0.84),
          2.6,
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(
          Offset(sx + cos(-ang * 1.4) * r * 0.62, sy + sin(-ang * 1.4) * r * 0.62),
          2.2,
          Paint()..color = theme.gold,
        );
        break;

      case NodeStyleType.celestialSeal:
        // Counter-rotating double octagram sacred seal + 8 compass needles
        canvas.drawPath(
          _poly(sx, sy, r * 0.86, 4, ang * 0.6),
          Paint()
            ..color = theme.gold.withValues(alpha: 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.35,
        );
        canvas.drawPath(
          _poly(sx, sy, r * 0.86, 4, ang * 0.6 + pi / 4),
          Paint()
            ..color = theme.gold.withValues(alpha: 0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.15,
        );
        canvas.drawPath(
          _poly(sx, sy, r * 0.60, 8, -ang * 0.9),
          Paint()
            ..color = theme.primary.withValues(alpha: 0.72)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1,
        );
        for (int i = 0; i < 8; i++) {
          final a = ang * 0.6 + i * (pi / 4);
          final outer = i.isEven ? 0.96 : 0.76;
          canvas.drawLine(
            Offset(sx + cos(a) * r * 0.45, sy + sin(a) * r * 0.45),
            Offset(sx + cos(a) * r * outer, sy + sin(a) * r * outer),
            Paint()
              ..color = i.isEven ? theme.gold : Colors.white.withValues(alpha: 0.85)
              ..strokeWidth = i.isEven ? 1.5 : 1.0
              ..strokeCap = StrokeCap.round,
          );
          if (i.isEven) {
            canvas.drawCircle(
              Offset(sx + cos(a) * r * 0.92, sy + sin(a) * r * 0.92),
              2.2,
              Paint()..color = theme.gold,
            );
          }
        }
        break;

      case NodeStyleType.grandChronograph:
        for (int i = 0; i < 12; i++) {
          final a = i * (2 * pi / 12);
          final isQ = i % 3 == 0;
          canvas.drawLine(
            Offset(sx + cos(a) * r * (isQ ? 0.72 : 0.80),
                sy + sin(a) * r * (isQ ? 0.72 : 0.80)),
            Offset(sx + cos(a) * r * 0.93, sy + sin(a) * r * 0.93),
            Paint()
              ..color = isQ
                  ? theme.gold
                  : const Color(0xFF38BDF8).withValues(alpha: 0.7)
              ..strokeWidth = isQ ? 1.7 : 1.0
              ..strokeCap = StrokeCap.round,
          );
        }
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: r * 0.64),
          -ang * 1.2,
          pi * 1.35,
          false,
          Paint()
            ..color = const Color(0xFF00F0FF).withValues(alpha: 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.35
            ..strokeCap = StrokeCap.round,
        );
        final minA = ang * 2.0;
        final hrA = ang * 0.5;
        canvas.drawLine(
          center,
          Offset(sx + cos(hrA) * r * 0.46, sy + sin(hrA) * r * 0.46),
          Paint()
            ..color = theme.gold
            ..strokeWidth = 2.1
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawLine(
          center,
          Offset(sx + cos(minA) * r * 0.72, sy + sin(minA) * r * 0.72),
          Paint()
            ..color = Colors.white
            ..strokeWidth = 1.4
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(
          Offset(sx + cos(minA) * r * 0.72, sy + sin(minA) * r * 0.72),
          2.0,
          Paint()..color = const Color(0xFF00F0FF),
        );
        break;
    }
    canvas.drawCircle(center, 3.6, Paint()..color = theme.gold);
    canvas.drawCircle(center, 1.6, Paint()..color = Colors.white);
  }

  void _paintImpact(
    Canvas canvas,
    double sx,
    double sy,
    double maxR,
    double phase,
    ImpactStyleType s,
  ) {
    final pLoop = (phase * 1.5) % 1.0;
    final r = 5.0 + pLoop * (maxR - 5.0);
    final alpha = (1.0 - pLoop).clamp(0.12, 1.0);
    final center = Offset(sx, sy);
    final p = Paint()
      ..color = theme.primary.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    switch (s) {
      case ImpactStyleType.classicRing:
        canvas.drawCircle(center, r, p);
        break;

      case ImpactStyleType.hexPulse:
        canvas.drawPath(_poly(sx, sy, r, 6, pLoop * 1.4), p);
        canvas.drawPath(
          _poly(sx, sy, r * 0.72, 6, -pLoop * 1.2),
          Paint()
            ..color = theme.gold.withValues(alpha: alpha * 0.75)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.3,
        );
        break;

      case ImpactStyleType.starburst:
        final path = Path();
        for (int i = 0; i < 16; i++) {
          final rad = i.isEven ? r : r * 0.66;
          final a = i * pi / 8 + pLoop * 0.8;
          final pt = Offset(sx + cos(a) * rad, sy + sin(a) * rad);
          if (i == 0) {
            path.moveTo(pt.dx, pt.dy);
          } else {
            path.lineTo(pt.dx, pt.dy);
          }
        }
        path.close();
        canvas.drawPath(path, p);
        canvas.drawCircle(
          center,
          r * 0.45,
          Paint()
            ..color = Colors.white.withValues(alpha: alpha * 0.6)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
        break;

      case ImpactStyleType.doubleResonance:
        canvas.drawCircle(center, r, p);
        canvas.drawCircle(
          center,
          r * 0.74,
          Paint()
            ..color = theme.gold.withValues(alpha: alpha * 0.9)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.7,
        );
        canvas.drawCircle(
          center,
          r * 0.48,
          Paint()
            ..color = Colors.white.withValues(alpha: alpha * 0.7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1,
        );
        for (int i = 0; i < 4; i++) {
          final a = i * pi / 2 + pLoop * 3.0;
          canvas.drawCircle(
            Offset(sx + cos(a) * r * 0.74, sy + sin(a) * r * 0.74),
            2.2,
            Paint()..color = Colors.white.withValues(alpha: alpha),
          );
        }
        break;

      case ImpactStyleType.supernovaRays:
        // Top-tier supernova halo: glowing shockwave + golden inner ring + 12 shooting lance rays + sparks
        canvas.drawCircle(
          center,
          r * 0.88,
          Paint()
            ..color = theme.primary.withValues(alpha: alpha * 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5.0,
        );
        canvas.drawCircle(center, r * 0.88, p);
        canvas.drawCircle(
          center,
          r * 0.60,
          Paint()
            ..color = theme.gold.withValues(alpha: alpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
        for (int i = 0; i < 12; i++) {
          final a = i * (2 * pi / 12) + pLoop * 0.9;
          final inner = i.isEven ? 0.55 : 0.70;
          final outer = i.isEven ? 1.12 : 0.96;
          canvas.drawLine(
            Offset(sx + cos(a) * r * inner, sy + sin(a) * r * inner),
            Offset(sx + cos(a) * r * outer, sy + sin(a) * r * outer),
            Paint()
              ..color = (i.isEven ? theme.gold : Colors.white)
                  .withValues(alpha: alpha)
              ..strokeWidth = i.isEven ? 1.8 : 1.1
              ..strokeCap = StrokeCap.round,
          );
        }
        break;

      case ImpactStyleType.eclipseBurst:
        canvas.drawCircle(
          center,
          r * 0.92,
          Paint()
            ..color = const Color(0xFF8B5CF6).withValues(alpha: alpha * 0.38)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5.2,
        );
        canvas.drawCircle(
          center,
          r * 0.88,
          Paint()
            ..color = theme.gold.withValues(alpha: alpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
        canvas.drawCircle(
          center,
          r * 0.58,
          Paint()
            ..color = const Color(0xFFF43F5E).withValues(alpha: alpha * 0.9)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
        for (int i = 0; i < 12; i++) {
          final a = i * (2 * pi / 12) + pLoop * 1.0;
          final inner = i.isEven ? 0.50 : 0.68;
          final outer = i.isEven ? 1.16 : 0.98;
          final p1 = Offset(sx + cos(a) * r * outer, sy + sin(a) * r * outer);
          canvas.drawLine(
            Offset(sx + cos(a) * r * inner, sy + sin(a) * r * inner),
            p1,
            Paint()
              ..color = (i.isEven ? theme.gold : Colors.white)
                  .withValues(alpha: alpha)
              ..strokeWidth = i.isEven ? 2.0 : 1.2
              ..strokeCap = StrokeCap.round,
          );
          if (i.isEven) {
            canvas.drawCircle(
              p1,
              2.0,
              Paint()..color = Colors.white.withValues(alpha: alpha),
            );
          }
        }
        break;

      case ImpactStyleType.galacticNova:
        final rotA = pLoop * 2.2;
        final rotB = -pLoop * 1.6;
        canvas.drawCircle(
          center,
          r * 0.94,
          Paint()
            ..color = const Color(0xFF00F0FF).withValues(alpha: alpha * 0.28)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.2,
        );
        final arcPaint = Paint()
          ..color = theme.gold.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round;
        for (int k = 0; k < 4; k++) {
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: r * 0.92),
            rotA + k * (pi / 2),
            pi * 0.34,
            false,
            arcPaint,
          );
        }
        canvas.drawPath(
          _poly(sx, sy, r * 0.72, 4, rotB),
          Paint()
            ..color = const Color(0xFF00F0FF).withValues(alpha: alpha * 0.88)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.25,
        );
        canvas.drawPath(
          _poly(sx, sy, r * 0.72, 4, rotB + pi / 4),
          Paint()
            ..color = theme.gold.withValues(alpha: alpha * 0.68)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.05,
        );
        for (int i = 0; i < 12; i++) {
          final a = rotA * 0.5 + i * (2 * pi / 12);
          final isQ = i % 3 == 0;
          canvas.drawLine(
            Offset(sx + cos(a) * r * (isQ ? 0.76 : 0.84),
                sy + sin(a) * r * (isQ ? 0.76 : 0.84)),
            Offset(sx + cos(a) * r * (isQ ? 1.05 : 0.96),
                sy + sin(a) * r * (isQ ? 1.05 : 0.96)),
            Paint()
              ..color = (isQ ? Colors.white : theme.gold)
                  .withValues(alpha: alpha * (isQ ? 0.95 : 0.75))
              ..strokeWidth = isQ ? 1.6 : 0.95
              ..strokeCap = StrokeCap.round,
          );
        }
        for (int k = 0; k < 4; k++) {
          final a = rotA + k * (pi / 2) + pi * 0.17;
          final tip = Offset(sx + cos(a) * r * 1.12, sy + sin(a) * r * 1.12);
          canvas.drawPath(
            _poly(tip.dx, tip.dy, 3.6, 4, a),
            Paint()..color = Colors.white.withValues(alpha: alpha),
          );
        }
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _CosmeticPreviewPainter oldDelegate) =>
            oldDelegate.orb != orb ||
      oldDelegate.trail != trail ||
      oldDelegate.node != node ||
      oldDelegate.impact != impact;
}
