import 'dart:math';
import 'package:flutter/material.dart';
import 'game_engine.dart';
import 'skins_missions.dart';
import 'themes.dart';

class GamePainter extends CustomPainter {
  final GameEngine engine;
  final GameTheme theme;
  final Random _shakeRng = Random(42);

  GamePainter({required this.engine, required this.theme});

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / GameEngine.logicalWidth;
    final logicalH = size.height / scale;
    engine.logicalHeight = logicalH;

    double toScreenX(double wx) => wx * scale;
    double toScreenY(double wy) => size.height * 0.72 - (wy - engine.camY) * scale;

    // 1. Background gradient
    final bgRect = Offset.zero & size;
    final feverPulse = engine.isFever ? (0.12 + 0.08 * sin(engine.time * 12)) : 0.0;
    final slowTint = engine.slowMoTimeLeft > 0 ? 0.08 : 0.0;
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.lerp(
            Color.lerp(theme.bgTop, theme.secondary, feverPulse)!,
            const Color(0xFF1E1B4B),
            slowTint,
          )!,
          Color.lerp(theme.bgBottom, theme.primary, feverPulse * 0.6)!,
        ],
      ).createShader(bgRect);
    canvas.drawRect(bgRect, bgPaint);

    canvas.save();
    if (engine.shakeIntensity > 0.2) {
      final dx = (_shakeRng.nextDouble() * 2 - 1) * engine.shakeIntensity * scale;
      final dy = (_shakeRng.nextDouble() * 2 - 1) * engine.shakeIntensity * scale;
      canvas.translate(dx, dy);
    }

    // 2. Parallax stars & grid
    _drawBackgroundGridAndStars(canvas, size, scale, logicalH);

    // 3. Record line
    if (engine.state != GameState.menu && engine.bestHeight > 50) {
      final ry = toScreenY(engine.bestHeight);
      if (ry > -30 && ry < size.height + 30) {
        _drawRecordLine(canvas, size, scale, ry);
      }
    }

    // 4. Side energy walls
    _drawWalls(canvas, size, scale);

    // 5. Shockwaves
    for (final sw in engine.shockwaves) {
      final alpha = (sw.life / sw.maxLife).clamp(0.0, 1.0);
      final p = Paint()
        ..color = sw.color.withValues(alpha: alpha * 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (2.5 * alpha + 0.8) * scale;
      canvas.drawCircle(
        Offset(toScreenX(sw.x), toScreenY(sw.y)),
        sw.radius * scale,
        p,
      );
    }

    // 6. Nodes
    for (final node in engine.nodes) {
      final sy = toScreenY(node.y);
      if (sy < -140 || sy > size.height + 140) continue;
      _drawNode(canvas, node, toScreenX(node.x), sy, scale);
    }

    // 7. Shards
    for (final sh in engine.shards) {
      if (sh.collected) continue;
      final sy = toScreenY(sh.y);
      if (sy < -60 || sy > size.height + 60) continue;
      _drawShard(canvas, sh, toScreenX(sh.x), sy, scale);
    }

    // 8. Power-ups
    for (final pu in engine.powerUps) {
      if (pu.collected) continue;
      final sy = toScreenY(pu.y);
      if (sy < -60 || sy > size.height + 60) continue;
      _drawPowerUp(canvas, pu, toScreenX(pu.x), sy, scale);
    }

    // 9. Aiming preview
    if (engine.isOrbiting && engine.state != GameState.gameOver) {
      _drawAimPreview(canvas, scale, toScreenX, toScreenY);
    }

    // 10. Trail & Orb
    if (engine.state != GameState.gameOver) {
      _drawTrail(canvas, scale, toScreenX, toScreenY);
      _drawOrb(canvas, toScreenX(engine.orbX), toScreenY(engine.orbY), scale);
    }

    // 11. Particles
    for (final pt in engine.particles) {
      final alpha = (pt.life / pt.maxLife).clamp(0.0, 1.0);
      final p = Paint()..color = pt.color.withValues(alpha: alpha);
      canvas.drawCircle(
        Offset(toScreenX(pt.x), toScreenY(pt.y)),
        pt.size * alpha * scale,
        p,
      );
    }

    // 12. Plasma Tide
    if (engine.state != GameState.menu) {
      _drawPlasmaTide(canvas, size, scale, toScreenY(engine.tideY));
    }

    // 13. Floating Texts
    for (final ft in engine.floatingTexts) {
      final alpha = (ft.life / ft.maxLife).clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: ft.text,
          style: TextStyle(
            color: ft.color.withValues(alpha: alpha),
            fontSize: ft.fontSize * scale,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.8,
            shadows: [
              Shadow(
                color: ft.color.withValues(alpha: alpha * 0.7),
                blurRadius: 10 * scale,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(toScreenX(ft.x) - tp.width / 2, toScreenY(ft.y) - tp.height / 2),
      );
    }

    canvas.restore();
  }

  void _drawRecordLine(Canvas canvas, Size size, double scale, double ry) {
    final p = Paint()
      ..color = theme.gold.withValues(alpha: 0.55)
      ..strokeWidth = 1.5 * scale;
    const dash = 10.0;
    for (double x = 20 * scale; x < size.width - 20 * scale; x += dash * 2 * scale) {
      canvas.drawLine(Offset(x, ry), Offset(x + dash * scale, ry), p);
    }
    final tp = TextPainter(
      text: TextSpan(
        text: 'REKOR: ${engine.bestScore}',
        style: TextStyle(
          color: theme.gold.withValues(alpha: 0.85),
          fontSize: 10 * scale,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.2,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(24 * scale, ry - tp.height - 3 * scale));
  }

  void _drawBackgroundGridAndStars(
    Canvas canvas,
    Size size,
    double scale,
    double logicalH,
  ) {
    final gridPaint = Paint()
      ..color = theme.primary.withValues(alpha: engine.isFever ? 0.11 : 0.045)
      ..strokeWidth = 1.0;

    const spacing = 50.0;
    for (double wx = spacing; wx < GameEngine.logicalWidth; wx += spacing) {
      final sx = wx * scale;
      canvas.drawLine(Offset(sx, 0), Offset(sx, size.height), gridPaint);
    }

    final offsetY = (engine.camY * 0.35) % spacing;
    for (double wy = -spacing; wy < logicalH + spacing; wy += spacing) {
      final sy = size.height - (wy - offsetY) * scale;
      canvas.drawLine(Offset(0, sy), Offset(size.width, sy), gridPaint);
    }

    for (final star in engine.stars) {
      final syRaw = (star.y - engine.camY * star.speed) % (logicalH + 100);
      final sy = size.height - ((syRaw < 0 ? syRaw + logicalH + 100 : syRaw) - 50) * scale;
      final sx = star.x * scale;
      final twinkle = 0.65 + 0.35 * sin(engine.time * 2.5 + star.x);
      final p = Paint()..color = Colors.white.withValues(alpha: star.alpha * twinkle);
      canvas.drawCircle(Offset(sx, sy), star.size * scale, p);
    }
  }

  void _drawWalls(Canvas canvas, Size size, double scale) {
    final leftX = GameEngine.wallMargin * scale;
    final rightX = (GameEngine.logicalWidth - GameEngine.wallMargin) * scale;
    final wallColor = engine.isFever ? theme.gold : theme.secondary;

    final glowPaint = Paint()
      ..color = wallColor.withValues(alpha: 0.25)
      ..strokeWidth = 6 * scale
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6 * scale);
    final corePaint = Paint()
      ..color = wallColor.withValues(alpha: 0.7)
      ..strokeWidth = 1.8 * scale;

    canvas.drawLine(Offset(leftX, 0), Offset(leftX, size.height), glowPaint);
    canvas.drawLine(Offset(leftX, 0), Offset(leftX, size.height), corePaint);
    canvas.drawLine(Offset(rightX, 0), Offset(rightX, size.height), glowPaint);
    canvas.drawLine(Offset(rightX, 0), Offset(rightX, size.height), corePaint);
  }

  void _drawNode(
    Canvas canvas,
    OrbitNode node,
    double sx,
    double sy,
    double scale,
  ) {
    final isCurrent = node == engine.currentNode && engine.isOrbiting;
    final capR = node.currentCaptureRadius(engine.time) * scale;
    final perfR = node.perfectRadius * scale;

    Color nodeColor = theme.primary;
    if (node.type == NodeType.boss) {
      nodeColor = theme.gold;
    } else if (node.type == NodeType.gravity) {
      nodeColor = const Color(0xFFA855F7);
    } else if (node.type == NodeType.reverse) {
      nodeColor = theme.secondary;
    } else if (node.type == NodeType.timed) {
      nodeColor = const Color(0xFFFF8800);
    }

    // Gravity pull field
    if (node.type == NodeType.gravity) {
      final pullR = capR * (2.2 + 0.25 * sin(engine.time * 4));
      canvas.drawCircle(
        Offset(sx, sy),
        pullR,
        Paint()
          ..color = nodeColor.withValues(alpha: 0.14)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4 * scale,
      );
    }

    final fillPaint = Paint()
      ..color = nodeColor.withValues(alpha: isCurrent ? 0.16 : 0.08);
    canvas.drawCircle(Offset(sx, sy), capR, fillPaint);

    final ringPaint = Paint()
      ..color = nodeColor.withValues(alpha: isCurrent ? 0.9 : 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (isCurrent ? 2.5 : 1.7) * scale;
    canvas.drawCircle(Offset(sx, sy), capR, ringPaint);

    // Timed countdown arc
    if (node.type == NodeType.timed && isCurrent) {
      final frac = (node.timedLeft / node.timedMax).clamp(0.0, 1.0);
      canvas.drawArc(
        Rect.fromCircle(center: Offset(sx, sy), radius: capR - 4 * scale),
        -pi / 2,
        2 * pi * frac,
        false,
        Paint()
          ..color = const Color(0xFFFF5500)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5 * scale
          ..strokeCap = StrokeCap.round,
      );
    }

    // Orbit track ring
    canvas.drawCircle(
      Offset(sx, sy),
      node.orbitRadius * scale,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0 * scale,
    );

    // Perfect bullseye core
    final coreColor = (node.index % 10 == 0 || node.type == NodeType.boss)
        ? theme.gold
        : nodeColor;
    canvas.drawCircle(
      Offset(sx, sy),
      perfR * 0.85,
      Paint()
        ..color = coreColor.withValues(alpha: 0.35)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 8 * scale),
    );
    canvas.drawCircle(Offset(sx, sy), 5.0 * scale, Paint()..color = coreColor);
    canvas.drawCircle(
      Offset(sx, sy),
      perfR,
      Paint()
        ..color = coreColor.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * scale,
    );

    // Reverse indicator inner arcs
    if (node.type == NodeType.reverse) {
      final spin = -engine.time * 2.5;
      final rRect = Rect.fromCircle(center: Offset(sx, sy), radius: perfR * 0.58);
      final rp = Paint()
        ..color = theme.secondary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 * scale;
      canvas.drawArc(rRect, spin, 1.2, false, rp);
      canvas.drawArc(rRect, spin + pi, 1.2, false, rp);
    }

    // Hazard shield arcs
    if (node.shieldStarts.isNotEmpty && !node.smashed) {
      final shieldR = capR + 3.0 * scale;
      final rect = Rect.fromCircle(center: Offset(sx, sy), radius: shieldR);
      final shieldGlow = Paint()
        ..color = theme.danger.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8.0 * scale
        ..strokeCap = StrokeCap.round
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5 * scale);
      final shieldCore = Paint()
        ..color = theme.danger
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.8 * scale
        ..strokeCap = StrokeCap.round;

      for (final start in node.shieldStarts) {
        final screenStart = -(start + node.shieldSweep);
        canvas.drawArc(rect, screenStart, node.shieldSweep, false, shieldGlow);
        canvas.drawArc(rect, screenStart, node.shieldSweep, false, shieldCore);
      }
    }
  }

  void _drawShard(
    Canvas canvas,
    EnergyShard sh,
    double sx,
    double sy,
    double scale,
  ) {
    final bob = sin(engine.time * 4.0 + sh.phase) * 3.0 * scale;
    final r = 7.5 * scale;
    final path = Path()
      ..moveTo(sx, sy + bob - r)
      ..lineTo(sx + r * 0.72, sy + bob)
      ..lineTo(sx, sy + bob + r)
      ..lineTo(sx - r * 0.72, sy + bob)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = theme.gold.withValues(alpha: 0.55)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6 * scale),
    );
    canvas.drawPath(path, Paint()..color = theme.gold);
  }

  void _drawPowerUp(
    Canvas canvas,
    PowerUpItem pu,
    double sx,
    double sy,
    double scale,
  ) {
    final bob = sin(engine.time * 3.5 + pu.phase) * 3.5 * scale;
    final r = 12.0 * scale;
    Color col;
    String sym;
    switch (pu.type) {
      case PowerUpType.magnet:
        col = theme.gold;
        sym = 'M';
        break;
      case PowerUpType.shield:
        col = theme.primary;
        sym = 'K';
        break;
      case PowerUpType.slowMo:
        col = theme.secondary;
        sym = 'Z';
        break;
    }

    canvas.drawCircle(
      Offset(sx, sy + bob),
      r * 1.25,
      Paint()
        ..color = col.withValues(alpha: 0.35)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 8 * scale),
    );
    canvas.drawCircle(
      Offset(sx, sy + bob),
      r,
      Paint()..color = col.withValues(alpha: 0.25),
    );
    canvas.drawCircle(
      Offset(sx, sy + bob),
      r,
      Paint()
        ..color = col
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 * scale,
    );

    final tp = TextPainter(
      text: TextSpan(
        text: sym,
        style: TextStyle(
          color: Colors.white,
          fontSize: 11 * scale,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(sx - tp.width / 2, sy + bob - tp.height / 2),
    );
  }

  void _drawAimPreview(
    Canvas canvas,
    double scale,
    double Function(double) toScreenX,
    double Function(double) toScreenY,
  ) {
    final speed = engine.isFever
        ? GameEngine.baseLaunchSpeed * 1.12
        : GameEngine.baseLaunchSpeed;
    double px = engine.orbX;
    double py = engine.orbY;
    double vx = -engine.orbitDir * sin(engine.orbitAngle) * speed;
    double vy = engine.orbitDir * cos(engine.orbitAngle) * speed;

    const double stepDt = 0.036;
    for (int i = 1; i <= 5; i++) {
      vy -= GameEngine.gravity * stepDt;
      px += vx * stepDt;
      py += vy * stepDt;
      if (px - engine.orbRadius < GameEngine.wallMargin) {
        px = GameEngine.wallMargin + engine.orbRadius;
        vx = vx.abs();
      } else if (px + engine.orbRadius >
          GameEngine.logicalWidth - GameEngine.wallMargin) {
        px = GameEngine.logicalWidth - GameEngine.wallMargin - engine.orbRadius;
        vx = -vx.abs();
      }
      final alpha = (1.0 - i * 0.16).clamp(0.15, 0.85);
      final dotColor = engine.isFever ? theme.gold : theme.primary;
      canvas.drawCircle(
        Offset(toScreenX(px), toScreenY(py)),
        (3.4 - i * 0.35) * scale,
        Paint()..color = dotColor.withValues(alpha: alpha * 0.75),
      );
    }
  }

  void _drawTrail(
    Canvas canvas,
    double scale,
    double Function(double) toScreenX,
    double Function(double) toScreenY,
  ) {
    if (engine.trail.length < 2) return;
    final maxL = engine.isFever ? 0.55 : 0.36;
    final style = trailStyles[
            engine.profile.selectedTrailIdx.clamp(0, trailStyles.length - 1)]
        .type;

    for (int i = 0; i < engine.trail.length; i++) {
      final tp = engine.trail[i];
      final t = (tp.life / maxL).clamp(0.0, 1.0);
      final r = engine.orbRadius * 0.82 * t * scale;
      if (r <= 0.3) continue;

      Color c = engine.isFever ? theme.gold : theme.primary;
      if (style == TrailStyleType.rainbow) {
        c = HSVColor.fromAHSV(1.0, (i * 18.0 + engine.time * 240) % 360, 0.9, 1.0)
            .toColor();
      } else if (style == TrailStyleType.lightning) {
        c = i.isEven ? theme.primary : Colors.white;
      }

      final sx = toScreenX(tp.x);
      final sy = toScreenY(tp.y);
      if (style == TrailStyleType.pixel) {
        canvas.drawRect(
          Rect.fromCenter(center: Offset(sx, sy), width: r * 1.8, height: r * 1.8),
          Paint()..color = c.withValues(alpha: t * 0.55),
        );
      } else {
        canvas.drawCircle(
          Offset(sx, sy),
          r,
          Paint()..color = c.withValues(alpha: t * 0.48),
        );
      }
    }
  }

  void _drawOrb(Canvas canvas, double sx, double sy, double scale) {
    final r = engine.orbRadius * scale;
    final orbColor = engine.isFever ? theme.gold : theme.primary;
    final skin = orbSkins[
            engine.profile.selectedSkinIdx.clamp(0, orbSkins.length - 1)]
        .type;

    // Shield bubble
    if (engine.hasShield) {
      canvas.drawCircle(
        Offset(sx, sy),
        r * 1.8,
        Paint()
          ..color = theme.primary.withValues(alpha: 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2 * scale,
      );
    }

    // Outer glow
    canvas.drawCircle(
      Offset(sx, sy),
      r * 1.65,
      Paint()
        ..color = orbColor.withValues(alpha: 0.65)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 12 * scale),
    );

    if (skin == OrbSkinType.diamond) {
      final path = Path()
        ..moveTo(sx, sy - r * 1.2)
        ..lineTo(sx + r * 1.05, sy)
        ..lineTo(sx, sy + r * 1.2)
        ..lineTo(sx - r * 1.05, sy)
        ..close();
      canvas.drawPath(path, Paint()..color = orbColor);
      canvas.drawCircle(Offset(sx, sy), r * 0.42, Paint()..color = Colors.white);
    } else if (skin == OrbSkinType.star) {
      final path = Path();
      for (int i = 0; i < 8; i++) {
        final rad = i.isEven ? r * 1.3 : r * 0.55;
        final a = i * pi / 4 + engine.time * 3.0;
        final px = sx + cos(a) * rad;
        final py = sy + sin(a) * rad;
        if (i == 0) {
          path.moveTo(px, py);
        } else {
          path.lineTo(px, py);
        }
      }
      path.close();
      canvas.drawPath(path, Paint()..color = orbColor);
      canvas.drawCircle(Offset(sx, sy), r * 0.42, Paint()..color = Colors.white);
    } else if (skin == OrbSkinType.nova) {
      canvas.drawCircle(Offset(sx, sy), r * 1.05, Paint()..color = theme.secondary);
      canvas.drawCircle(Offset(sx, sy), r * 0.72, Paint()..color = orbColor);
      canvas.drawCircle(Offset(sx, sy), r * 0.42, Paint()..color = Colors.white);
    } else {
      canvas.drawCircle(Offset(sx, sy), r, Paint()..color = orbColor);
      canvas.drawCircle(Offset(sx, sy), r * 0.52, Paint()..color = Colors.white);
    }
  }

  void _drawPlasmaTide(
    Canvas canvas,
    Size size,
    double scale,
    double tideScreenY,
  ) {
    if (tideScreenY > size.height + 40) return;

    final path = Path();
    path.moveTo(0, size.height);
    path.lineTo(0, tideScreenY);
    for (double x = 0; x <= size.width; x += 16) {
      final wave = sin(x * 0.04 + engine.time * 5.0) * 5.0 * scale;
      path.lineTo(x, tideScreenY + wave);
    }
    path.lineTo(size.width, size.height);
    path.close();

    final tidePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          theme.danger.withValues(alpha: 0.85),
          theme.danger.withValues(alpha: 0.25),
        ],
      ).createShader(Rect.fromLTWH(0, tideScreenY - 10, size.width, 160));
    canvas.drawPath(path, tidePaint);

    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0 * scale;
    final linePath = Path()..moveTo(0, tideScreenY);
    for (double x = 0; x <= size.width; x += 16) {
      final wave = sin(x * 0.04 + engine.time * 5.0) * 5.0 * scale;
      linePath.lineTo(x, tideScreenY + wave);
    }
    canvas.drawPath(linePath, linePaint);
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => true;
}
