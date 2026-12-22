import 'dart:math';
import 'package:flutter/material.dart';
import 'game_engine.dart';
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
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.lerp(theme.bgTop, theme.secondary, feverPulse)!,
          Color.lerp(theme.bgBottom, theme.primary, feverPulse * 0.6)!,
        ],
      ).createShader(bgRect);
    canvas.drawRect(bgRect, bgPaint);

    // Apply screen shake
    canvas.save();
    if (engine.shakeIntensity > 0.2) {
      final dx = (_shakeRng.nextDouble() * 2 - 1) * engine.shakeIntensity * scale;
      final dy = (_shakeRng.nextDouble() * 2 - 1) * engine.shakeIntensity * scale;
      canvas.translate(dx, dy);
    }

    // 2. Parallax stars & subtle grid
    _drawBackgroundGridAndStars(canvas, size, scale, logicalH);

    // 3. Side energy walls
    _drawWalls(canvas, size, scale);

    // 4. Shockwaves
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

    // 5. Nodes
    for (final node in engine.nodes) {
      final sy = toScreenY(node.y);
      if (sy < -120 || sy > size.height + 120) continue;
      _drawNode(canvas, node, toScreenX(node.x), sy, scale);
    }

    // 6. Energy Shards
    for (final sh in engine.shards) {
      if (sh.collected) continue;
      final sy = toScreenY(sh.y);
      if (sy < -60 || sy > size.height + 60) continue;
      _drawShard(canvas, sh, toScreenX(sh.x), sy, scale);
    }

    // 7. Aiming trajectory preview (when orbiting & playing/menu)
    if (engine.isOrbiting && engine.state != GameState.gameOver) {
      _drawAimPreview(canvas, scale, toScreenX, toScreenY);
    }

    // 8. Orb Trail & Player Orb
    if (engine.state != GameState.gameOver) {
      _drawTrail(canvas, scale, toScreenX, toScreenY);
      _drawOrb(canvas, toScreenX(engine.orbX), toScreenY(engine.orbY), scale);
    }

    // 9. Particles
    for (final pt in engine.particles) {
      final alpha = (pt.life / pt.maxLife).clamp(0.0, 1.0);
      final p = Paint()..color = pt.color.withValues(alpha: alpha);
      canvas.drawCircle(
        Offset(toScreenX(pt.x), toScreenY(pt.y)),
        pt.size * alpha * scale,
        p,
      );
    }

    // 10. Rising Plasma Tide
    if (engine.state != GameState.menu) {
      _drawPlasmaTide(canvas, size, scale, toScreenY(engine.tideY));
    }

    // 11. Floating Texts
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
    final nodeColor = isCurrent
        ? theme.primary
        : (node.visited ? theme.primary.withValues(alpha: 0.5) : theme.primary);

    // Outer capture zone fill
    final fillPaint = Paint()
      ..color = nodeColor.withValues(alpha: isCurrent ? 0.14 : 0.07);
    canvas.drawCircle(Offset(sx, sy), capR, fillPaint);

    // Outer capture ring
    final ringPaint = Paint()
      ..color = nodeColor.withValues(alpha: isCurrent ? 0.85 : 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (isCurrent ? 2.4 : 1.6) * scale;
    canvas.drawCircle(Offset(sx, sy), capR, ringPaint);

    // Orbit track dashed/faint ring
    final orbitPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0 * scale;
    canvas.drawCircle(Offset(sx, sy), node.orbitRadius * scale, orbitPaint);

    // Perfect bullseye core
    final coreGlow = Paint()
      ..color = (node.index % 10 == 0 ? theme.gold : theme.primary).withValues(alpha: 0.35)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 8 * scale);
    canvas.drawCircle(Offset(sx, sy), perfR * 0.85, coreGlow);

    final corePaint = Paint()
      ..color = node.index % 10 == 0 ? theme.gold : theme.primary;
    canvas.drawCircle(Offset(sx, sy), 5.0 * scale, corePaint);

    final perfRing = Paint()
      ..color = (node.index % 10 == 0 ? theme.gold : theme.primary).withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2 * scale;
    canvas.drawCircle(Offset(sx, sy), perfR, perfRing);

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

    final glow = Paint()
      ..color = theme.gold.withValues(alpha: 0.55)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6 * scale);
    final fill = Paint()..color = theme.gold;

    canvas.drawPath(path, glow);
    canvas.drawPath(path, fill);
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
      } else if (px + engine.orbRadius > GameEngine.logicalWidth - GameEngine.wallMargin) {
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
    final trailColor = engine.isFever ? theme.gold : theme.primary;

    for (int i = 0; i < engine.trail.length; i++) {
      final tp = engine.trail[i];
      final t = (tp.life / maxL).clamp(0.0, 1.0);
      final r = engine.orbRadius * 0.82 * t * scale;
      if (r <= 0.3) continue;
      canvas.drawCircle(
        Offset(toScreenX(tp.x), toScreenY(tp.y)),
        r,
        Paint()..color = trailColor.withValues(alpha: t * 0.45),
      );
    }
  }

  void _drawOrb(Canvas canvas, double sx, double sy, double scale) {
    final r = engine.orbRadius * scale;
    final orbColor = engine.isFever ? theme.gold : theme.primary;

    final outerGlow = Paint()
      ..color = orbColor.withValues(alpha: 0.65)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 12 * scale);
    canvas.drawCircle(Offset(sx, sy), r * 1.65, outerGlow);

    final body = Paint()..color = orbColor;
    canvas.drawCircle(Offset(sx, sy), r, body);

    final core = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(sx, sy), r * 0.52, core);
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
