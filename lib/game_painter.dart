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

    // 1. Porcelain / Obsidian studio background
    final bgRect = Offset.zero & size;
    final feverPulse =
        engine.isFever ? (0.08 + 0.05 * sin(engine.time * 10)) : 0.0;
    final slowTint = engine.slowMoTimeLeft > 0 ? 0.07 : 0.0;

    final topColor = Color.lerp(
      Color.lerp(theme.bgTop, theme.gold, feverPulse)!,
      theme.isLight ? const Color(0xFFE4E7F2) : const Color(0xFF1A1E33),
      slowTint,
    )!;
    final bottomColor = Color.lerp(theme.bgBottom, theme.primary, feverPulse * 0.45)!;

    canvas.drawRect(
      bgRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [topColor, bottomColor],
        ).createShader(bgRect),
    );

    canvas.save();
    if (engine.shakeIntensity > 0.2) {
      final dx = (_shakeRng.nextDouble() * 2 - 1) * engine.shakeIntensity * scale;
      final dy = (_shakeRng.nextDouble() * 2 - 1) * engine.shakeIntensity * scale;
      canvas.translate(dx, dy);
    }

    // 2. Diagonal studio light shafts, parallax architectural plinths & dust
    _drawStudioAtmosphere(canvas, size, scale, logicalH);

    // 3. Record line
    if (engine.state != GameState.menu && engine.bestHeight > 50) {
      final ry = toScreenY(engine.bestHeight);
      if (ry > -30 && ry < size.height + 30) {
        _drawRecordLine(canvas, size, scale, ry);
      }
    }

    // 4. Clean architectural side rails
    _drawWalls(canvas, size, scale);

    // 5. Shockwaves
    for (final sw in engine.shockwaves) {
      final alpha = (sw.life / sw.maxLife).clamp(0.0, 1.0);
      final p = Paint()
        ..color = sw.color.withValues(alpha: alpha * 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (2.2 * alpha + 0.6) * scale;
      canvas.drawCircle(
        Offset(toScreenX(sw.x), toScreenY(sw.y)),
        sw.radius * scale,
        p,
      );
    }

    // 6. Tactile Watchwork Nodes (with kinetic recoil offset)
    for (final node in engine.nodes) {
      final sy = toScreenY(node.y + node.recoilY);
      if (sy < -150 || sy > size.height + 150) continue;
      _drawNode(canvas, node, toScreenX(node.x + node.recoilX), sy, scale);
    }

    // 7. Faceted Crystal Shards
    for (final sh in engine.shards) {
      if (sh.collected) continue;
      final sy = toScreenY(sh.y);
      if (sy < -60 || sy > size.height + 60) continue;
      _drawShard(canvas, sh, toScreenX(sh.x), sy, scale);
    }

    // 8. Ceramic Power-up Tokens
    for (final pu in engine.powerUps) {
      if (pu.collected) continue;
      final sy = toScreenY(pu.y);
      if (sy < -60 || sy > size.height + 60) continue;
      _drawPowerUp(canvas, pu, toScreenX(pu.x), sy, scale);
    }

    // 9. Crisp dotted aim trajectory
    if (engine.isOrbiting && engine.state != GameState.gameOver) {
      _drawAimPreview(canvas, scale, toScreenX, toScreenY);
    }

    // 9b. Magnetic capture tether while settling into orbit
    if (engine.isOrbiting &&
        engine.state != GameState.gameOver &&
        engine.captureTetherAlpha > 0.02) {
      final n = engine.currentNode;
      final pNode = Offset(
        toScreenX(n.x + n.recoilX),
        toScreenY(n.y + n.recoilY),
      );
      final pOrb = Offset(toScreenX(engine.orbX), toScreenY(engine.orbY));
      final a = engine.captureTetherAlpha.clamp(0.0, 1.0);
      canvas.drawLine(
        pNode,
        pOrb,
        Paint()
          ..color = theme.primary.withValues(alpha: a * 0.28)
          ..strokeWidth = 5.0 * scale
          ..strokeCap = StrokeCap.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 * scale),
      );
      canvas.drawLine(
        pNode,
        pOrb,
        Paint()
          ..color = theme.accent.withValues(alpha: a * 0.8)
          ..strokeWidth = 1.4 * scale
          ..strokeCap = StrokeCap.round,
      );
    }

    // 10. Silky Ribbon Trail & Tactile Orb
    if (engine.state != GameState.gameOver) {
      _drawTrail(canvas, scale, toScreenX, toScreenY);
      _drawOrb(canvas, toScreenX(engine.orbX), toScreenY(engine.orbY), scale);
    }

    // 11. Particles
    for (final pt in engine.particles) {
      final alpha = (pt.life / pt.maxLife).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(toScreenX(pt.x), toScreenY(pt.y)),
        pt.size * alpha * scale,
        Paint()..color = pt.color.withValues(alpha: alpha * 0.9),
      );
    }

    // 12. Translucent Glass-Coral Wave Tide
    if (engine.state != GameState.menu) {
      _drawGlassWaveTide(canvas, size, scale, toScreenY(engine.tideY));
    }

    // 13. Floating Feedback Texts
    for (final ft in engine.floatingTexts) {
      final alpha = (ft.life / ft.maxLife).clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: ft.text,
          style: TextStyle(
            color: ft.color.withValues(alpha: alpha),
            fontSize: ft.fontSize * scale,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
            shadows: [
              Shadow(
                color: (theme.isLight ? Colors.white : Colors.black)
                    .withValues(alpha: alpha * 0.75),
                blurRadius: 8 * scale,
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

  void _drawStudioAtmosphere(
    Canvas canvas,
    Size size,
    double scale,
    double logicalH,
  ) {
    // Soft diagonal studio light shafts
    canvas.save();
    canvas.translate(size.width * 0.15, -size.height * 0.1);
    canvas.rotate(-0.52);
    final shaftColor = theme.isLight ? Colors.white : theme.accent;
    final shaftAlpha = theme.isLight ? 0.32 : 0.045;
    for (int i = 0; i < 3; i++) {
      final left = i * 135.0 * scale;
      final w = (58.0 + (i % 2) * 34.0) * scale;
      final rect = Rect.fromLTWH(left, -100, w, size.height * 1.8);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              shaftColor.withValues(alpha: 0),
              shaftColor.withValues(alpha: shaftAlpha),
              shaftColor.withValues(alpha: 0),
            ],
          ).createShader(rect),
      );
    }
    canvas.restore();

    // Subtle parallax architectural drafting lines
    final linePaint = Paint()
      ..color = theme.ink.withValues(alpha: theme.isLight ? 0.045 : 0.05)
      ..strokeWidth = 1.0;

    final spacing = 110.0;
    final offsetY = (engine.camY * 0.22) % spacing;
    for (double wy = -spacing; wy < logicalH + spacing; wy += spacing) {
      final sy = size.height - (wy - offsetY) * scale;
      canvas.drawLine(
        Offset(28 * scale, sy),
        Offset(size.width - 28 * scale, sy),
        linePaint,
      );
    }

    // Minimal floating ambient specks (dust motes in studio light)
    for (final star in engine.stars) {
      final syRaw = (star.y - engine.camY * star.speed) % (logicalH + 100);
      final sy = size.height -
          ((syRaw < 0 ? syRaw + logicalH + 100 : syRaw) - 50) * scale;
      final sx = star.x * scale;
      final shimmer = 0.5 + 0.5 * sin(engine.time * 2.0 + star.x);
      final dotColor = theme.isLight ? theme.accent : Colors.white;
      canvas.drawCircle(
        Offset(sx, sy),
        star.size * 0.9 * scale,
        Paint()
          ..color = dotColor.withValues(
            alpha: star.alpha * shimmer * (theme.isLight ? 0.28 : 0.45),
          ),
      );
    }
  }

  void _drawRecordLine(Canvas canvas, Size size, double scale, double ry) {
    final p = Paint()
      ..color = theme.accent.withValues(alpha: 0.7)
      ..strokeWidth = 1.3 * scale;
    const dash = 8.0;
    for (double x = 22 * scale; x < size.width - 22 * scale; x += dash * 2 * scale) {
      canvas.drawLine(Offset(x, ry), Offset(x + dash * scale, ry), p);
    }
    final tp = TextPainter(
      text: TextSpan(
        text: 'REKOR ${engine.bestScore}',
        style: TextStyle(
          color: theme.accent,
          fontSize: 10 * scale,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.6,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(24 * scale, ry - tp.height - 4 * scale));
  }

  void _drawWalls(Canvas canvas, Size size, double scale) {
    final leftX = GameEngine.wallMargin * scale;
    final rightX = (GameEngine.logicalWidth - GameEngine.wallMargin) * scale;
    final railColor = engine.isFever ? theme.primary : theme.accent;

    final railPaint = Paint()
      ..color = railColor.withValues(alpha: theme.isLight ? 0.35 : 0.30)
      ..strokeWidth = 1.2 * scale;

    canvas.drawLine(Offset(leftX, 0), Offset(leftX, size.height), railPaint);
    canvas.drawLine(Offset(rightX, 0), Offset(rightX, size.height), railPaint);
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
    final orbR = node.orbitRadius * scale;
    final discR = capR * 0.68 * node.scaleSpring;
    final perfR = node.perfectRadius * scale * node.scaleSpring;
    final center = Offset(sx, sy);

    // Elastic landing resonance ring
    if (node.landAnim > 0.02) {
      final t = 1.0 - node.landAnim;
      final pulseR = orbR * (0.85 + t * 0.55);
      canvas.drawCircle(
        center,
        pulseR,
        Paint()
          ..color = theme.primary.withValues(alpha: node.landAnim * 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (2.2 * node.landAnim + 0.5) * scale,
      );
    }

    Color ringAccent = theme.accent;
    if (node.type == NodeType.boss) {
      ringAccent = theme.gold;
    } else if (node.type == NodeType.gravity) {
      ringAccent = const Color(0xFF7C5CFC);
    } else if (node.type == NodeType.reverse) {
      ringAccent = theme.primary;
    } else if (node.type == NodeType.timed) {
      ringAccent = const Color(0xFFE86A24);
    }

    // Gravity pull field
    if (node.type == NodeType.gravity) {
      final pullR = capR * (2.05 + 0.18 * sin(engine.time * 3.5));
      canvas.drawCircle(
        center,
        pullR,
        Paint()
          ..color = ringAccent.withValues(alpha: 0.16)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2 * scale,
      );
    }

    // 1. Outer precision dashed orbit/capture ring
    _drawDashedCircle(
      canvas,
      center,
      capR,
      Paint()
        ..color = (isCurrent ? theme.primary : theme.ink)
            .withValues(alpha: isCurrent ? 0.45 : 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1 * scale,
      dashCount: 32,
    );

    // 4 architectural cardinal crosshair ticks outside capture ring
    final tickPaint = Paint()
      ..color = theme.ink.withValues(alpha: 0.24)
      ..strokeWidth = 1.1 * scale;
    for (int i = 0; i < 4; i++) {
      final a = i * pi / 2;
      final p1 = Offset(sx + cos(a) * (capR + 2 * scale), sy + sin(a) * (capR + 2 * scale));
      final p2 = Offset(sx + cos(a) * (capR + 7 * scale), sy + sin(a) * (capR + 7 * scale));
      canvas.drawLine(p1, p2, tickPaint);
    }

    // Subtle orbit track
    canvas.drawCircle(
      center,
      orbR,
      Paint()
        ..color = theme.ink.withValues(alpha: isCurrent ? 0.16 : 0.08)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9 * scale,
    );

    // 2. Soft ambient drop shadow beneath tactile watchwork disc
    canvas.drawCircle(
      Offset(sx + 3.5 * scale, sy + 6.0 * scale),
      discR * 1.02,
      Paint()
        ..color = Colors.black.withValues(alpha: theme.isLight ? 0.18 : 0.45)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 9 * scale),
    );

    // 3. Matte obsidian/ceramic disc body with subtle studio gradient
    final discRect = Rect.fromCircle(center: center, radius: discR);
    canvas.drawCircle(
      center,
      discR,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(theme.nodeBody, Colors.white, 0.12)!,
            theme.nodeBody,
            Color.lerp(theme.nodeBody, Colors.black, 0.25)!,
          ],
        ).createShader(discRect),
    );

    // 4. Brushed metallic bronze/gold outer bezel
    canvas.drawCircle(
      center,
      discR,
      Paint()
        ..color = ringAccent.withValues(alpha: 0.92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (node.type == NodeType.boss ? 3.2 : 2.1) * scale,
    );

    // Inner precision dial tick ring
    final tickRingR = discR * 0.80;
    final dialTickPaint = Paint()
      ..color = ringAccent.withValues(alpha: 0.48)
      ..strokeWidth = 0.9 * scale;
    for (int i = 0; i < 24; i++) {
      final a = i * (2 * pi / 24);
      final len = (i % 6 == 0) ? 4.2 * scale : 2.2 * scale;
      canvas.drawLine(
        Offset(sx + cos(a) * (tickRingR - len), sy + sin(a) * (tickRingR - len)),
        Offset(sx + cos(a) * tickRingR, sy + sin(a) * tickRingR),
        dialTickPaint,
      );
    }

    // Inner bronze concentric ring (perfect zone boundary)
    canvas.drawCircle(
      center,
      perfR,
      Paint()
        ..color = ringAccent.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3 * scale,
    );

    // Center metallic cap
    canvas.drawCircle(
      center,
      perfR * 0.48,
      Paint()
        ..color = (node.index % 10 == 0 || node.type == NodeType.boss)
            ? theme.gold
            : ringAccent.withValues(alpha: 0.88),
    );
    canvas.drawCircle(
      center,
      perfR * 0.24,
      Paint()..color = theme.nodeBody,
    );

    // Timed countdown arc
    if (node.type == NodeType.timed && isCurrent) {
      final frac = (node.timedLeft / node.timedMax).clamp(0.0, 1.0);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: discR + 4 * scale),
        -pi / 2,
        2 * pi * frac,
        false,
        Paint()
          ..color = theme.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0 * scale
          ..strokeCap = StrokeCap.round,
      );
    }

    // Reverse twin rotating arcs
    if (node.type == NodeType.reverse) {
      final spin = -engine.time * 2.4;
      final rRect = Rect.fromCircle(center: center, radius: perfR * 0.72);
      final rp = Paint()
        ..color = theme.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8 * scale
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rRect, spin, 1.1, false, rp);
      canvas.drawArc(rRect, spin + pi, 1.1, false, rp);
    }

    // 5. Luminous Vermilion-Coral Laser Hazard Arcs
    if (node.shieldStarts.isNotEmpty && !node.smashed) {
      final shieldR = capR + 2.5 * scale;
      final rect = Rect.fromCircle(center: center, radius: shieldR);
      final shieldGlow = Paint()
        ..color = theme.danger.withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8.5 * scale
        ..strokeCap = StrokeCap.round
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5 * scale);
      final shieldCore = Paint()
        ..color = theme.danger
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4 * scale
        ..strokeCap = StrokeCap.round;
      final shieldHot = Paint()
        ..color = Colors.white.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1 * scale
        ..strokeCap = StrokeCap.round;

      for (final start in node.shieldStarts) {
        final screenStart = -(start + node.shieldSweep);
        canvas.drawArc(rect, screenStart, node.shieldSweep, false, shieldGlow);
        canvas.drawArc(rect, screenStart, node.shieldSweep, false, shieldCore);
        canvas.drawArc(rect, screenStart, node.shieldSweep, false, shieldHot);
      }
    }
  }

  void _drawDashedCircle(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint, {
    int dashCount = 28,
  }) {
    final step = (2 * pi) / dashCount;
    final sweep = step * 0.52;
    final rect = Rect.fromCircle(center: center, radius: radius);
    for (int i = 0; i < dashCount; i++) {
      canvas.drawArc(rect, i * step, sweep, false, paint);
    }
  }

  void _drawShard(
    Canvas canvas,
    EnergyShard sh,
    double sx,
    double sy,
    double scale,
  ) {
    final bob = sin(engine.time * 3.8 + sh.phase) * 3.0 * scale;
    final cy = sy + bob;
    final r = 9.0 * scale;

    // Soft drop shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(sx + 2 * scale, cy + r + 3 * scale),
        width: r * 1.1,
        height: r * 0.35,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: theme.isLight ? 0.14 : 0.3)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3 * scale),
    );

    // Left bright facet
    final leftFacet = Path()
      ..moveTo(sx, cy - r)
      ..lineTo(sx - r * 0.62, cy)
      ..lineTo(sx, cy + r)
      ..close();
    canvas.drawPath(
      leftFacet,
      Paint()..color = Color.lerp(theme.gold, Colors.white, 0.35)!,
    );

    // Right warm amber facet
    final rightFacet = Path()
      ..moveTo(sx, cy - r)
      ..lineTo(sx + r * 0.62, cy)
      ..lineTo(sx, cy + r)
      ..close();
    canvas.drawPath(rightFacet, Paint()..color = theme.gold);

    // Subtle crisp outline
    final outline = Path()
      ..moveTo(sx, cy - r)
      ..lineTo(sx + r * 0.62, cy)
      ..lineTo(sx, cy + r)
      ..lineTo(sx - r * 0.62, cy)
      ..close();
    canvas.drawPath(
      outline,
      Paint()
        ..color = Color.lerp(theme.gold, Colors.white, 0.55)!.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8 * scale,
    );
  }

  void _drawPowerUp(
    Canvas canvas,
    PowerUpItem pu,
    double sx,
    double sy,
    double scale,
  ) {
    final bob = sin(engine.time * 3.5 + pu.phase) * 3.5 * scale;
    final cy = sy + bob;
    final r = 12.5 * scale;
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
      Offset(sx + 2 * scale, cy + 3 * scale),
      r,
      Paint()
        ..color = Colors.black.withValues(alpha: theme.isLight ? 0.16 : 0.4)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5 * scale),
    );
    canvas.drawCircle(Offset(sx, cy), r, Paint()..color = theme.surface);
    canvas.drawCircle(
      Offset(sx, cy),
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
          color: theme.ink,
          fontSize: 11 * scale,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(sx - tp.width / 2, cy - tp.height / 2));
  }

  void _drawAimPreview(
    Canvas canvas,
    double scale,
    double Function(double) toScreenX,
    double Function(double) toScreenY,
  ) {
    // First-shot gentle hint before the player drags for the first time
    if (engine.state == GameState.playing &&
        !engine.hasShotOnce &&
        !engine.isAiming) {
      final pulse = 0.55 + 0.45 * sin(engine.time * 4.0);
      final tp = TextPainter(
        text: TextSpan(
          text: 'ÇEK VE BIRAK',
          style: TextStyle(
            color: theme.ink.withValues(alpha: 0.55 * pulse),
            fontSize: 11 * scale,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.2,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final hintX = toScreenX(engine.currentNode.x) - tp.width / 2;
      final hintY =
          toScreenY(engine.currentNode.y) + (engine.currentNode.captureRadius + 24) * scale;
      tp.paint(canvas, Offset(hintX, hintY));
      return;
    }

    if (!engine.hasValidAim) return;

    final power = engine.aimPower;
    final aimColor = Color.lerp(theme.accent, theme.primary, power)!;
    final orbScreen = Offset(toScreenX(engine.orbX), toScreenY(engine.orbY));

    // Elastic slingshot pull-back band from orb opposite to launch direction
    final speed = engine.aimLaunchSpeed;
    final dirX = engine.aimVx / speed;
    final dirY = engine.aimVy / speed;
    final bandLen = (24.0 + power * 58.0) * scale;
    final pullEnd = Offset(
      orbScreen.dx - dirX * bandLen,
      orbScreen.dy + dirY * bandLen, // screen Y is inverted
    );

    canvas.drawLine(
      orbScreen,
      pullEnd,
      Paint()
        ..color = aimColor.withValues(alpha: 0.45)
        ..strokeWidth = 3.2 * scale
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      pullEnd,
      (4.5 + power * 2.5) * scale,
      Paint()
        ..color = aimColor.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8 * scale,
    );

    // 12-dot curved trajectory arc with wall bounce prediction
    double px = engine.orbX;
    double py = engine.orbY;
    double vx = engine.aimVx;
    double vy = engine.aimVy;

    const double stepDt = 0.032;
    for (int i = 1; i <= 12; i++) {
      vy -= GameEngine.gravity * stepDt;
      px += vx * stepDt;
      py += vy * stepDt;
      if (px - engine.orbRadius < GameEngine.wallMargin) {
        px = GameEngine.wallMargin + engine.orbRadius;
        vx = vx.abs() * 0.94;
      } else if (px + engine.orbRadius >
          GameEngine.logicalWidth - GameEngine.wallMargin) {
        px = GameEngine.logicalWidth - GameEngine.wallMargin - engine.orbRadius;
        vx = -vx.abs() * 0.94;
      }
      final alpha = (0.92 - i * 0.065).clamp(0.14, 0.92);
      final dotR = (3.4 - i * 0.16) * scale;
      canvas.drawCircle(
        Offset(toScreenX(px), toScreenY(py)),
        dotR,
        Paint()..color = aimColor.withValues(alpha: alpha),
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
    final comboBoost = min(engine.combo, 8);
    final maxL = (engine.isFever ? 0.55 : 0.36) + comboBoost * 0.03;
    final style = trailStyles[
            engine.profile.selectedTrailIdx.clamp(0, trailStyles.length - 1)]
        .type;

    for (int i = 1; i < engine.trail.length; i++) {
      final p0 = engine.trail[i - 1];
      final p1 = engine.trail[i];
      final t = (p1.life / maxL).clamp(0.0, 1.0);
      final w = engine.orbRadius * (1.45 + comboBoost * 0.10) * t * scale;
      if (w <= 0.4) continue;

      final s0 = Offset(toScreenX(p0.x), toScreenY(p0.y));
      final s1 = Offset(toScreenX(p1.x), toScreenY(p1.y));

      Color c = engine.isFever || engine.combo >= 5
          ? theme.gold
          : (engine.combo >= 3
              ? Color.lerp(theme.primary, theme.gold, t)!
              : Color.lerp(theme.ink, theme.accent, t)!);
      if (style == TrailStyleType.rainbow) {
        c = HSVColor.fromAHSV(1.0, (i * 18.0 + engine.time * 240) % 360, 0.78, 0.92)
            .toColor();
      } else if (style == TrailStyleType.lightning) {
        c = i.isEven ? theme.primary : theme.gold;
      }

      if (style == TrailStyleType.pixel) {
        canvas.drawRect(
          Rect.fromCenter(center: s1, width: w * 1.1, height: w * 1.1),
          Paint()..color = c.withValues(alpha: t * 0.5),
        );
      } else {
        // Silky translucent ink-and-gold ribbon segment
        canvas.drawLine(
          s0,
          s1,
          Paint()
            ..color = c.withValues(alpha: t * 0.42)
            ..strokeWidth = w
            ..strokeCap = StrokeCap.round,
        );
        // Inner luminous gold/coral filament
        canvas.drawLine(
          s0,
          s1,
          Paint()
            ..color = (engine.isFever ? Colors.white : theme.primary)
                .withValues(alpha: t * 0.35)
            ..strokeWidth = w * 0.32
            ..strokeCap = StrokeCap.round,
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

    // Shield ring
    if (engine.hasShield) {
      canvas.drawCircle(
        Offset(sx, sy),
        r * 1.85,
        Paint()
          ..color = theme.accent.withValues(alpha: 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0 * scale,
      );
    }

    // Soft tactile drop shadow
    canvas.drawCircle(
      Offset(sx + 2 * scale, sy + 4 * scale),
      r * 1.05,
      Paint()
        ..color = Colors.black.withValues(alpha: theme.isLight ? 0.2 : 0.45)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5 * scale),
    );

    // Warm radiant halo (scales dramatically with combo)
    final comboLvl = min(engine.combo, 8);
    final haloScale = 1.65 + comboLvl * 0.16;
    final haloColor = comboLvl >= 5 ? theme.gold : orbColor;
    canvas.drawCircle(
      Offset(sx, sy),
      r * haloScale,
      Paint()
        ..color = haloColor.withValues(alpha: (0.42 + comboLvl * 0.04).clamp(0.0, 0.78))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, (10 + comboLvl * 1.4) * scale),
    );

    // Spinning energy halo ring at combo >= 3
    if (engine.combo >= 3) {
      final spinR = r * (1.55 + 0.12 * sin(engine.time * 10));
      final spinRect = Rect.fromCircle(center: Offset(sx, sy), radius: spinR);
      final spinPaint = Paint()
        ..color = (engine.combo >= 5 ? theme.gold : theme.primary)
            .withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8 * scale
        ..strokeCap = StrokeCap.round;
      final a = engine.time * 5.0;
      canvas.drawArc(spinRect, a, 1.3, false, spinPaint);
      canvas.drawArc(spinRect, a + pi, 1.3, false, spinPaint);
    }

    // Apply fluid squash & stretch along motion heading
    final stretch = engine.orbStretch.clamp(0.72, 1.42);
    final squash = 1.0 / sqrt(stretch);
    canvas.save();
    canvas.translate(sx, sy);
    canvas.rotate(-engine.orbHeading);
    canvas.scale(stretch, squash);
    canvas.translate(-sx, -sy);

    if (skin == OrbSkinType.diamond) {
      final path = Path()
        ..moveTo(sx, sy - r * 1.25)
        ..lineTo(sx + r * 1.05, sy)
        ..lineTo(sx, sy + r * 1.25)
        ..lineTo(sx - r * 1.05, sy)
        ..close();
      canvas.drawPath(path, Paint()..color = orbColor);
      canvas.drawCircle(
        Offset(sx - r * 0.2, sy - r * 0.2),
        r * 0.38,
        Paint()..color = Colors.white.withValues(alpha: 0.9),
      );
    } else if (skin == OrbSkinType.star) {
      final path = Path();
      for (int i = 0; i < 8; i++) {
        final rad = i.isEven ? r * 1.32 : r * 0.55;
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
      canvas.drawCircle(Offset(sx, sy), r * 1.08, Paint()..color = theme.nodeBody);
      canvas.drawCircle(Offset(sx, sy), r * 0.82, Paint()..color = orbColor);
      canvas.drawCircle(
        Offset(sx - r * 0.2, sy - r * 0.2),
        r * 0.36,
        Paint()..color = Colors.white,
      );
    } else {
      final orbRect = Rect.fromCircle(center: Offset(sx, sy), radius: r);
      canvas.drawCircle(
        Offset(sx, sy),
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.35),
            radius: 0.95,
            colors: [
              Colors.white,
              Color.lerp(orbColor, Colors.white, 0.25)!,
              orbColor,
            ],
          ).createShader(orbRect),
      );
    }

    canvas.restore();
  }

  void _drawGlassWaveTide(
    Canvas canvas,
    Size size,
    double scale,
    double tideScreenY,
  ) {
    if (tideScreenY > size.height + 50) return;

    // Back translucent wave layer
    final backPath = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, tideScreenY - 4 * scale);
    for (double x = 0; x <= size.width; x += 14) {
      final wave = sin(x * 0.028 - engine.time * 3.2) * 7.0 * scale;
      backPath.lineTo(x, tideScreenY - 4 * scale + wave);
    }
    backPath
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(
      backPath,
      Paint()..color = theme.danger.withValues(alpha: 0.24),
    );

    // Front glass-coral wave layer
    final frontPath = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, tideScreenY);
    final crestPath = Path()..moveTo(0, tideScreenY);
    for (double x = 0; x <= size.width; x += 14) {
      final wave = sin(x * 0.036 + engine.time * 4.4) * 5.5 * scale;
      frontPath.lineTo(x, tideScreenY + wave);
      crestPath.lineTo(x, tideScreenY + wave);
    }
    frontPath
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(
      frontPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            theme.danger.withValues(alpha: 0.62),
            theme.danger.withValues(alpha: 0.88),
          ],
        ).createShader(Rect.fromLTWH(0, tideScreenY - 12, size.width, 180)),
    );

    // Pearlescent white glass highlight along wave crest
    canvas.drawPath(
      crestPath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.78)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 * scale,
    );
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => true;
}
