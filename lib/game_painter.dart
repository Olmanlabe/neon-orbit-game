import 'dart:math';
import 'package:flutter/material.dart';
import 'game_engine.dart';
import 'skins_missions.dart';
import 'themes.dart';

class GamePainter extends CustomPainter {
  final GameEngine engine;
  final GameTheme theme;
  final Random _shakeRng = Random(42);

  GamePainter({
    required this.engine,
    required this.theme,
    super.repaint,
  });

  /// Fast zero-offscreen-pass soft radial glow / drop shadow replacement for MaskFilter.blur.
  void _drawSoftGlow(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
    double alpha,
  ) {
    if (radius <= 0.5 || alpha <= 0.005) return;
    final a = alpha.clamp(0.0, 1.0);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          stops: const [0.0, 0.5, 1.0],
          colors: [
            color.withValues(alpha: a),
            color.withValues(alpha: a * 0.42),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  /// Crisp 4-point diamond star flare used across Yıldız Cilası (★) effects.
  void _drawFourPointStar(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
    double alpha, {
    double angle = 0.0,
  }) {
    if (radius <= 0.4 || alpha <= 0.01) return;
    final a = alpha.clamp(0.0, 1.0);
    final inner = radius * 0.24;
    final path = Path();
    for (int i = 0; i < 8; i++) {
      final rad = i.isEven ? radius : inner;
      final theta = angle + i * (pi / 4);
      final px = center.dx + cos(theta) * rad;
      final py = center.dy + sin(theta) * rad;
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: a));
  }

  /// ★ Yıldız Cilalı Tema: gentle drifting golden-prismatic 4-point constellation glints.
  void _drawStarPolishedSky(Canvas canvas, Size size, double scale) {
    const goldColor = Color(0xFFFFE082);
    const prismColor = Color(0xFFA5F3FC);
    final parallax = engine.camY * 0.12 * scale;
    for (int i = 0; i < 16; i++) {
      final rx = ((i * 73 + 19) % 94 + 3) / 100.0;
      final baseY = ((i * 137 + 41) % 100) / 100.0 * (size.height + 120);
      final sy = ((baseY + parallax * (0.45 + (i % 3) * 0.25)) % (size.height + 120)) - 60;
      final sx = rx * size.width;
      final twinkle = 0.30 + 0.70 * (0.5 + 0.5 * sin(engine.time * (2.1 + (i % 4) * 0.65) + i * 1.9));
      final starR = (3.4 + (i % 3) * 2.1) * scale * (0.75 + 0.25 * twinkle);
      final col = i % 3 == 0 ? prismColor : goldColor;
      final pt = Offset(sx, sy);
      _drawSoftGlow(canvas, pt, starR * 2.2, col, (theme.isLight ? 0.16 : 0.24) * twinkle);
      _drawFourPointStar(
        canvas,
        pt,
        starR,
        col,
        (theme.isLight ? 0.55 : 0.78) * twinkle,
        angle: engine.time * 0.18 * (i.isEven ? 1 : -1),
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / GameEngine.logicalWidth;
    final logicalH = size.height / scale;
    engine.logicalHeight = logicalH;

    double toScreenX(double wx) => wx * scale;
    double toScreenY(double wy) => size.height * 0.72 - (wy - engine.camY) * scale;

    // 1. Altitude-evolving Studio / Theme background gradient (Atmosfer -> Yörünge -> Nebula -> Derin Uzay -> Tekillik)
    final bgRect = Offset.zero & size;
    final altitudeFrac = ((engine.camY - 120.0) / 8200.0).clamp(0.0, 1.0);
    final feverPulse =
        engine.isFever ? (0.08 + 0.05 * sin(engine.time * 10)) : 0.0;
    final slowTint = engine.slowMoTimeLeft > 0 ? 0.07 : 0.0;

    // Multi-stage sky evolution as player climbs higher (respects Light & Dark themes)
    final Color altTopTarget;
    final Color altBotTarget;
    if (altitudeFrac < 0.45) {
      final f = altitudeFrac / 0.45;
      altTopTarget = Color.lerp(
        theme.bgTop,
        theme.isLight
            ? Color.lerp(theme.bgTop, theme.secondary, 0.14)!
            : Color.lerp(theme.bgTop, const Color(0xFF0E1328), 0.45)!,
        f,
      )!;
      altBotTarget = Color.lerp(
        theme.bgBottom,
        theme.isLight
            ? Color.lerp(theme.bgBottom, theme.accent, 0.10)!
            : Color.lerp(theme.bgBottom, theme.secondary, 0.10)!,
        f,
      )!;
    } else {
      final f = ((altitudeFrac - 0.45) / 0.55).clamp(0.0, 1.0);
      final midTop = theme.isLight
          ? Color.lerp(theme.bgTop, theme.secondary, 0.14)!
          : Color.lerp(theme.bgTop, const Color(0xFF0E1328), 0.45)!;
      final midBot = theme.isLight
          ? Color.lerp(theme.bgBottom, theme.accent, 0.10)!
          : Color.lerp(theme.bgBottom, theme.secondary, 0.10)!;
      altTopTarget = Color.lerp(
        midTop,
        theme.isLight
            ? Color.lerp(theme.bgTop, const Color(0xFF312E81), 0.22)!
            : const Color(0xFF06040E),
        f,
      )!;
      altBotTarget = Color.lerp(
        midBot,
        theme.isLight
            ? Color.lerp(theme.bgBottom, theme.secondary, 0.18)!
            : Color.lerp(const Color(0xFF140B29), theme.gold, 0.08)!,
        f,
      )!;
    }

    final topColor = Color.lerp(
      Color.lerp(altTopTarget, theme.gold, feverPulse)!,
      theme.isLight ? const Color(0xFFE4E7F2) : const Color(0xFF1A1E33),
      slowTint,
    )!;
    final bottomColor =
        Color.lerp(altBotTarget, theme.primary, feverPulse * 0.45)!;

    canvas.drawRect(
      bgRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [topColor, bottomColor],
        ).createShader(bgRect),
    );

    // Subtle Nebula / Deep Space parallax cosmic wisps above 2800m
    if (altitudeFrac > 0.28) {
      final nebAlpha = ((altitudeFrac - 0.28) / 0.72).clamp(0.0, 1.0) *
          (theme.isLight ? 0.11 : 0.18);
      final driftY1 = (size.height * 0.28 + (engine.camY * 0.04) % size.height);
      final driftY2 = (size.height * 0.68 + (engine.camY * 0.025) % size.height);
      _drawSoftGlow(
        canvas,
        Offset(size.width * 0.22, driftY1 % (size.height + 240) - 120),
        195 * scale,
        theme.secondary,
        nebAlpha,
      );
      _drawSoftGlow(
        canvas,
        Offset(size.width * 0.80, driftY2 % (size.height + 240) - 120),
        175 * scale,
        theme.gold,
        nebAlpha * 0.78,
      );
    }

    canvas.save();
    // Dynamic camera zoom centered around the play focal area
    if ((engine.camZoom - 1.0).abs() > 0.0005) {
      final zx = size.width * 0.5;
      final zy = size.height * 0.58;
      canvas.translate(zx, zy);
      canvas.scale(engine.camZoom, engine.camZoom);
      canvas.translate(-zx, -zy);
    }
    if (engine.shakeIntensity > 0.2) {
      final dx = (_shakeRng.nextDouble() * 2 - 1) * engine.shakeIntensity * scale;
      final dy = (_shakeRng.nextDouble() * 2 - 1) * engine.shakeIntensity * scale;
      canvas.translate(dx, dy);
    }

    // 2. Theme-specific Atmosphere (evolves subtly with altitude)
    _drawStudioAtmosphere(canvas, size, scale, logicalH, altitudeFrac);

    // 2a. Star-Polished Theme (★ Yıldız Cilalı Tema): twinkling golden-prismatic starfield
    if (engine.isThemePolished) {
      _drawStarPolishedSky(canvas, size, scale);
    }

    // 2b. Purely visual Cosmic Events (Solar Eclipse / Meteor Shower / Cosmic Aurora — zero gameplay impact)
    if (engine.activeVisualEvent != VisualCosmicEvent.none &&
        engine.visualEventIntensity > 0.005) {
      _drawVisualCosmicEvent(canvas, size, scale);
    }

    // 3. Record line
    if (engine.state != GameState.menu && engine.bestHeight > 50) {
      final ry = toScreenY(engine.bestHeight);
      if (ry > -30 && ry < size.height + 30) {
        _drawRecordLine(canvas, size, scale, ry);
      }
    }

    // 4. Clean architectural side rails
    _drawWalls(canvas, size, scale);

    // 5. Shockwaves (custom impact styles)
    final impactStyle = impactStyles[
            engine.profile.selectedImpactIdx.clamp(0, impactStyles.length - 1)]
        .type;
    for (final sw in engine.shockwaves) {
      _drawShockwave(
        canvas,
        sw,
        toScreenX(sw.x),
        toScreenY(sw.y),
        scale,
        impactStyle,
      );
    }

    // 6. Tactile Nodes (custom node designs + kinetic recoil)
    final nodeStyle = nodeStyles[
            engine.profile.selectedNodeIdx.clamp(0, nodeStyles.length - 1)]
        .type;
    for (final node in engine.nodes) {
      if (node.shattered) continue;
      final sy = toScreenY(node.y + node.recoilY);
      if (sy < -150 || sy > size.height + 150) continue;
      _drawNode(canvas, node, toScreenX(node.x + node.recoilX), sy, scale, nodeStyle);
    }

    // 6b. Portals (linked entry & exit rings)
    for (final p in engine.portals) {
      final sy1 = toScreenY(p.entryY);
      final sy2 = toScreenY(p.exitY);
      if ((sy1 < -120 && sy2 < -120) ||
          (sy1 > size.height + 120 && sy2 > size.height + 120)) {
        continue;
      }
      _drawPortalPair(
        canvas,
        p,
        toScreenX(p.entryX),
        sy1,
        toScreenX(p.exitX),
        sy2,
        scale,
      );
    }

    // 6c. Bronze Bumpers
    for (final b in engine.bumpers) {
      final sy = toScreenY(b.y);
      if (sy < -80 || sy > size.height + 80) continue;
      _drawBumper(canvas, b, toScreenX(b.x), sy, scale);
    }

    // 6d. Breakable Glass Barriers
    for (final g in engine.barriers) {
      if (g.broken) continue;
      final sy = toScreenY(g.y);
      if (sy < -60 || sy > size.height + 60) continue;
      _drawGlassBarrier(canvas, g, toScreenX(g.x), sy, scale);
    }

    // 6e. Deep-Space Meteors (telegraph warning line & fiery comet)
    for (final m in engine.meteors) {
      if (m.destroyed) continue;
      _drawSpaceMeteor(canvas, m, scale, toScreenX, toScreenY);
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

    // 9. Slingshot drag-aim trajectory & bowstring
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
          ..color = theme.primary.withValues(alpha: a * 0.22)
          ..strokeWidth = 6.5 * scale
          ..strokeCap = StrokeCap.round,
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

    // 10. Trail & Tactile Orb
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

    // 12. Rising Gama Radyasyonu Wave (Classic, Daily & Hardcore, never in Tutorial)
    if (engine.state != GameState.menu &&
        !engine.isTutorial &&
        (engine.mode == GameMode.classic ||
            engine.mode == GameMode.daily ||
            engine.mode == GameMode.hardcore)) {
      _drawGlassWaveTide(canvas, size, scale, toScreenY(engine.tideY));
    }

    // 13. Floating Feedback Texts (crisp pop-in bounce + smooth ease-out fade)
    for (final ft in engine.floatingTexts) {
      final frac = (ft.life / ft.maxLife).clamp(0.0, 1.0);
      final elapsed = 1.0 - frac;
      double popScale = 1.0;
      if (elapsed < 0.16) {
        final t = elapsed / 0.16;
        popScale = 0.72 + 0.38 * sin(t * pi * 0.72);
      } else if (elapsed < 0.28) {
        final t = (elapsed - 0.16) / 0.12;
        popScale = 1.08 - 0.08 * t;
      }
      final alpha = frac > 0.38
          ? 1.0
          : pow(frac / 0.38, 1.35).toDouble().clamp(0.0, 1.0);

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
      canvas.save();
      canvas.translate(toScreenX(ft.x), toScreenY(ft.y));
      canvas.scale(popScale, popScale);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    canvas.restore();

    // 14. 5x+ Flow State subtle breathing golden edge vignette (zero blur passes!)
    if (engine.flowIntensity > 0.02 && engine.state == GameState.playing) {
      final breath = 0.72 + 0.28 * sin(engine.time * 4.2);
      final edgeA = 0.17 * engine.flowIntensity * breath;
      final edgeW = size.width * 0.14;
      final leftRect = Rect.fromLTWH(0, 0, edgeW, size.height);
      final rightRect = Rect.fromLTWH(size.width - edgeW, 0, edgeW, size.height);
      canvas.drawRect(
        leftRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [theme.gold.withValues(alpha: edgeA), Colors.transparent],
          ).createShader(leftRect),
      );
      canvas.drawRect(
        rightRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerRight,
            end: Alignment.centerLeft,
            colors: [theme.gold.withValues(alpha: edgeA), Colors.transparent],
          ).createShader(rightRect),
      );
    }

    // 15. Personal Record breakthrough golden top glow sweep
    if (engine.recordBannerTimer > 0 && engine.state == GameState.playing) {
      final t = (engine.recordBannerTimer / 1.9).clamp(0.0, 1.0);
      final flashA = sin(t * pi) * 0.24;
      final topRect = Rect.fromLTWH(0, 0, size.width, size.height * 0.16);
      canvas.drawRect(
        topRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [theme.gold.withValues(alpha: flashA), Colors.transparent],
          ).createShader(topRect),
      );
    }

    // 15b. Cosmic Altitude Layer transition pill (YÖRÜNGE / NEBULA / DERİN UZAY / TEKİLLİK)
    if (engine.altitudeBannerTimer > 0 && engine.state == GameState.playing) {
      final frac = (engine.altitudeBannerTimer / 2.4).clamp(0.0, 1.0);
      final alpha = frac > 0.82
          ? ((1.0 - frac) / 0.18).clamp(0.0, 1.0)
          : (frac < 0.22 ? (frac / 0.22).clamp(0.0, 1.0) : 1.0);
      final slideY = (1.0 - alpha) * -10.0 * scale;
      final label = '${engine.altitudeBannerTitle}  ·  ${engine.altitudeBannerSub}';
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: theme.ink.withValues(alpha: 0.90 * alpha),
            fontSize: 11.5 * scale,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.2,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final pillW = tp.width + 28 * scale;
      final pillH = 26 * scale;
      final pillRect = Rect.fromLTWH(
        (size.width - pillW) / 2,
        size.height * 0.175 + slideY,
        pillW,
        pillH,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(pillRect, Radius.circular(13 * scale)),
        Paint()..color = theme.surface.withValues(alpha: 0.84 * alpha),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(pillRect, Radius.circular(13 * scale)),
        Paint()
          ..color = theme.gold.withValues(alpha: 0.45 * alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1 * scale,
      );
      tp.paint(
        canvas,
        Offset(
          (size.width - tp.width) / 2,
          pillRect.top + (pillH - tp.height) / 2,
        ),
      );
    }

    // 15c. Purely Visual Cosmic Event announcement pill (GÜNEŞ TUTULMASI / YILDIZ YAĞMURU / KUZEY IŞIKLARI)
    if (engine.visualEventBannerTimer > 0 &&
        engine.altitudeBannerTimer <= 0 &&
        engine.state == GameState.playing &&
        engine.visualEventLabel.isNotEmpty) {
      final frac = (engine.visualEventBannerTimer / 2.8).clamp(0.0, 1.0);
      final alpha = frac > 0.84
          ? ((1.0 - frac) / 0.16).clamp(0.0, 1.0)
          : (frac < 0.22 ? (frac / 0.22).clamp(0.0, 1.0) : 1.0);
      final slideY = (1.0 - alpha) * -8.0 * scale;
      final label = '✦  ${engine.visualEventLabel}';
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: theme.ink.withValues(alpha: 0.88 * alpha),
            fontSize: 11.0 * scale,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.0,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final pillW = tp.width + 26 * scale;
      final pillH = 25 * scale;
      final pillRect = Rect.fromLTWH(
        (size.width - pillW) / 2,
        size.height * 0.175 + slideY,
        pillW,
        pillH,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(pillRect, Radius.circular(12.5 * scale)),
        Paint()..color = theme.surface.withValues(alpha: 0.80 * alpha),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(pillRect, Radius.circular(12.5 * scale)),
        Paint()
          ..color = theme.accent.withValues(alpha: 0.45 * alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0 * scale,
      );
      tp.paint(
        canvas,
        Offset(
          (size.width - tp.width) / 2,
          pillRect.top + (pillH - tp.height) / 2,
        ),
      );
    }

    // 16. Rising tide proximity danger pulse along bottom edge (soft 3-stop falloff)
    if (engine.tideDangerIntensity > 0.04 &&
        engine.state == GameState.playing &&
        !engine.isTutorial) {
      final pulse = 0.68 + 0.32 * sin(engine.time * 7.5);
      final dangerA = 0.22 * engine.tideDangerIntensity * pulse;
      final botH = size.height * 0.20;
      final botRect = Rect.fromLTWH(0, size.height - botH, size.width, botH);
      canvas.drawRect(
        botRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            stops: const [0.0, 0.45, 1.0],
            colors: [
              theme.danger.withValues(alpha: dangerA),
              theme.danger.withValues(alpha: dangerA * 0.35),
              Colors.transparent,
            ],
          ).createShader(botRect),
      );
    }

    // 17. Sprint final 10 seconds breathing urgency pulse along top & bottom edges
    if (engine.mode == GameMode.sprint &&
        engine.state == GameState.playing &&
        !engine.isTutorial &&
        engine.sprintTimeLeft <= 10.0 &&
        engine.sprintTimeLeft > 0.0) {
      final urgency = ((10.0 - engine.sprintTimeLeft) / 10.0).clamp(0.0, 1.0);
      final pulse = 0.52 + 0.48 * sin(engine.time * (6.2 + urgency * 4.8));
      final edgeA = (0.09 + 0.14 * urgency) * pulse;
      final edgeH = size.height * 0.12;
      final topRect = Rect.fromLTWH(0, 0, size.width, edgeH);
      final botRect = Rect.fromLTWH(0, size.height - edgeH, size.width, edgeH);
      canvas.drawRect(
        topRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [theme.danger.withValues(alpha: edgeA), Colors.transparent],
          ).createShader(topRect),
      );
      canvas.drawRect(
        botRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [theme.danger.withValues(alpha: edgeA), Colors.transparent],
          ).createShader(botRect),
      );
    }

    // 18. High-speed vertical edge speed lines during strong launches & Super Boost
    if (!engine.isOrbiting && engine.state == GameState.playing) {
      final spd = sqrt(engine.orbVx * engine.orbVx + engine.orbVy * engine.orbVy);
      if (spd > 680.0) {
        final t = ((spd - 680.0) / 360.0).clamp(0.0, 1.0);
        final lineCol = engine.isFever ? theme.gold : theme.ink;
        final streakPaint = Paint()
          ..color = lineCol.withValues(alpha: (0.09 + 0.16 * t))
          ..strokeWidth = (1.1 + 0.6 * t) * scale
          ..strokeCap = StrokeCap.round;
        final scroll = engine.time * (920.0 + 540.0 * t);
        for (int i = 0; i < 10; i++) {
          final isLeft = i.isEven;
          final lane = (i ~/ 2);
          final xOff = (8.0 + lane * 8.5) * scale;
          final x = isLeft ? xOff : size.width - xOff;
          final len = (36.0 + (i % 3) * 26.0) * scale * (0.7 + 0.5 * t);
          final y = ((scroll + i * 173.0) % (size.height + len)) - len;
          canvas.drawLine(Offset(x, y), Offset(x, y + len), streakPaint);
        }
      }
    }
  }

  void _drawStudioAtmosphere(
    Canvas canvas,
    Size size,
    double scale,
    double logicalH,
    double altitudeFrac,
  ) {
    // Diagonal studio light shafts gently shifting angle as altitude climbs
    canvas.save();
    canvas.translate(size.width * 0.15, -size.height * 0.1);
    canvas.rotate(-0.52 + altitudeFrac * 0.26);
    for (int i = 0; i < 3; i++) {
      final left = i * 135.0 * scale;
      final w = (58.0 + (i % 2) * 34.0) * scale;
      final rect = Rect.fromLTWH(left, -100, w, size.height * 1.8);
      Color shaftColor = theme.isLight ? Colors.white : theme.accent;
      double shaftAlpha = theme.isLight ? 0.30 : 0.05;
      if (theme.atmosphere == ThemeAtmosphere.prism) {
        shaftColor = HSVColor.fromAHSV(
          1.0,
          (i * 90.0 + engine.time * 28.0) % 360,
          0.65,
          1.0,
        ).toColor();
        shaftAlpha = theme.isLight ? 0.14 : 0.08;
      } else if (theme.atmosphere == ThemeAtmosphere.royalGold) {
        shaftColor = theme.gold;
        shaftAlpha = theme.isLight ? 0.12 : 0.07;
      }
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

    // Aurora curtains for Aurora Borealis
    if (theme.atmosphere == ThemeAtmosphere.aurora) {
      for (int band = 0; band < 2; band++) {
        final baseY = size.height * (0.24 + band * 0.26);
        final path = Path()..moveTo(0, baseY);
        for (double x = 0; x <= size.width; x += 24) {
          final y = baseY +
              sin(x * 0.015 + engine.time * (0.8 + band * 0.4) + band) *
                  28 *
                  scale;
          path.lineTo(x, y);
        }
        final bandColor = band == 0 ? theme.primary : theme.secondary;
        final baseAlpha = theme.isLight ? 0.08 : 0.09;
        canvas.drawPath(
          path,
          Paint()
            ..color = bandColor.withValues(alpha: baseAlpha * 0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 68 * scale,
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = bandColor.withValues(alpha: baseAlpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 34 * scale,
        );
      }
    }

    // Parallax architectural lines (and vertical grid lines for grid atmosphere)
    final linePaint = Paint()
      ..color = theme.ink.withValues(alpha: theme.isLight ? 0.045 : 0.055)
      ..strokeWidth = 1.0;

    final spacing = theme.atmosphere == ThemeAtmosphere.grid ? 75.0 : 110.0;
    final offsetY = (engine.camY * 0.22) % spacing;
    for (double wy = -spacing; wy < logicalH + spacing; wy += spacing) {
      final sy = size.height - (wy - offsetY) * scale;
      canvas.drawLine(
        Offset(28 * scale, sy),
        Offset(size.width - 28 * scale, sy),
        linePaint,
      );
    }
    if (theme.atmosphere == ThemeAtmosphere.grid) {
      for (double wx = 80; wx < GameEngine.logicalWidth; wx += 80) {
        canvas.drawLine(
          Offset(wx * scale, 0),
          Offset(wx * scale, size.height),
          linePaint,
        );
      }
    }

    // Ambient specks / drifting petals / golden bokeh
    for (final star in engine.stars) {
      final syRaw = (star.y - engine.camY * star.speed) % (logicalH + 100);
      final sy = size.height -
          ((syRaw < 0 ? syRaw + logicalH + 100 : syRaw) - 50) * scale;
      final driftX = theme.atmosphere == ThemeAtmosphere.petals
          ? sin(engine.time * 1.4 + star.y) * 14 * scale
          : 0.0;
      final sx = star.x * scale + driftX;
      final shimmer = 0.5 + 0.5 * sin(engine.time * 2.2 + star.x);

      if (theme.atmosphere == ThemeAtmosphere.petals) {
        canvas.save();
        canvas.translate(sx, sy);
        canvas.rotate(engine.time * 0.9 + star.x);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: star.size * 3.4 * scale,
            height: star.size * 1.7 * scale,
          ),
          Paint()
            ..color = theme.primary.withValues(alpha: star.alpha * 0.26 * shimmer),
        );
        canvas.restore();
      } else if (theme.atmosphere == ThemeAtmosphere.royalGold) {
        canvas.drawCircle(
          Offset(sx, sy),
          star.size * 2.4 * scale,
          Paint()..color = theme.gold.withValues(alpha: star.alpha * 0.14 * shimmer),
        );
        canvas.drawCircle(
          Offset(sx, sy),
          star.size * 1.2 * scale,
          Paint()..color = theme.gold.withValues(alpha: star.alpha * 0.28 * shimmer),
        );
      } else if (theme.atmosphere == ThemeAtmosphere.chronos) {
        final col = (star.x.toInt().isEven) ? theme.gold : theme.primary;
        canvas.drawCircle(
          Offset(sx, sy),
          star.size * 2.2 * scale,
          Paint()..color = col.withValues(alpha: star.alpha * 0.14 * shimmer),
        );
        canvas.drawCircle(
          Offset(sx, sy),
          star.size * 1.15 * scale,
          Paint()..color = Colors.white.withValues(alpha: star.alpha * 0.45 * shimmer),
        );
      } else if (theme.atmosphere == ThemeAtmosphere.prism) {
        final col = HSVColor.fromAHSV(
          1.0,
          (star.x * 2 + engine.time * 40) % 360,
          0.75,
          1.0,
        ).toColor();
        canvas.drawCircle(
          Offset(sx, sy),
          star.size * 1.3 * scale,
          Paint()..color = col.withValues(alpha: star.alpha * 0.38 * shimmer),
        );
      } else {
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

    // Exclusive Mythic Kozmik Kronos background: monumental rotating celestial astrolabe
    if (theme.atmosphere == ThemeAtmosphere.chronos) {
      final cx = size.width * 0.5;
      final cy = size.height * 0.44;
      final c = Offset(cx, cy);
      final baseR = size.width * 0.44;
      final a1 = engine.time * 0.14;
      final a2 = -engine.time * 0.22;
      final alphaBase = theme.isLight ? 0.15 : 0.22;

      _drawSoftGlow(canvas, c, baseR * 1.25, theme.primary, alphaBase * 0.45);
      _drawSoftGlow(canvas, c, baseR * 0.85, theme.gold, alphaBase * 0.40);

      // Outer golden chronograph dial + 12 celestial hour ticks
      canvas.drawCircle(
        c,
        baseR,
        Paint()
          ..color = theme.gold.withValues(alpha: alphaBase)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2 * scale,
      );
      for (int i = 0; i < 12; i++) {
        final a = a1 + i * (2 * pi / 12);
        final inner = i % 3 == 0 ? 0.88 : 0.94;
        canvas.drawLine(
          Offset(cx + cos(a) * baseR * inner, cy + sin(a) * baseR * inner),
          Offset(cx + cos(a) * baseR * 1.03, cy + sin(a) * baseR * 1.03),
          Paint()
            ..color = (i % 3 == 0 ? theme.gold : theme.primary)
                .withValues(alpha: alphaBase * (i % 3 == 0 ? 1.5 : 0.9))
            ..strokeWidth = (i % 3 == 0 ? 1.8 : 1.0) * scale
            ..strokeCap = StrokeCap.round,
        );
      }
      // Counter-rotating cyan meridian arcs
      final arcPaint = Paint()
        ..color = theme.primary.withValues(alpha: alphaBase * 1.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3 * scale
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: baseR * 0.74),
        a2,
        pi * 1.15,
        false,
        arcPaint,
      );
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: baseR * 0.52),
        a1 * 1.6,
        pi * 1.35,
        false,
        Paint()
          ..color = theme.secondary.withValues(alpha: alphaBase)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1 * scale
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _drawShockwave(
    Canvas canvas,
    Shockwave sw,
    double sx,
    double sy,
    double scale,
    ImpactStyleType style,
  ) {
    final alpha = (sw.life / sw.maxLife).clamp(0.0, 1.0);
    final r = sw.radius * scale;
    final center = Offset(sx, sy);
    final strokeW = (2.4 * alpha + 0.7) * scale;
    final p = Paint()
      ..color = sw.color.withValues(alpha: alpha * 0.78)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW;

    if (engine.isImpactPolished) {
      // ★ Yıldız Cilalı Efekt: radiant golden diamond ring & 8 shimmering star rays
      canvas.drawPath(
        _polygonPath(sx, sy, r * 1.12, 8, engine.time * 1.4),
        Paint()
          ..color = const Color(0xFFFFE082).withValues(alpha: alpha * 0.52)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4 * scale,
      );
      for (int k = 0; k < 4; k++) {
        final a = engine.time * 1.2 + k * (pi / 2);
        _drawFourPointStar(
          canvas,
          Offset(sx + cos(a) * r, sy + sin(a) * r),
          (5.5 * alpha + 1.5) * scale,
          const Color(0xFFFFF3B0),
          alpha * 0.88,
          angle: a,
        );
      }
    }

    switch (style) {
      case ImpactStyleType.hexPulse:
        canvas.drawPath(_polygonPath(sx, sy, r, 6, engine.time * 1.1), p);
        canvas.drawPath(
          _polygonPath(sx, sy, r * 0.72, 6, -engine.time * 1.0),
          Paint()
            ..color = theme.gold.withValues(alpha: alpha * 0.65)
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW * 0.68,
        );
        break;
      case ImpactStyleType.starburst:
        final path = Path();
        for (int i = 0; i < 16; i++) {
          final rad = i.isEven ? r : r * 0.66;
          final a = i * pi / 8 + engine.time * 0.9;
          final px = sx + cos(a) * rad;
          final py = sy + sin(a) * rad;
          if (i == 0) {
            path.moveTo(px, py);
          } else {
            path.lineTo(px, py);
          }
        }
        path.close();
        canvas.drawPath(path, p);
        canvas.drawCircle(
          center,
          r * 0.48,
          Paint()
            ..color = Colors.white.withValues(alpha: alpha * 0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW * 0.55,
        );
        break;
      case ImpactStyleType.doubleResonance:
        canvas.drawCircle(center, r, p);
        canvas.drawCircle(
          center,
          r * 0.74,
          Paint()
            ..color = theme.gold.withValues(alpha: alpha * 0.75)
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW * 0.8,
        );
        canvas.drawCircle(
          center,
          r * 0.48,
          Paint()
            ..color = Colors.white.withValues(alpha: alpha * 0.6)
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW * 0.5,
        );
        for (int i = 0; i < 4; i++) {
          final a = i * pi / 2 + engine.time * 3.2;
          canvas.drawCircle(
            Offset(sx + cos(a) * r * 0.74, sy + sin(a) * r * 0.74),
            2.4 * scale,
            Paint()..color = Colors.white.withValues(alpha: alpha),
          );
        }
        break;
      case ImpactStyleType.supernovaRays:
        canvas.drawCircle(
          center,
          r,
          Paint()
            ..color = sw.color.withValues(alpha: alpha * 0.24)
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW * 3.4,
        );
        canvas.drawCircle(center, r, p);
        canvas.drawCircle(
          center,
          r * 0.68,
          Paint()
            ..color = theme.gold.withValues(alpha: alpha * 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW * 0.75,
        );
        for (int i = 0; i < 12; i++) {
          final a = i * (2 * pi / 12) + engine.time * 0.8;
          final inner = i.isEven ? 0.56 : 0.72;
          final outer = i.isEven ? 1.18 : 1.02;
          canvas.drawLine(
            Offset(sx + cos(a) * r * inner, sy + sin(a) * r * inner),
            Offset(sx + cos(a) * r * outer, sy + sin(a) * r * outer),
            Paint()
              ..color = (i.isEven ? theme.gold : Colors.white)
                  .withValues(alpha: alpha * 0.88)
              ..strokeWidth = (i.isEven ? 2.0 : 1.2) * scale
              ..strokeCap = StrokeCap.round,
          );
        }
        break;
      case ImpactStyleType.eclipseBurst:
        // Outer eclipse halo
        canvas.drawCircle(
          center,
          r * 1.04,
          Paint()
            ..color = const Color(0xFF8B5CF6).withValues(alpha: alpha * 0.28)
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW * 3.8,
        );
        // Primary golden eclipse ring
        canvas.drawCircle(
          center,
          r,
          Paint()
            ..color = theme.gold.withValues(alpha: alpha * 0.95)
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW * 1.25,
        );
        // Counter-expanding crimson-gold inner ring
        canvas.drawCircle(
          center,
          r * 0.64,
          Paint()
            ..color = const Color(0xFFF43F5E).withValues(alpha: alpha * 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW * 0.9,
        );
        // 12 radial starlight spears
        for (int i = 0; i < 12; i++) {
          final a = i * (2 * pi / 12) + engine.time * 0.9;
          final inner = i.isEven ? 0.50 : 0.68;
          final outer = i.isEven ? 1.24 : 1.06;
          final p0 = Offset(sx + cos(a) * r * inner, sy + sin(a) * r * inner);
          final p1 = Offset(sx + cos(a) * r * outer, sy + sin(a) * r * outer);
          canvas.drawLine(
            p0,
            p1,
            Paint()
              ..color = (i.isEven ? theme.gold : Colors.white)
                  .withValues(alpha: alpha * 0.92)
              ..strokeWidth = (i.isEven ? 2.2 : 1.3) * scale
              ..strokeCap = StrokeCap.round,
          );
          if (i.isEven) {
            canvas.drawCircle(
              p1,
              2.2 * scale,
              Paint()..color = Colors.white.withValues(alpha: alpha * 0.9),
            );
          }
        }
        break;
      case ImpactStyleType.galacticNova:
        // Kronos Mührü: 4 rotating golden astrolabe arcs + counter-rotating cyan octagram + 12 dial ticks + 4 compass needles
        final rotA = engine.time * 1.65;
        final rotB = -engine.time * 1.25;
        // Soft cyan-gold celestial aura
        canvas.drawCircle(
          center,
          r * 1.02,
          Paint()
            ..color = const Color(0xFF00F0FF).withValues(alpha: alpha * 0.22)
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW * 3.4,
        );
        // 4 segmented golden astrolabe sweep arcs
        final arcPaint = Paint()
          ..color = theme.gold.withValues(alpha: alpha * 0.96)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW * 1.35
          ..strokeCap = StrokeCap.round;
        for (int k = 0; k < 4; k++) {
          final startA = rotA + k * (pi / 2);
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: r),
            startA,
            pi * 0.34,
            false,
            arcPaint,
          );
        }
        // Counter-rotating cyan octagram (two nested rotated squares)
        final octPaint = Paint()
          ..color = const Color(0xFF00F0FF).withValues(alpha: alpha * 0.82)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.25 * scale;
        canvas.drawPath(_polygonPath(sx, sy, r * 0.78, 4, rotB), octPaint);
        canvas.drawPath(
          _polygonPath(sx, sy, r * 0.78, 4, rotB + pi / 4),
          Paint()
            ..color = theme.gold.withValues(alpha: alpha * 0.62)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.05 * scale,
        );
        // 12 precision chronograph tick marks on the expanding ring
        for (int i = 0; i < 12; i++) {
          final a = rotA * 0.5 + i * (2 * pi / 12);
          final isQ = i % 3 == 0;
          canvas.drawLine(
            Offset(sx + cos(a) * r * (isQ ? 0.82 : 0.90),
                sy + sin(a) * r * (isQ ? 0.82 : 0.90)),
            Offset(sx + cos(a) * r * (isQ ? 1.12 : 1.04),
                sy + sin(a) * r * (isQ ? 1.12 : 1.04)),
            Paint()
              ..color = (isQ ? Colors.white : theme.gold)
                  .withValues(alpha: alpha * (isQ ? 0.95 : 0.72))
              ..strokeWidth = (isQ ? 1.8 : 1.0) * scale
              ..strokeCap = StrokeCap.round,
          );
        }
        // 4 cardinal diamond compass arrowheads shooting outward
        for (int k = 0; k < 4; k++) {
          final a = rotA + k * (pi / 2) + pi * 0.17;
          final tip = Offset(sx + cos(a) * r * 1.22, sy + sin(a) * r * 1.22);
          canvas.drawPath(
            _polygonPath(tip.dx, tip.dy, 4.2 * scale, 4, a),
            Paint()..color = Colors.white.withValues(alpha: alpha * 0.95),
          );
        }
        break;
      case ImpactStyleType.classicRing:
        canvas.drawCircle(center, r, p);
        break;
    }
  }

  Path _polygonPath(double cx, double cy, double r, int sides, double rot) {
    final path = Path();
    for (int i = 0; i < sides; i++) {
      final a = rot + i * (2 * pi / sides);
      final x = cx + cos(a) * r;
      final y = cy + sin(a) * r;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    return path;
  }

  void _drawRecordLine(Canvas canvas, Size size, double scale, double ry) {
    final dist = (engine.bestHeight - engine.orbY).abs();
    final prox = engine.passedRecordLine
        ? 0.0
        : (1.0 - (dist / 300.0)).clamp(0.0, 1.0);
    final pulse = 0.65 + 0.35 * sin(engine.time * 6.5);
    final lineCol = Color.lerp(theme.accent, theme.gold, prox)!;

    if (prox > 0.05) {
      canvas.drawLine(
        Offset(22 * scale, ry),
        Offset(size.width - 22 * scale, ry),
        Paint()
          ..color = theme.gold.withValues(alpha: 0.16 * prox * pulse)
          ..strokeWidth = (6.0 + 3.0 * prox) * scale
          ..strokeCap = StrokeCap.round,
      );
    }

    final p = Paint()
      ..color = lineCol.withValues(alpha: 0.70 + 0.25 * prox)
      ..strokeWidth = (1.3 + 0.8 * prox) * scale
      ..strokeCap = StrokeCap.round;
    const dash = 8.0;
    for (double x = 22 * scale;
        x < size.width - 22 * scale;
        x += dash * 2 * scale) {
      canvas.drawLine(Offset(x, ry), Offset(x + dash * scale, ry), p);
    }
    final tp = TextPainter(
      text: TextSpan(
        text: prox > 0.25
            ? '★ REKOR ${engine.bestScore}'
            : 'REKOR ${engine.bestScore}',
        style: TextStyle(
          color: lineCol,
          fontSize: (10.0 + 1.0 * prox) * scale,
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
    NodeStyleType nodeStyle,
  ) {
    final isCurrent = node == engine.currentNode && engine.isOrbiting;
    final capR = node.currentCaptureRadius(engine.time) * scale;
    final orbR = node.orbitRadius * scale;
    final discR = capR * 0.68 * node.scaleSpring;
    final perfR = node.perfectRadius * scale * node.scaleSpring;
    final center = Offset(sx, sy);

    if (engine.isNodePolished) {
      // ★ Yıldız Cilalı Düğüm: rotating golden filigree orbit ring + 4 compass star glints
      final filR = orbR * 1.14;
      canvas.drawCircle(
        center,
        filR,
        Paint()
          ..color = const Color(0xFFFFD166).withValues(alpha: isCurrent ? 0.50 : 0.24)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (isCurrent ? 1.5 : 1.0) * scale,
      );
      final baseAng = engine.time * (isCurrent ? 0.95 : 0.45) + node.index * 0.7;
      for (int k = 0; k < 4; k++) {
        final a = baseAng + k * (pi / 2);
        _drawFourPointStar(
          canvas,
          Offset(sx + cos(a) * filR, sy + sin(a) * filR),
          (isCurrent ? 4.8 : 3.2) * scale,
          const Color(0xFFFFE599),
          isCurrent ? 0.90 : 0.50,
          angle: a,
        );
      }
    }

    // Architectural glide rail for horizontally drifting nodes
    if (node.moveAmp > 5.0) {
      final leftX = (node.baseX - node.moveAmp) * scale;
      final rightX = (node.baseX + node.moveAmp) * scale;
      final railPaint = Paint()
        ..color = theme.ink.withValues(alpha: 0.16)
        ..strokeWidth = 1.2 * scale
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(leftX, sy), Offset(rightX, sy), railPaint);
      canvas.drawCircle(Offset(leftX, sy), 2.2 * scale,
          Paint()..color = theme.accent.withValues(alpha: 0.45));
      canvas.drawCircle(Offset(rightX, sy), 2.2 * scale,
          Paint()..color = theme.accent.withValues(alpha: 0.45));
    }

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

    if (node.isBinary) {
      final bary = Offset(
        sx - (node.x + node.recoilX - node.binaryCenterX) * scale,
        sy + (node.y + node.recoilY - node.binaryCenterY) * scale,
      );
      canvas.drawCircle(
        bary,
        node.binaryOrbitR * scale,
        Paint()
          ..color = theme.gold.withValues(alpha: 0.10)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0 * scale,
      );
      canvas.drawCircle(
        bary,
        2.8 * scale,
        Paint()..color = theme.gold.withValues(alpha: 0.36),
      );
    }

    Color ringAccent = theme.accent;
    if (node.type == NodeType.boss || node.type == NodeType.treasure) {
      ringAccent = theme.gold;
    } else if (node.type == NodeType.boost) {
      ringAccent = const Color(0xFF18C991);
    } else if (node.type == NodeType.gravity) {
      ringAccent = const Color(0xFF7C5CFC);
    } else if (node.type == NodeType.repulsor) {
      ringAccent = const Color(0xFF38BDF8);
    } else if (node.type == NodeType.pulsar) {
      ringAccent = node.isPulsarPeak ? theme.gold : const Color(0xFF22D3EE);
    } else if (node.type == NodeType.fragile) {
      ringAccent = const Color(0xFFF97316);
    } else if (node.type == NodeType.reverse) {
      ringAccent = theme.primary;
    } else if (node.type == NodeType.timed) {
      ringAccent = const Color(0xFFE86A24);
    }

    if (node.type == NodeType.treasure && !node.visited) {
      final glowPulse = 0.78 + 0.22 * sin(engine.time * 4.5);
      _drawSoftGlow(
        canvas,
        center,
        capR * 1.48,
        theme.gold,
        0.34 * glowPulse,
      );
    }

    if (node.type == NodeType.boost && !node.boostUsed) {
      final glowPulse = 0.72 + 0.28 * sin(engine.time * 5.8);
      _drawSoftGlow(
        canvas,
        center,
        capR * 1.42,
        ringAccent,
        0.30 * glowPulse,
      );
    }

    // Pulsar rhythmic electromagnetic pulse wave + peak sweet-spot halo
    if (node.type == NodeType.pulsar) {
      final pWaveR = capR * (0.68 + 0.96 * node.pulsarPhase);
      final pAlpha = (1.0 - node.pulsarPhase).clamp(0.0, 1.0);
      canvas.drawCircle(
        center,
        pWaveR,
        Paint()
          ..color = (node.isPulsarPeak ? theme.gold : const Color(0xFF22D3EE))
              .withValues(alpha: pAlpha * 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (node.isPulsarPeak ? 2.6 : 1.5) * scale,
      );
      if (node.isPulsarPeak) {
        _drawSoftGlow(canvas, center, capR * 1.55, theme.gold, 0.34);
      }
    }

    // Universal outer gravitational / anti-gravity field slightly beyond the capture ring
    final bool isPullingOrb =
        !engine.isOrbiting && engine.activeGravityNode == node;
    final double pullAmt = isPullingOrb ? engine.activeGravityStrength : 0.0;
    final double fieldR = engine.gravityFieldRadiusFor(node) * scale;
    final Color fieldCol = (node.type == NodeType.gravity ||
            node.type == NodeType.repulsor)
        ? ringAccent
        : (isPullingOrb ? theme.primary : theme.ink);

    if (isPullingOrb) {
      _drawSoftGlow(
        canvas,
        center,
        fieldR * 1.04,
        fieldCol,
        0.11 + 0.12 * pullAmt,
      );
    } else if (node.type == NodeType.gravity || node.type == NodeType.repulsor) {
      _drawSoftGlow(
        canvas,
        center,
        fieldR * 0.96,
        ringAccent,
        0.09,
      );
    }

    // Repulsor outward animated ripple + 4 outward chevron cues
    if (node.type == NodeType.repulsor) {
      final repWave = (engine.time * 0.85) % 1.0;
      final repR = capR * 0.85 + (fieldR - capR * 0.85) * repWave;
      canvas.drawCircle(
        center,
        repR,
        Paint()
          ..color = ringAccent.withValues(alpha: (1.0 - repWave) * 0.34)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4 * scale,
      );
      final chevPaint = Paint()
        ..color = ringAccent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3 * scale
        ..strokeCap = StrokeCap.round;
      for (int i = 0; i < 4; i++) {
        final a = i * pi / 2 + pi / 4;
        final cr = (capR + fieldR) * 0.5;
        final tip = Offset(sx + cos(a) * (cr + 4 * scale), sy + sin(a) * (cr + 4 * scale));
        final w1 = Offset(sx + cos(a - 0.12) * (cr - 3 * scale), sy + sin(a - 0.12) * (cr - 3 * scale));
        final w2 = Offset(sx + cos(a + 0.12) * (cr - 3 * scale), sy + sin(a + 0.12) * (cr - 3 * scale));
        canvas.drawLine(w1, tip, chevPaint);
        canvas.drawLine(w2, tip, chevPaint);
      }
    }

    canvas.drawCircle(
      center,
      fieldR * (node.type == NodeType.gravity
          ? (0.96 + 0.04 * sin(engine.time * 3.5))
          : (1.0 + 0.015 * sin(engine.time * 2.4 + node.index))),
      Paint()
        ..color = fieldCol.withValues(
          alpha: isPullingOrb
              ? (0.20 + 0.24 * pullAmt)
              : ((node.type == NodeType.gravity || node.type == NodeType.repulsor)
                  ? 0.22
                  : (theme.isLight ? 0.085 : 0.11)),
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = (isPullingOrb ? 1.5 : 0.95) * scale,
    );

    if (isPullingOrb) {
      final orbPos = Offset(
        sx + (engine.orbX - (node.x + node.recoilX)) * scale,
        sy - (engine.orbY - (node.y + node.recoilY)) * scale,
      );
      canvas.drawLine(
        orbPos,
        center,
        Paint()
          ..color = fieldCol.withValues(alpha: 0.16 + 0.26 * pullAmt)
          ..strokeWidth = (1.2 + 0.8 * pullAmt) * scale
          ..strokeCap = StrokeCap.round,
      );
    }

    // Outer precision dashed capture ring (gently rotates on active node)
    _drawDashedCircle(
      canvas,
      center,
      capR,
      Paint()
        ..color = (isCurrent ? theme.primary : theme.ink)
            .withValues(alpha: isCurrent ? 0.48 : 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (isCurrent ? 1.25 : 1.1) * scale,
      dashCount: 32,
      phase: isCurrent ? -engine.time * 0.42 * engine.orbitDir : 0.0,
    );

    // 4 architectural cardinal ticks
    final tickPaint = Paint()
      ..color = theme.ink.withValues(alpha: 0.24)
      ..strokeWidth = 1.1 * scale;
    for (int i = 0; i < 4; i++) {
      final a = i * pi / 2;
      canvas.drawLine(
        Offset(sx + cos(a) * (capR + 2 * scale), sy + sin(a) * (capR + 2 * scale)),
        Offset(sx + cos(a) * (capR + 7 * scale), sy + sin(a) * (capR + 7 * scale)),
        tickPaint,
      );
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

    // Soft ambient drop shadow beneath tactile disc (zero-blur-pass radial shader)
    _drawSoftGlow(
      canvas,
      Offset(sx + 3.5 * scale, sy + 6.0 * scale),
      discR * 1.24,
      Colors.black,
      theme.isLight ? 0.22 : 0.48,
    );

    // Matte obsidian/ceramic disc body (hexagonal for hexSeal, circular otherwise)
    final double tremorX = (node.type == NodeType.fragile && node.fragileCrack > 0.1)
        ? sin(engine.time * 52.0) * 1.4 * node.fragileCrack * scale
        : 0.0;
    final bodyCenter = Offset(sx + tremorX, sy);
    final discRect = Rect.fromCircle(center: bodyCenter, radius: discR);
    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(theme.nodeBody, Colors.white, 0.12)!,
          theme.nodeBody,
          Color.lerp(theme.nodeBody, Colors.black, 0.25)!,
        ],
      ).createShader(discRect);

    final bezelPaint = Paint()
      ..color = ringAccent.withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (node.type == NodeType.boss ? 3.2 : 2.1) * scale;

    if (nodeStyle == NodeStyleType.hexSeal) {
      final hex = _polygonPath(bodyCenter.dx, bodyCenter.dy, discR * 1.05, 6, pi / 6);
      canvas.drawPath(hex, bodyPaint);
      canvas.drawPath(hex, bezelPaint);
      final innerHex = _polygonPath(bodyCenter.dx, bodyCenter.dy, discR * 0.78, 6, pi / 6);
      canvas.drawPath(
        innerHex,
        Paint()
          ..color = ringAccent.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0 * scale,
      );
    } else {
      canvas.drawCircle(bodyCenter, discR, bodyPaint);
      canvas.drawCircle(bodyCenter, discR, bezelPaint);
    }

    // Fragile crystalline fracture lines across the disc body
    if (node.type == NodeType.fragile) {
      final crackAlpha = (0.38 + node.fragileCrack * 0.62).clamp(0.0, 1.0);
      final crackPaint = Paint()
        ..color = Color.lerp(ringAccent, Colors.white, node.fragileCrack * 0.5)!
            .withValues(alpha: crackAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (1.1 + node.fragileCrack * 0.9) * scale
        ..strokeCap = StrokeCap.round;
      for (int c = 0; c < 4; c++) {
        final a = c * pi / 2 + 0.35;
        final mid = Offset(
          bodyCenter.dx + cos(a + 0.18) * discR * 0.46,
          bodyCenter.dy + sin(a + 0.18) * discR * 0.46,
        );
        final end = Offset(
          bodyCenter.dx + cos(a) * discR * (0.68 + node.fragileCrack * 0.26),
          bodyCenter.dy + sin(a) * discR * (0.68 + node.fragileCrack * 0.26),
        );
        canvas.drawLine(bodyCenter, mid, crackPaint);
        canvas.drawLine(mid, end, crackPaint);
      }
    }

    // Node style filigree details (escalating craftsmanship & motion by tier)
    switch (nodeStyle) {
      case NodeStyleType.watchwork:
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
        break;
      case NodeStyleType.compass:
        final wobble = sin(engine.time * 2.2 + node.index) * 0.12;
        for (int i = 0; i < 4; i++) {
          final a = i * pi / 2 + wobble;
          final tip = Offset(sx + cos(a) * discR * 0.92, sy + sin(a) * discR * 0.92);
          final left = Offset(
              sx + cos(a + 0.25) * perfR * 0.9, sy + sin(a + 0.25) * perfR * 0.9);
          final right = Offset(
              sx + cos(a - 0.25) * perfR * 0.9, sy + sin(a - 0.25) * perfR * 0.9);
          final p = Path()
            ..moveTo(tip.dx, tip.dy)
            ..lineTo(left.dx, left.dy)
            ..lineTo(right.dx, right.dy)
            ..close();
          canvas.drawPath(
            p,
            Paint()
              ..color = (i == 0 ? theme.primary : ringAccent)
                  .withValues(alpha: 0.86),
          );
        }
        break;
      case NodeStyleType.clockGear:
        final dir = node.index.isEven ? 1.0 : -1.0;
        final rot = engine.time * 0.85 * dir;
        final toothPaint = Paint()
          ..color = ringAccent.withValues(alpha: 0.88)
          ..strokeWidth = 3.2 * scale
          ..strokeCap = StrokeCap.butt;
        for (int i = 0; i < 12; i++) {
          final a = rot + i * (2 * pi / 12);
          canvas.drawLine(
            Offset(sx + cos(a) * (discR - 1 * scale), sy + sin(a) * (discR - 1 * scale)),
            Offset(sx + cos(a) * (discR + 4.8 * scale), sy + sin(a) * (discR + 4.8 * scale)),
            toothPaint,
          );
        }
        // Inner counter-rotating escapement wheel
        canvas.drawCircle(
          center,
          discR * 0.62,
          Paint()
            ..color = theme.gold.withValues(alpha: 0.68)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2 * scale,
        );
        for (int i = 0; i < 6; i++) {
          final a = -rot * 1.6 + i * (pi / 3);
          canvas.drawLine(
            center,
            Offset(sx + cos(a) * discR * 0.62, sy + sin(a) * discR * 0.62),
            Paint()
              ..color = theme.gold.withValues(alpha: 0.58)
              ..strokeWidth = 1.1 * scale,
          );
        }
        break;
      case NodeStyleType.mandala:
        final bloom = 0.92 + 0.14 * sin(engine.time * 2.4 + node.index);
        final petalPaint = Paint()
          ..color = theme.gold.withValues(alpha: 0.68)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2 * scale;
        for (int i = 0; i < 8; i++) {
          final a = i * pi / 4 + engine.time * 0.32;
          canvas.save();
          canvas.translate(
            sx + cos(a) * discR * 0.46 * bloom,
            sy + sin(a) * discR * 0.46 * bloom,
          );
          canvas.rotate(a);
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset.zero,
              width: discR * 0.60 * bloom,
              height: discR * 0.26,
            ),
            petalPaint,
          );
          canvas.restore();
        }
        break;
      case NodeStyleType.astrolabe:
        final rot1 = engine.time * 0.95;
        final rot2 = -engine.time * 1.35;
        final rot3 = engine.time * 1.9;
        final ap1 = Paint()
          ..color = theme.gold.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.35 * scale
          ..strokeCap = StrokeCap.round;
        final ap2 = Paint()
          ..color = theme.primary.withValues(alpha: 0.78)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2 * scale
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: discR * 0.84),
          rot1,
          pi * 1.38,
          false,
          ap1,
        );
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: discR * 0.64),
          rot2,
          pi * 1.24,
          false,
          ap2,
        );
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: discR * 0.44),
          rot3,
          pi * 1.15,
          false,
          ap1,
        );
        canvas.drawCircle(
          Offset(sx + cos(rot1) * discR * 0.84, sy + sin(rot1) * discR * 0.84),
          2.8 * scale,
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(
          Offset(sx + cos(rot2) * discR * 0.64, sy + sin(rot2) * discR * 0.64),
          2.4 * scale,
          Paint()..color = theme.gold,
        );
        break;
      case NodeStyleType.hexSeal:
        canvas.drawPath(
          _polygonPath(sx, sy, discR * 0.70, 6, engine.time * 0.45),
          Paint()
            ..color = theme.gold.withValues(alpha: 0.65)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2 * scale,
        );
        break;
      case NodeStyleType.celestialSeal:
        final t1 = engine.time * 0.55;
        final t2 = -engine.time * 0.85;
        // Counter-rotating double octagram sacred seal
        canvas.drawPath(
          _polygonPath(sx, sy, discR * 0.86, 4, t1),
          Paint()
            ..color = theme.gold.withValues(alpha: 0.78)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.35 * scale,
        );
        canvas.drawPath(
          _polygonPath(sx, sy, discR * 0.86, 4, t1 + pi / 4),
          Paint()
            ..color = theme.gold.withValues(alpha: 0.52)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.15 * scale,
        );
        canvas.drawPath(
          _polygonPath(sx, sy, discR * 0.62, 8, t2),
          Paint()
            ..color = ringAccent.withValues(alpha: 0.65)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1 * scale,
        );
        // 8 golden compass needles + 4 orbiting astral jewels
        for (int i = 0; i < 8; i++) {
          final a = t1 + i * (pi / 4);
          final len = i.isEven ? 0.96 : 0.78;
          canvas.drawLine(
            Offset(sx + cos(a) * discR * 0.48, sy + sin(a) * discR * 0.48),
            Offset(sx + cos(a) * discR * len, sy + sin(a) * discR * len),
            Paint()
              ..color = (i.isEven ? theme.gold : Colors.white)
                  .withValues(alpha: 0.85)
              ..strokeWidth = (i.isEven ? 1.5 : 1.0) * scale
              ..strokeCap = StrokeCap.round,
          );
          if (i.isEven) {
            canvas.drawCircle(
              Offset(sx + cos(a) * discR * 0.92, sy + sin(a) * discR * 0.92),
              2.2 * scale,
              Paint()..color = theme.gold,
            );
          }
        }
        break;
      case NodeStyleType.grandChronograph:
        // Grand Celestial Chronograph: 12 golden hour ticks, counter-rotating cyan filigree & live sweeping clock hands!
        final minA = engine.time * 1.45;
        final hrA = engine.time * 0.24;
        for (int i = 0; i < 12; i++) {
          final a = i * (2 * pi / 12);
          final isQ = i % 3 == 0;
          canvas.drawLine(
            Offset(sx + cos(a) * discR * (isQ ? 0.72 : 0.80),
                sy + sin(a) * discR * (isQ ? 0.72 : 0.80)),
            Offset(sx + cos(a) * discR * 0.93, sy + sin(a) * discR * 0.93),
            Paint()
              ..color = (isQ ? theme.gold : const Color(0xFF38BDF8))
                  .withValues(alpha: isQ ? 0.95 : 0.65)
              ..strokeWidth = (isQ ? 1.8 : 1.0) * scale
              ..strokeCap = StrokeCap.round,
          );
        }
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: discR * 0.64),
          -engine.time * 1.1,
          pi * 1.35,
          false,
          Paint()
            ..color = const Color(0xFF00F0FF).withValues(alpha: 0.78)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.35 * scale
            ..strokeCap = StrokeCap.round,
        );
        // Live sweeping Hour & Minute golden hands
        canvas.drawLine(
          center,
          Offset(sx + cos(hrA) * discR * 0.46, sy + sin(hrA) * discR * 0.46),
          Paint()
            ..color = theme.gold
            ..strokeWidth = 2.2 * scale
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawLine(
          center,
          Offset(sx + cos(minA) * discR * 0.72, sy + sin(minA) * discR * 0.72),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.95)
            ..strokeWidth = 1.5 * scale
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(
          Offset(sx + cos(minA) * discR * 0.72, sy + sin(minA) * discR * 0.72),
          2.0 * scale,
          Paint()..color = const Color(0xFF00F0FF),
        );
        break;
    }

    // Inner concentric ring & center cap
    canvas.drawCircle(
      center,
      perfR,
      Paint()
        ..color = ringAccent.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3 * scale,
    );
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

    if (node.type == NodeType.boost && !node.boostUsed) {
      final bob = sin(engine.time * 6.0) * 2.2 * scale;
      final cp = Paint()
        ..color = ringAccent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 * scale
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      for (int k = 0; k < 2; k++) {
        final cy = center.dy + (k * 6.0 - 2.5) * scale - bob;
        final w = 6.2 * scale;
        final h = 4.2 * scale;
        final chev = Path()
          ..moveTo(center.dx - w, cy + h)
          ..lineTo(center.dx, cy - h * 0.6)
          ..lineTo(center.dx + w, cy + h);
        canvas.drawPath(chev, cp);
      }
    }

    // Luminous Vermilion-Coral Laser Hazard Arcs
    if (node.shieldStarts.isNotEmpty && !node.smashed) {
      final shieldR = capR + 2.5 * scale;
      final rect = Rect.fromCircle(center: center, radius: shieldR);
      final shieldGlow = Paint()
        ..color = theme.danger.withValues(alpha: 0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10.5 * scale
        ..strokeCap = StrokeCap.round;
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
    double phase = 0.0,
  }) {
    final step = (2 * pi) / dashCount;
    final sweep = step * 0.52;
    final rect = Rect.fromCircle(center: center, radius: radius);
    for (int i = 0; i < dashCount; i++) {
      canvas.drawArc(rect, phase + i * step, sweep, false, paint);
    }
  }

  void _drawShard(
    Canvas canvas,
    EnergyShard sh,
    double sx,
    double sy,
    double scale,
  ) {
    if (sh.spawnScale <= 0.02) return;
    final bob = sin(engine.time * 3.8 + sh.phase) * 3.0 * scale;
    final cy = sy + bob;
    final r = 9.0 * scale * sh.spawnScale;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(sx + 2 * scale, cy + r + 3 * scale),
        width: r * 1.25,
        height: r * 0.42,
      ),
      Paint()..color = Colors.black.withValues(alpha: theme.isLight ? 0.12 : 0.25),
    );

    final leftFacet = Path()
      ..moveTo(sx, cy - r)
      ..lineTo(sx - r * 0.62, cy)
      ..lineTo(sx, cy + r)
      ..close();
    canvas.drawPath(
      leftFacet,
      Paint()..color = Color.lerp(theme.gold, Colors.white, 0.35)!,
    );

    final rightFacet = Path()
      ..moveTo(sx, cy - r)
      ..lineTo(sx + r * 0.62, cy)
      ..lineTo(sx, cy + r)
      ..close();
    canvas.drawPath(rightFacet, Paint()..color = theme.gold);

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
    final r = 13.5 * scale;
    Color col;
    switch (pu.type) {
      case PowerUpType.magnet:
        col = theme.gold;
        break;
      case PowerUpType.shield:
        col = theme.primary;
        break;
      case PowerUpType.slowMo:
        col = theme.secondary;
        break;
    }

    // Subtle breathing aura & pulsing outer ring so power-ups pop cleanly
    final pulse = 0.5 + 0.5 * sin(engine.time * 4.2 + pu.phase);
    _drawSoftGlow(
      canvas,
      Offset(sx, cy),
      r * (1.75 + 0.25 * pulse),
      col,
      theme.isLight ? 0.16 + 0.08 * pulse : 0.22 + 0.10 * pulse,
    );
    canvas.drawCircle(
      Offset(sx, cy),
      r * (1.24 + 0.16 * pulse),
      Paint()
        ..color = col.withValues(alpha: (0.34 - 0.16 * pulse).clamp(0.08, 0.4))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * scale,
    );

    // Soft shadow & ceramic token base
    _drawSoftGlow(
      canvas,
      Offset(sx + 2 * scale, cy + 3 * scale),
      r * 1.25,
      Colors.black,
      theme.isLight ? 0.18 : 0.42,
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

    // Crisp vector icons instead of letters
    switch (pu.type) {
      case PowerUpType.shield:
        // Heraldic shield icon
        final s = r * 0.56;
        final shieldPath = Path()
          ..moveTo(sx, cy - s * 0.95)
          ..lineTo(sx + s * 0.82, cy - s * 0.55)
          ..lineTo(sx + s * 0.72, cy + s * 0.18)
          ..quadraticBezierTo(sx + s * 0.45, cy + s * 0.78, sx, cy + s * 1.0)
          ..quadraticBezierTo(
              sx - s * 0.45, cy + s * 0.78, sx - s * 0.72, cy + s * 0.18)
          ..lineTo(sx - s * 0.82, cy - s * 0.55)
          ..close();
        canvas.drawPath(
          shieldPath,
          Paint()..color = col.withValues(alpha: 0.22),
        );
        canvas.drawPath(
          shieldPath,
          Paint()
            ..color = col
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8 * scale
            ..strokeJoin = StrokeJoin.round,
        );
        break;

      case PowerUpType.magnet:
        // U-shaped horseshoe magnet icon
        final s = r * 0.48;
        final magPath = Path()
          ..moveTo(sx - s * 0.75, cy - s * 0.85)
          ..lineTo(sx - s * 0.75, cy + s * 0.1)
          ..arcToPoint(
            Offset(sx + s * 0.75, cy + s * 0.1),
            radius: Radius.circular(s * 0.75),
            clockwise: false,
          )
          ..lineTo(sx + s * 0.75, cy - s * 0.85);
        canvas.drawPath(
          magPath,
          Paint()
            ..color = col
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6 * scale
            ..strokeCap = StrokeCap.butt,
        );
        // Metallic magnet pole tips
        final tipPaint = Paint()
          ..color = theme.ink
          ..strokeWidth = 2.6 * scale
          ..strokeCap = StrokeCap.butt;
        canvas.drawLine(
          Offset(sx - s * 0.75, cy - s * 0.92),
          Offset(sx - s * 0.75, cy - s * 0.52),
          tipPaint,
        );
        canvas.drawLine(
          Offset(sx + s * 0.75, cy - s * 0.92),
          Offset(sx + s * 0.75, cy - s * 0.52),
          tipPaint,
        );
        break;

      case PowerUpType.slowMo:
        // Hourglass (kum saati) icon
        final s = r * 0.52;
        final glassPath = Path()
          ..moveTo(sx - s * 0.72, cy - s * 0.85)
          ..lineTo(sx + s * 0.72, cy - s * 0.85)
          ..lineTo(sx + s * 0.12, cy)
          ..lineTo(sx + s * 0.72, cy + s * 0.85)
          ..lineTo(sx - s * 0.72, cy + s * 0.85)
          ..lineTo(sx - s * 0.12, cy)
          ..close();
        canvas.drawPath(
          glassPath,
          Paint()..color = col.withValues(alpha: 0.22),
        );
        canvas.drawPath(
          glassPath,
          Paint()
            ..color = col
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.65 * scale
            ..strokeJoin = StrokeJoin.round,
        );
        // Top & bottom caps
        final capPaint = Paint()
          ..color = col
          ..strokeWidth = 2.0 * scale
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(sx - s * 0.85, cy - s * 0.85),
          Offset(sx + s * 0.85, cy - s * 0.85),
          capPaint,
        );
        canvas.drawLine(
          Offset(sx - s * 0.85, cy + s * 0.85),
          Offset(sx + s * 0.85, cy + s * 0.85),
          capPaint,
        );
        break;
    }
  }

  void _drawAimPreview(
    Canvas canvas,
    double scale,
    double Function(double) toScreenX,
    double Function(double) toScreenY,
  ) {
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
      final hintY = toScreenY(engine.currentNode.y) +
          (engine.currentNode.captureRadius + 24) * scale;
      tp.paint(canvas, Offset(hintX, hintY));
      return;
    }

    if (!engine.hasValidAim) return;

    final power = engine.aimPower;
    final aimColor = Color.lerp(theme.accent, theme.primary, power)!;
    final orbScreen = Offset(toScreenX(engine.orbX), toScreenY(engine.orbY));

    // Delicate tightening focus ring around the current node reflecting pull tension
    final nodeCenter = Offset(
      toScreenX(engine.currentNode.x + engine.currentNode.recoilX),
      toScreenY(engine.currentNode.y + engine.currentNode.recoilY),
    );
    final focusR = (engine.currentNode.captureRadius * (1.22 - power * 0.28)) * scale;
    canvas.drawCircle(
      nodeCenter,
      focusR,
      Paint()
        ..color = aimColor.withValues(alpha: 0.16 + power * 0.34)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (1.1 + power * 0.9) * scale,
    );

    final speed = engine.aimLaunchSpeed;
    final dirX = engine.aimVx / speed;
    final dirY = engine.aimVy / speed;
    final bandLen = (24.0 + power * 58.0) * scale;
    final pullEnd = Offset(
      orbScreen.dx - dirX * bandLen,
      orbScreen.dy + dirY * bandLen,
    );

    canvas.drawLine(
      orbScreen,
      pullEnd,
      Paint()
        ..color = aimColor.withValues(alpha: 0.16 + power * 0.10)
        ..strokeWidth = 6.2 * scale
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      orbScreen,
      pullEnd,
      Paint()
        ..color = aimColor.withValues(alpha: 0.56 + power * 0.18)
        ..strokeWidth = 2.4 * scale
        ..strokeCap = StrokeCap.round,
    );
    _drawSoftGlow(
      canvas,
      pullEnd,
      (11.0 + power * 4.5) * scale,
      aimColor,
      0.24 + power * 0.14,
    );
    canvas.drawCircle(
      pullEnd,
      (4.5 + power * 2.5) * scale,
      Paint()
        ..color = aimColor.withValues(alpha: 0.88)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8 * scale,
    );

    double px = engine.orbX;
    double py = engine.orbY;
    double vx = engine.aimVx;
    double vy = engine.aimVy;

    const double stepDt = 0.030;
    bool showedBounceMarker = false;
    for (int i = 1; i <= 14; i++) {
      final g = engine.applyNodeGravity(
        px,
        py,
        vx,
        vy,
        stepDt,
        ignoreNode: engine.currentNode,
      );
      vx = g.vx;
      vy = g.vy - engine.effectiveGravity * stepDt;
      px += vx * stepDt;
      py += vy * stepDt;

      bool bouncedHere = false;
      if (px - engine.orbRadius < GameEngine.wallMargin) {
        px = GameEngine.wallMargin + engine.orbRadius;
        vx = vx.abs() * 0.94;
        bouncedHere = true;
      } else if (px + engine.orbRadius >
          GameEngine.logicalWidth - GameEngine.wallMargin) {
        px = GameEngine.logicalWidth - GameEngine.wallMargin - engine.orbRadius;
        vx = -vx.abs() * 0.94;
        bouncedHere = true;
      }

      final dotPos = Offset(toScreenX(px), toScreenY(py));
      if (bouncedHere && !showedBounceMarker) {
        showedBounceMarker = true;
        // Crisp diamond spark marker on the wall bounce impact point
        final bPath = _polygonPath(dotPos.dx, dotPos.dy, 6.2 * scale, 4, 0);
        canvas.drawPath(
          bPath,
          Paint()..color = theme.gold.withValues(alpha: 0.92),
        );
        canvas.drawCircle(
          dotPos,
          10.5 * scale,
          Paint()
            ..color = theme.gold.withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4 * scale,
        );
      }

      Color dotColor = aimColor;
      if (g.pulledBy != null) {
        if (g.pulledBy!.type == NodeType.repulsor) {
          dotColor = const Color(0xFF38BDF8);
        } else if (g.pulledBy!.type == NodeType.gravity) {
          dotColor = const Color(0xFF7C5CFC);
        }
      }

      final alpha = (0.92 - i * 0.056).clamp(0.14, 0.92);
      final dotR = (3.4 - i * 0.14) * scale;
      canvas.drawCircle(
        dotPos,
        dotR * 2.1,
        Paint()..color = dotColor.withValues(alpha: alpha * 0.22),
      );
      canvas.drawCircle(
        dotPos,
        dotR,
        Paint()..color = dotColor.withValues(alpha: alpha),
      );
    }
  }

  /// Purely visual background Cosmic Events (zero gameplay/physics impact, zero blur).
  void _drawVisualCosmicEvent(Canvas canvas, Size size, double scale) {
    final intensity = engine.visualEventIntensity.clamp(0.0, 1.0);
    if (intensity <= 0.005) return;

    switch (engine.activeVisualEvent) {
      case VisualCosmicEvent.solarEclipse:
        // Subtle twilight darkening veil so the golden corona pops dramatically
        final veilColor =
            theme.isLight ? const Color(0xFF14182E) : const Color(0xFF04050C);
        canvas.drawRect(
          Offset.zero & size,
          Paint()
            ..color = veilColor.withValues(
              alpha: (theme.isLight ? 0.24 : 0.34) * intensity,
            ),
        );
        // Eclipsed Sun positioned in upper-right sky
        final cx = size.width * 0.76;
        final cy = size.height * 0.21;
        final center = Offset(cx, cy);
        final sunR = 38.0 * scale;
        final pulse = 0.92 + 0.08 * sin(engine.time * 2.6);

        // Wide outer golden-amber corona aura
        _drawSoftGlow(
          canvas,
          center,
          sunR * 3.4 * pulse,
          const Color(0xFFFFB84D),
          0.34 * intensity,
        );
        _drawSoftGlow(
          canvas,
          center,
          sunR * 1.95,
          const Color(0xFFFFE082),
          0.55 * intensity,
        );

        // 12 subtle radial corona streamers
        final rayPaint = Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 1.6 * scale;
        for (int i = 0; i < 12; i++) {
          final ang = i * (2 * pi / 12) + engine.time * 0.08;
          final len = sunR * (1.75 + 0.38 * sin(engine.time * 1.9 + i * 1.7));
          final p0 = Offset(cx + cos(ang) * sunR * 1.02, cy + sin(ang) * sunR * 1.02);
          final p1 = Offset(cx + cos(ang) * len, cy + sin(ang) * len);
          rayPaint.color =
              const Color(0xFFFFD57A).withValues(alpha: 0.32 * intensity);
          canvas.drawLine(p0, p1, rayPaint);
        }

        // Sharp blazing solar corona ring
        canvas.drawCircle(
          center,
          sunR * 1.05,
          Paint()
            ..color = const Color(0xFFFFF3C4).withValues(alpha: 0.92 * intensity)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6 * scale,
        );
        // Dark obsidian lunar disc eclipsing the sun
        canvas.drawCircle(
          center,
          sunR * 0.98,
          Paint()
            ..color = const Color(0xFF070811).withValues(alpha: 0.95 * intensity),
        );
        // "Diamond ring" solar flare glint at upper-left rim
        final glintPt = Offset(cx - sunR * 0.72, cy - sunR * 0.72);
        _drawSoftGlow(
          canvas,
          glintPt,
          19 * scale * pulse,
          Colors.white,
          0.78 * intensity,
        );
        canvas.drawCircle(
          glintPt,
          3.4 * scale,
          Paint()..color = Colors.white.withValues(alpha: 0.95 * intensity),
        );
        break;

      case VisualCosmicEvent.meteorShower:
        // 8 graceful staggered diagonal shooting stars streaking across the sky
        for (int i = 0; i < 8; i++) {
          final period = 1.65 + (i % 4) * 0.42;
          final phase = ((engine.time + i * 0.73) % period) / period;
          if (phase > 0.72) continue;
          final t = phase / 0.72;
          final fade = sin(t * pi).clamp(0.0, 1.0) * intensity;
          final startX = size.width * (0.18 + ((i * 37) % 80) / 100.0);
          final startY = size.height * (0.04 + ((i * 23) % 45) / 100.0);
          final travel = (135.0 + (i % 3) * 55.0) * scale;
          final headX = startX - t * travel * 0.72;
          final headY = startY + t * travel * 0.69;
          final tailLen = (48.0 + (i % 3) * 18.0) * scale * (0.6 + 0.4 * fade);
          final tailX = headX + tailLen * 0.72;
          final tailY = headY - tailLen * 0.69;
          final head = Offset(headX, headY);
          final tail = Offset(tailX, tailY);
          final starColor =
              i.isEven ? const Color(0xFFFFF1C1) : const Color(0xFFB8E8FF);
          canvas.drawLine(
            tail,
            head,
            Paint()
              ..shader = LinearGradient(
                colors: [
                  Colors.transparent,
                  starColor.withValues(alpha: 0.75 * fade),
                ],
              ).createShader(Rect.fromPoints(tail, head))
              ..strokeWidth = (1.6 + (i % 2) * 0.7) * scale
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawCircle(
            head,
            2.1 * scale,
            Paint()..color = Colors.white.withValues(alpha: 0.92 * fade),
          );
        }
        break;

      case VisualCosmicEvent.cosmicAurora:
        // 3 sweeping translucent northern-lights curtains undulating across upper sky
        final auroraColors = [
          const Color(0xFF2EE59D),
          const Color(0xFF38BDF8),
          const Color(0xFFA78BFA),
        ];
        final baseAlpha = (theme.isLight ? 0.16 : 0.24) * intensity;
        for (int b = 0; b < 3; b++) {
          final baseY = size.height * (0.14 + b * 0.095);
          final amp = (20.0 + b * 7.0) * scale;
          final path = Path();
          const steps = 16;
          for (int s = 0; s <= steps; s++) {
            final u = s / steps;
            final x = u * size.width;
            final y = baseY +
                sin(u * pi * 2.1 + engine.time * (0.75 + b * 0.18) + b * 1.4) *
                    amp +
                cos(u * pi * 1.3 - engine.time * 0.5 + b) * amp * 0.4;
            if (s == 0) {
              path.moveTo(x, y);
            } else {
              path.lineTo(x, y);
            }
          }
          final ribbonH = (56.0 + b * 14.0) * scale;
          for (int s = steps; s >= 0; s--) {
            final u = s / steps;
            final x = u * size.width;
            final y = baseY +
                ribbonH +
                sin(u * pi * 2.1 + engine.time * (0.75 + b * 0.18) + b * 1.4) *
                    amp *
                    0.85;
            path.lineTo(x, y);
          }
          path.close();
          canvas.drawPath(
            path,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  auroraColors[b].withValues(alpha: 0.0),
                  auroraColors[b].withValues(alpha: baseAlpha),
                  auroraColors[b].withValues(alpha: 0.0),
                ],
              ).createShader(
                Rect.fromLTWH(0, baseY - amp, size.width, ribbonH + amp * 2),
              ),
          );
        }
        break;

      case VisualCosmicEvent.none:
        break;
    }
  }

  void _drawSpaceMeteor(
    Canvas canvas,
    SpaceMeteor m,
    double scale,
    double Function(double) toScreenX,
    double Function(double) toScreenY,
  ) {
    final spd = sqrt(m.vx * m.vx + m.vy * m.vy);
    final dirX = spd > 1 ? m.vx / spd : 1.0;
    final dirY = spd > 1 ? -m.vy / spd : 0.0; // screen Y is inverted from world Y
    final travelAngle = atan2(dirY, dirX);
    final perpX = -dirY;
    final perpY = dirX;

    if (m.telegraphLeft > 0) {
      // Dramatic animated danger corridor with marching chevrons & closing lock-on ring
      final pulse = 0.55 + 0.45 * sin(engine.time * 24.0);
      final urgency = (1.0 - (m.telegraphLeft / 1.20)).clamp(0.0, 1.0);
      final p0 = Offset(toScreenX(m.startX), toScreenY(m.startY));
      final p1 = Offset(
        toScreenX(m.startX + m.vx * 2.1),
        toScreenY(m.startY + m.vy * 2.1),
      );
      // Wide translucent heat corridor showing exact giant asteroid width
      canvas.drawLine(
        p0,
        p1,
        Paint()
          ..color = const Color(0xFFFF3B20).withValues(alpha: (0.09 + 0.09 * urgency) * pulse)
          ..strokeWidth = m.radius * 2.0 * scale
          ..strokeCap = StrokeCap.round,
      );
      // Twin crimson border rails of the danger corridor
      final railHalf = m.radius * 0.96 * scale;
      final railPaint = Paint()
        ..color = const Color(0xFFFF6B35).withValues(alpha: 0.34 * pulse)
        ..strokeWidth = 1.4 * scale;
      canvas.drawLine(
        Offset(p0.dx + perpX * railHalf, p0.dy + perpY * railHalf),
        Offset(p1.dx + perpX * railHalf, p1.dy + perpY * railHalf),
        railPaint,
      );
      canvas.drawLine(
        Offset(p0.dx - perpX * railHalf, p0.dy - perpY * railHalf),
        Offset(p1.dx - perpX * railHalf, p1.dy - perpY * railHalf),
        railPaint,
      );

      // Animated marching chevron arrows flowing along the meteor's trajectory
      final chevronPaint = Paint()
        ..color = const Color(0xFFFFD166).withValues(alpha: (0.45 + 0.40 * urgency) * pulse)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4 * scale
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final totalDist = (p1 - p0).distance;
      final spacing = 64.0 * scale;
      final marchOffset = (engine.time * 185.0 * scale) % spacing;
      for (double d = marchOffset; d < totalDist; d += spacing) {
        final cx = p0.dx + dirX * d;
        final cy = p0.dy + dirY * d;
        final wing = 11.0 * scale;
        final back = 9.0 * scale;
        final path = Path()
          ..moveTo(cx - dirX * back + perpX * wing, cy - dirY * back + perpY * wing)
          ..lineTo(cx, cy)
          ..lineTo(cx - dirX * back - perpX * wing, cy - dirY * back - perpY * wing);
        canvas.drawPath(path, chevronPaint);
      }

      // Entry-edge impact beacon with shrinking lock-on countdown ring
      final edgeX = m.vx > 0
          ? toScreenX(GameEngine.wallMargin + 22)
          : toScreenX(GameEngine.logicalWidth - GameEngine.wallMargin - 22);
      final edgeT = m.vx.abs() > 1 ? ((edgeX - p0.dx) / (dirX * 1.0)) : 0.0;
      final edgeY = p0.dy + dirY * edgeT;
      final edgePos = Offset(edgeX, edgeY);
      _drawSoftGlow(
        canvas,
        edgePos,
        40 * scale,
        const Color(0xFFFF3B20),
        (0.45 + 0.30 * urgency) * pulse,
      );
      // Shrinking lock-on ring
      final ringR = (30.0 - 16.0 * urgency) * scale;
      canvas.drawCircle(
        edgePos,
        ringR,
        Paint()
          ..color = const Color(0xFFFF9F43).withValues(alpha: 0.85 * pulse)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4 * scale,
      );
      canvas.drawPath(
        _polygonPath(edgePos.dx, edgePos.dy, 11.0 * scale, 4, engine.time * 4.0),
        Paint()..color = const Color(0xFFFFE066).withValues(alpha: 0.96),
      );
      return;
    }

    // Active Massive Molten Deep-Space Asteroid
    final pos = Offset(toScreenX(m.x), toScreenY(m.y));
    final r = m.radius * scale;
    final flicker = 0.88 + 0.12 * sin(engine.time * 28.0);

    // 1. 3-Layer turbulent undulating plasma & fire wake (150*scale long!)
    final waveOffset = sin(engine.time * 18.0) * r * 0.22;
    final outerTailEnd = Offset(
      pos.dx - dirX * 155 * scale + perpX * waveOffset,
      pos.dy - dirY * 155 * scale + perpY * waveOffset,
    );
    canvas.drawLine(
      outerTailEnd,
      pos,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.transparent,
            const Color(0xFF9E1946).withValues(alpha: 0.28),
            const Color(0xFFE63928).withValues(alpha: 0.65),
          ],
        ).createShader(Rect.fromPoints(outerTailEnd, pos))
        ..strokeWidth = r * 2.35 * flicker
        ..strokeCap = StrokeCap.round,
    );
    final midTailEnd = Offset(
      pos.dx - dirX * 112 * scale - perpX * waveOffset * 0.65,
      pos.dy - dirY * 112 * scale - perpY * waveOffset * 0.65,
    );
    canvas.drawLine(
      midTailEnd,
      pos,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.transparent,
            const Color(0xFFFF5E1A).withValues(alpha: 0.68),
            const Color(0xFFFFB703).withValues(alpha: 0.92),
          ],
        ).createShader(Rect.fromPoints(midTailEnd, pos))
        ..strokeWidth = r * 1.48
        ..strokeCap = StrokeCap.round,
    );
    final coreTailEnd = Offset(
      pos.dx - dirX * 68 * scale,
      pos.dy - dirY * 68 * scale,
    );
    canvas.drawLine(
      coreTailEnd,
      pos,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.transparent,
            const Color(0xFFFFE066).withValues(alpha: 0.85),
            Colors.white.withValues(alpha: 0.96),
          ],
        ).createShader(Rect.fromPoints(coreTailEnd, pos))
        ..strokeWidth = r * 0.68
        ..strokeCap = StrokeCap.round,
    );

    // 2. 12 Animated trailing embers & tumbling molten rock debris chunks
    for (int i = 0; i < 12; i++) {
      final frac = ((engine.time * (3.6 + (i % 3) * 0.9) + i * 0.13) % 1.0);
      final dist = r * (1.1 + frac * 4.5);
      final lat = sin(i * 2.1 + engine.time * 8.5) * r * (0.45 + 0.55 * frac);
      final emberPos = Offset(
        pos.dx - dirX * dist + perpX * lat,
        pos.dy - dirY * dist + perpY * lat,
      );
      final emberR = ((i % 3 == 0 ? 4.4 : 2.9) - frac * 2.1) * scale;
      if (emberR > 0.45) {
        if (i % 3 == 0) {
          // Tumbling glowing rock debris diamond
          canvas.drawPath(
            _polygonPath(
              emberPos.dx,
              emberPos.dy,
              emberR,
              5,
              m.rotAngle * 1.6 + i,
            ),
            Paint()
              ..color = Color.lerp(
                const Color(0xFFFFB703),
                const Color(0xFF5A1812),
                frac,
              )!
                  .withValues(alpha: (1.0 - frac) * 0.92),
          );
        } else {
          canvas.drawCircle(
            emberPos,
            emberR,
            Paint()
              ..color = Color.lerp(
                const Color(0xFFFFF3B0),
                const Color(0xFFFF3B20),
                frac,
              )!
                  .withValues(alpha: (1.0 - frac) * 0.94),
          );
        }
      }
    }

    // 3. Intense radiant heat halo + double supersonic Mach shockwave bow-waves
    _drawSoftGlow(canvas, pos, r * 2.85 * flicker, const Color(0xFFFF4520), 0.52);
    _drawSoftGlow(canvas, pos, r * 1.65, const Color(0xFFFFB703), 0.38);
    // Outer Mach shock cone
    canvas.drawArc(
      Rect.fromCircle(center: pos, radius: r * (1.42 + 0.06 * sin(engine.time * 22.0))),
      travelAngle - 1.05,
      2.10,
      false,
      Paint()
        ..color = const Color(0xFFFF9F43).withValues(alpha: 0.58)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6 * scale
        ..strokeCap = StrokeCap.round,
    );
    // Inner incandescent plasma shockwave
    canvas.drawArc(
      Rect.fromCircle(center: pos, radius: r * 1.20),
      travelAngle - 0.92,
      1.84,
      false,
      Paint()
        ..color = const Color(0xFFFFF8D6).withValues(alpha: 0.92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.8 * scale
        ..strokeCap = StrokeCap.round,
    );

    // 4. 2 Orbiting superheated satellite rock fragments circling the giant asteroid
    for (int s = 0; s < 2; s++) {
      final satAng = -m.rotAngle * 1.45 + s * pi;
      final satPos = Offset(
        pos.dx + cos(satAng) * r * 1.32,
        pos.dy + sin(satAng) * r * 1.32,
      );
      canvas.drawPath(
        _polygonPath(satPos.dx, satPos.dy, 4.6 * scale, 5, m.rotAngle * 2.2),
        Paint()..color = const Color(0xFFFFB74D),
      );
    }

    // 5. Massive rotating 12-vertex jagged obsidian-basalt asteroid body
    const jagged = [
      1.06, 0.84, 1.10, 0.88, 1.03, 0.80,
      1.08, 0.90, 1.04, 0.82, 1.09, 0.87,
    ];
    final bodyPath = Path();
    for (int i = 0; i < jagged.length; i++) {
      final ang = m.rotAngle + i * (2 * pi / jagged.length);
      final vr = r * jagged[i];
      final vx = pos.dx + cos(ang) * vr;
      final vy = pos.dy + sin(ang) * vr;
      if (i == 0) {
        bodyPath.moveTo(vx, vy);
      } else {
        bodyPath.lineTo(vx, vy);
      }
    }
    bodyPath.close();

    // Volcanic basalt shell with fiery gradient biased toward leading impact edge
    final leadBias = Alignment(dirX * 0.65, dirY * 0.65);
    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = RadialGradient(
          center: leadBias,
          radius: 1.08,
          colors: const [
            Color(0xFFFFD166),
            Color(0xFF9A1F12),
            Color(0xFF1D0F13),
          ],
          stops: const [0.0, 0.46, 1.0],
        ).createShader(Rect.fromCircle(center: pos, radius: r * 1.15)),
    );

    // Pulsing 6-branch molten magma vein network
    final lavaPulse = 0.72 + 0.28 * sin(engine.time * 14.0);
    final crackPaint = Paint()
      ..color = const Color(0xFFFFD166).withValues(alpha: 0.92 * lavaPulse)
      ..strokeWidth = 2.2 * scale
      ..strokeCap = StrokeCap.round;
    for (int c = 0; c < 6; c++) {
      final ang = m.rotAngle + c * (pi / 3) + 0.25;
      final mid = Offset(
        pos.dx + cos(ang) * r * 0.46,
        pos.dy + sin(ang) * r * 0.46,
      );
      final tip = Offset(
        pos.dx + cos(ang + 0.22) * r * 0.82,
        pos.dy + sin(ang + 0.22) * r * 0.82,
      );
      canvas.drawLine(pos, mid, crackPaint);
      canvas.drawLine(mid, tip, crackPaint);
    }

    // Blazing white-hot molten core heart
    canvas.drawCircle(
      pos,
      r * 0.34,
      Paint()
        ..shader = const RadialGradient(
          colors: [Colors.white, Color(0xFFFFE066), Color(0xFFFF4500)],
        ).createShader(Rect.fromCircle(center: pos, radius: r * 0.34)),
    );

    // Superheated molten rim
    canvas.drawPath(
      bodyPath,
      Paint()
        ..color = const Color(0xFFFFB74D).withValues(alpha: 0.92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2 * scale,
    );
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

      if (engine.isTrailPolished && i % 2 == 0) {
        // ★ Yıldız Cilalı Kuyruk: crisp twinkling golden-prismatic diamond stardust
        final jitterX = sin(i * 3.1 + engine.time * 6.0) * w * 0.72;
        final jitterY = cos(i * 2.7 - engine.time * 5.0) * w * 0.72;
        final starCol = i % 4 == 0
            ? const Color(0xFFB8F2FF)
            : const Color(0xFFFFE58F);
        _drawFourPointStar(
          canvas,
          Offset(s1.dx + jitterX, s1.dy + jitterY),
          (3.6 * t + 1.1) * scale,
          starCol,
          t * 0.90,
          angle: engine.time * 2.4 + i,
        );
      }

      Color c = engine.isFever || engine.combo >= 5
          ? theme.gold
          : (engine.combo >= 3
              ? Color.lerp(theme.primary, theme.gold, t)!
              : Color.lerp(theme.ink, theme.accent, t)!);

      switch (style) {
        case TrailStyleType.pixel:
          final pulse = 0.78 + 0.22 * sin(engine.time * 12 + i);
          canvas.drawRect(
            Rect.fromCenter(center: s1, width: w * 1.15, height: w * 1.15),
            Paint()..color = c.withValues(alpha: t * 0.65 * pulse),
          );
          if (i % 3 == 0) {
            canvas.drawRect(
              Rect.fromCenter(
                center: Offset(s1.dx + 4 * scale, s1.dy + 4 * scale),
                width: 2.8 * scale,
                height: 2.8 * scale,
              ),
              Paint()..color = theme.gold.withValues(alpha: t * 0.75),
            );
          }
          break;
        case TrailStyleType.lightning:
          final jitter = sin(i * 17.0 + engine.time * 42) * 5.8 * t * scale;
          final perpX = -(s1.dy - s0.dy);
          final perpY = (s1.dx - s0.dx);
          final len = sqrt(perpX * perpX + perpY * perpY);
          final mid = Offset(
            (s0.dx + s1.dx) * 0.5 + (len > 0.1 ? (perpX / len) * jitter : 0),
            (s0.dy + s1.dy) * 0.5 + (len > 0.1 ? (perpY / len) * jitter : 0),
          );
          canvas.drawLine(
            s0,
            mid,
            Paint()
              ..color = theme.primary.withValues(alpha: t * 0.28)
              ..strokeWidth = (6.2 * t + 1.4) * scale
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawLine(
            s0,
            mid,
            Paint()
              ..color = (i.isEven ? Colors.white : theme.gold)
                  .withValues(alpha: t * 0.92)
              ..strokeWidth = (2.1 * t + 0.8) * scale
              ..strokeCap = StrokeCap.round,
          );
          break;
        case TrailStyleType.stardust:
          canvas.drawLine(
            s0,
            s1,
            Paint()
              ..color = theme.primary.withValues(alpha: t * 0.20)
              ..strokeWidth = w * 1.15
              ..strokeCap = StrokeCap.round,
          );
          if (i % 2 == 0) {
            final tw = 0.7 + 0.4 * sin(engine.time * 12 + i * 1.7);
            final starR = (2.6 + 3.8 * t) * tw * scale;
            final sp = Paint()
              ..color = (i % 4 == 0 ? theme.gold : Colors.white)
                  .withValues(alpha: t * 0.9)
              ..strokeWidth = 1.4 * scale
              ..strokeCap = StrokeCap.round;
            canvas.drawLine(
              Offset(s1.dx - starR, s1.dy),
              Offset(s1.dx + starR, s1.dy),
              sp,
            );
            canvas.drawLine(
              Offset(s1.dx, s1.dy - starR),
              Offset(s1.dx, s1.dy + starR),
              sp,
            );
          }
          break;
        case TrailStyleType.flame:
          final fc = Color.lerp(theme.danger, theme.gold, t)!;
          final fJitter = sin(i * 9.0 + engine.time * 26) * 3.4 * (1 - t * 0.4) * scale;
          canvas.drawCircle(
            Offset(s1.dx + fJitter, s1.dy),
            w * 0.95,
            Paint()..color = theme.danger.withValues(alpha: t * 0.22),
          );
          canvas.drawCircle(
            Offset(s1.dx + fJitter * 0.6, s1.dy),
            w * 0.58,
            Paint()..color = fc.withValues(alpha: t * 0.78),
          );
          canvas.drawCircle(
            s1,
            w * 0.24,
            Paint()..color = Colors.white.withValues(alpha: t * 0.82),
          );
          break;
        case TrailStyleType.helix:
          final dx = s1.dx - s0.dx;
          final dy = s1.dy - s0.dy;
          final len = sqrt(dx * dx + dy * dy);
          if (len > 0.1) {
            final nx = -dy / len;
            final ny = dx / len;
            final wave = sin(i * 0.65 + engine.time * 13) * 8.2 * t * scale;
            final aPt = Offset(s1.dx + nx * wave, s1.dy + ny * wave);
            final bPt = Offset(s1.dx - nx * wave, s1.dy - ny * wave);
            if (i % 2 == 0) {
              canvas.drawLine(
                aPt,
                bPt,
                Paint()
                  ..color = Colors.white.withValues(alpha: t * 0.36)
                  ..strokeWidth = 1.0 * scale,
              );
            }
            canvas.drawCircle(
              aPt,
              w * 0.36,
              Paint()..color = theme.primary.withValues(alpha: t * 0.85),
            );
            canvas.drawCircle(
              bPt,
              w * 0.36,
              Paint()..color = theme.gold.withValues(alpha: t * 0.85),
            );
          }
          break;
        case TrailStyleType.rainbow:
          final rc = HSVColor.fromAHSV(
            1.0,
            (i * 18.0 + engine.time * 240) % 360,
            0.84,
            0.98,
          ).toColor();
          canvas.drawLine(
            s0,
            s1,
            Paint()
              ..color = rc.withValues(alpha: t * 0.72)
              ..strokeWidth = w * 1.08
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawLine(
            s0,
            s1,
            Paint()
              ..color = Colors.white.withValues(alpha: t * 0.45)
              ..strokeWidth = w * 0.28
              ..strokeCap = StrokeCap.round,
          );
          break;
        case TrailStyleType.prismRibbon:
          final hue = (i * 14.0 + engine.time * 210) % 360;
          final pc1 = HSVColor.fromAHSV(1.0, hue, 0.72, 1.0).toColor();
          final pc2 = HSVColor.fromAHSV(1.0, (hue + 140) % 360, 0.72, 1.0).toColor();
          final dx = s1.dx - s0.dx;
          final dy = s1.dy - s0.dy;
          final len = sqrt(dx * dx + dy * dy);
          final nx = len > 0.1 ? -dy / len : 0.0;
          final ny = len > 0.1 ? dx / len : 0.0;
          final wv = sin(i * 0.75 + engine.time * 14) * 5.2 * t * scale;
          canvas.drawLine(
            s0,
            s1,
            Paint()
              ..color = pc1.withValues(alpha: t * 0.28)
              ..strokeWidth = w * 1.75
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawLine(
            Offset(s0.dx + nx * wv, s0.dy + ny * wv),
            Offset(s1.dx - nx * wv, s1.dy - ny * wv),
            Paint()
              ..color = pc2.withValues(alpha: t * 0.8)
              ..strokeWidth = w * 0.52
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawLine(
            s0,
            s1,
            Paint()
              ..color = Colors.white.withValues(alpha: t * 0.88)
              ..strokeWidth = w * 0.34
              ..strokeCap = StrokeCap.round,
          );
          if (i % 3 == 0) {
            canvas.drawCircle(
              Offset(s1.dx + nx * wv * 1.4, s1.dy + ny * wv * 1.4),
              1.9 * scale,
              Paint()..color = Colors.white.withValues(alpha: t * 0.9),
            );
          }
          break;
        case TrailStyleType.supernova:
          final dx = s1.dx - s0.dx;
          final dy = s1.dy - s0.dy;
          final len = sqrt(dx * dx + dy * dy);
          final nx = len > 0.1 ? -dy / len : 0.0;
          final ny = len > 0.1 ? dx / len : 0.0;
          final wave = sin(i * 0.85 + engine.time * 16.0) * 5.6 * t * scale;
          // Royal violet cosmic nebula wash
          canvas.drawLine(
            s0,
            s1,
            Paint()
              ..color = const Color(0xFF8B5CF6).withValues(alpha: t * 0.30)
              ..strokeWidth = w * 2.0
              ..strokeCap = StrokeCap.round,
          );
          // Dual opposing golden & crimson shock strands
          canvas.drawLine(
            Offset(s0.dx + nx * wave, s0.dy + ny * wave),
            Offset(s1.dx - nx * wave, s1.dy - ny * wave),
            Paint()
              ..color = theme.gold.withValues(alpha: t * 0.88)
              ..strokeWidth = w * 0.62
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawLine(
            Offset(s0.dx - nx * wave * 0.7, s0.dy - ny * wave * 0.7),
            Offset(s1.dx + nx * wave * 0.7, s1.dy + ny * wave * 0.7),
            Paint()
              ..color = const Color(0xFFF43F5E).withValues(alpha: t * 0.65)
              ..strokeWidth = w * 0.36
              ..strokeCap = StrokeCap.round,
          );
          // Blazing white-gold plasma spine
          canvas.drawLine(
            s0,
            s1,
            Paint()
              ..color = Colors.white.withValues(alpha: t * 0.92)
              ..strokeWidth = w * 0.36
              ..strokeCap = StrokeCap.round,
          );
          if (i % 3 == 0) {
            final sx2 = s1.dx + nx * wave * 1.45;
            final sy2 = s1.dy + ny * wave * 1.45;
            final sr = 2.4 * scale * t;
            canvas.drawCircle(
              Offset(sx2, sy2),
              sr,
              Paint()..color = theme.gold.withValues(alpha: t * 0.95),
            );
          }
          break;
        case TrailStyleType.quantumAurora:
          // Zaman Yarığı: deep sapphire space-time tear flanked by parallel gold & cyan chronometer rails + tick ruler + floating clock rings
          final dx = s1.dx - s0.dx;
          final dy = s1.dy - s0.dy;
          final len = sqrt(dx * dx + dy * dy);
          final nx = len > 0.1 ? -dy / len : 0.0;
          final ny = len > 0.1 ? dx / len : 0.0;
          final railGap = (3.4 + 3.6 * t) * scale;
          // Deep sapphire space-time void core
          canvas.drawLine(
            s0,
            s1,
            Paint()
              ..color = const Color(0xFF0B1330).withValues(alpha: t * 0.62)
              ..strokeWidth = railGap * 1.9
              ..strokeCap = StrokeCap.round,
          );
          // Parallel 24K gold & electric cyan architectural rails
          canvas.drawLine(
            Offset(s0.dx + nx * railGap, s0.dy + ny * railGap),
            Offset(s1.dx + nx * railGap, s1.dy + ny * railGap),
            Paint()
              ..color = theme.gold.withValues(alpha: t * 0.94)
              ..strokeWidth = (1.6 * t + 0.6) * scale
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawLine(
            Offset(s0.dx - nx * railGap, s0.dy - ny * railGap),
            Offset(s1.dx - nx * railGap, s1.dy - ny * railGap),
            Paint()
              ..color = const Color(0xFF00F0FF).withValues(alpha: t * 0.88)
              ..strokeWidth = (1.3 * t + 0.5) * scale
              ..strokeCap = StrokeCap.round,
          );
          // Perpendicular chronometer time-ruler ticks every 2nd segment
          if (i % 2 == 0) {
            final tickLen = railGap * 1.15;
            canvas.drawLine(
              Offset(s1.dx - nx * tickLen, s1.dy - ny * tickLen),
              Offset(s1.dx + nx * tickLen, s1.dy + ny * tickLen),
              Paint()
                ..color = Colors.white.withValues(alpha: t * 0.62)
                ..strokeWidth = 0.95 * scale,
            );
          }
          // Floating miniature clockwork ring glyph every 5th segment
          if (i % 5 == 0 && t > 0.25) {
            final ringR = (4.2 * t + 1.5) * scale;
            canvas.drawCircle(
              s1,
              ringR,
              Paint()
                ..color = theme.gold.withValues(alpha: t * 0.88)
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.15 * scale,
            );
            final handA = engine.time * 4.5 + i;
            canvas.drawLine(
              s1,
              Offset(s1.dx + cos(handA) * ringR * 0.85,
                  s1.dy + sin(handA) * ringR * 0.85),
              Paint()
                ..color = const Color(0xFF00F0FF).withValues(alpha: t * 0.95)
                ..strokeWidth = 1.1 * scale
                ..strokeCap = StrokeCap.round,
            );
          }
          break;
        case TrailStyleType.classic:
          canvas.drawLine(
            s0,
            s1,
            Paint()
              ..color = c.withValues(alpha: t * 0.42)
              ..strokeWidth = w
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawLine(
            s0,
            s1,
            Paint()
              ..color = (engine.isFever ? Colors.white : theme.primary)
                  .withValues(alpha: t * 0.35)
              ..strokeWidth = w * 0.32
              ..strokeCap = StrokeCap.round,
          );
          break;
      }
    }
  }

  void _drawOrb(Canvas canvas, double sx, double sy, double scale) {
    final r = engine.orbRadius * scale;
    final orbColor = engine.isFever ? theme.gold : theme.primary;
    final skin = orbSkins[
            engine.profile.selectedSkinIdx.clamp(0, orbSkins.length - 1)]
        .type;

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

    _drawSoftGlow(
      canvas,
      Offset(sx + 2 * scale, sy + 4 * scale),
      r * 1.38,
      Colors.black,
      theme.isLight ? 0.22 : 0.45,
    );

    final comboLvl = min(engine.combo, 8);
    final haloScale = 2.15 + comboLvl * 0.20;
    final haloColor = comboLvl >= 5 ? theme.gold : orbColor;
    _drawSoftGlow(
      canvas,
      Offset(sx, sy),
      r * haloScale,
      haloColor,
      (0.45 + comboLvl * 0.04).clamp(0.0, 0.78),
    );

    if (engine.isSkinPolished) {
      // ★ Yıldız Cilalı Küre: counter-rotating golden-prismatic crown ring + 3 orbiting diamond glints
      final crownR = r * (1.68 + 0.08 * sin(engine.time * 6.0));
      final center = Offset(sx, sy);
      _drawSoftGlow(canvas, center, r * 2.55, const Color(0xFFFFD166), 0.34);
      canvas.drawCircle(
        center,
        crownR,
        Paint()
          ..color = const Color(0xFFFFE599).withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.45 * scale,
      );
      for (int k = 0; k < 3; k++) {
        final ang = -engine.time * 2.6 + k * (2 * pi / 3);
        final pt = Offset(sx + cos(ang) * crownR, sy + sin(ang) * crownR);
        _drawFourPointStar(
          canvas,
          pt,
          4.4 * scale,
          k == 0 ? const Color(0xFFB8F2FF) : const Color(0xFFFFF3B0),
          0.95,
          angle: engine.time * 3.0 + k,
        );
      }
      _drawFourPointStar(
        canvas,
        Offset(sx - r * 0.35, sy - r * 0.35),
        r * 0.62,
        Colors.white,
        0.72 + 0.25 * sin(engine.time * 8.0),
        angle: engine.time * 1.1,
      );
    }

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

    final stretch = engine.orbStretch.clamp(0.68, 1.44);
    final squash = 1.0 / sqrt(stretch);
    canvas.save();
    canvas.translate(sx, sy);
    canvas.rotate(-engine.orbHeading);
    canvas.scale(stretch, squash);
    canvas.translate(-sx, -sy);

    final center = Offset(sx, sy);
    final pulse = 0.5 + 0.5 * sin(engine.time * 4.5);

    switch (skin) {
      case OrbSkinType.diamond:
        canvas.save();
        canvas.translate(sx, sy);
        canvas.rotate(sin(engine.time * 2.2) * 0.22);
        final top = Offset(0, -r * 1.32);
        final right = Offset(r * 1.04, 0);
        final bottom = Offset(0, r * 1.32);
        final left = Offset(-r * 1.04, 0);
        canvas.drawPath(
          Path()..moveTo(top.dx, top.dy)..lineTo(right.dx, right.dy)..lineTo(0, 0)..close(),
          Paint()..color = Color.lerp(orbColor, Colors.white, 0.45)!,
        );
        canvas.drawPath(
          Path()..moveTo(top.dx, top.dy)..lineTo(left.dx, left.dy)..lineTo(0, 0)..close(),
          Paint()..color = Colors.white.withValues(alpha: 0.92),
        );
        canvas.drawPath(
          Path()..moveTo(bottom.dx, bottom.dy)..lineTo(right.dx, right.dy)..lineTo(0, 0)..close(),
          Paint()..color = Color.lerp(orbColor, theme.nodeBody, 0.28)!,
        );
        canvas.drawPath(
          Path()..moveTo(bottom.dx, bottom.dy)..lineTo(left.dx, left.dy)..lineTo(0, 0)..close(),
          Paint()..color = orbColor,
        );
        canvas.drawPath(
          Path()
            ..moveTo(top.dx, top.dy)
            ..lineTo(right.dx, right.dy)
            ..lineTo(bottom.dx, bottom.dy)
            ..lineTo(left.dx, left.dy)
            ..close(),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.78)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1 * scale,
        );
        canvas.restore();
        final gx = sx + cos(engine.time * 4.0) * r * 1.18;
        final gy = sy + sin(engine.time * 4.0) * r * 1.18;
        canvas.drawCircle(Offset(gx, gy), 2.1 * scale, Paint()..color = Colors.white);
        break;
      case OrbSkinType.star:
        final path = Path();
        for (int i = 0; i < 16; i++) {
          final rad = i.isEven ? r * 1.36 : r * 0.56;
          final a = i * pi / 8 + engine.time * 3.0;
          final px = sx + cos(a) * rad;
          final py = sy + sin(a) * rad;
          if (i == 0) {
            path.moveTo(px, py);
          } else {
            path.lineTo(px, py);
          }
        }
        path.close();
        canvas.drawPath(
          path,
          Paint()
            ..shader = RadialGradient(
              colors: [Colors.white, orbColor, theme.accent],
            ).createShader(Rect.fromCircle(center: center, radius: r * 1.35)),
        );
        canvas.drawCircle(
          center,
          r * (0.38 + 0.08 * pulse),
          Paint()..color = Colors.white,
        );
        break;
      case OrbSkinType.nova:
        final flareR = r * (1.30 + 0.12 * pulse);
        final flarePaint = Paint()
          ..color = theme.gold.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8 * scale
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: flareR),
          engine.time * 3.2,
          1.35,
          false,
          flarePaint,
        );
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: flareR),
          engine.time * 3.2 + pi,
          1.35,
          false,
          flarePaint,
        );
        canvas.drawCircle(center, r * 1.08, Paint()..color = theme.nodeBody);
        canvas.drawCircle(
          center,
          r * (0.78 + 0.08 * pulse),
          Paint()
            ..shader = RadialGradient(
              colors: [Colors.white, orbColor, theme.danger],
            ).createShader(Rect.fromCircle(center: center, radius: r * 0.88)),
        );
        break;
      case OrbSkinType.saturn:
        final tilt = -0.44 + sin(engine.time * 2.0) * 0.08;
        final ringRect = Rect.fromCenter(
          center: Offset.zero,
          width: r * 3.1,
          height: r * 0.95,
        );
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
            ..strokeWidth = 2.4 * scale,
        );
        canvas.restore();
        canvas.drawCircle(
          center,
          r * 0.88,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.35, -0.35),
              colors: [Colors.white, orbColor, Color.lerp(orbColor, theme.nodeBody, 0.35)!],
            ).createShader(Rect.fromCircle(center: center, radius: r * 0.88)),
        );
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
            ..strokeWidth = 2.6 * scale,
        );
        final mx = cos(engine.time * 4.2) * r * 1.55;
        final my = sin(engine.time * 4.2) * r * 0.47;
        canvas.drawCircle(Offset(mx, my), 2.5 * scale, Paint()..color = Colors.white);
        canvas.restore();
        break;
      case OrbSkinType.hexagon:
        final outerHex = _polygonPath(sx, sy, r * 1.24, 6, engine.time * 2.2);
        final innerHex = _polygonPath(sx, sy, r * 0.88, 6, -engine.time * 3.1);
        canvas.drawPath(outerHex, Paint()..color = theme.nodeBody);
        canvas.drawPath(
          outerHex,
          Paint()
            ..color = orbColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.1 * scale,
        );
        canvas.drawPath(
          innerHex,
          Paint()
            ..color = theme.gold.withValues(alpha: 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4 * scale,
        );
        canvas.drawCircle(
          center,
          r * (0.38 + 0.08 * pulse),
          Paint()..color = Colors.white,
        );
        break;
      case OrbSkinType.atomic:
        final orbitRect = Rect.fromCenter(
          center: Offset.zero,
          width: r * 2.9,
          height: r * 1.02,
        );
        final ep = Paint()
          ..color = theme.gold.withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3 * scale;
        for (int k = 0; k < 3; k++) {
          final tilt = k * (pi / 3) + engine.time * 0.9;
          canvas.save();
          canvas.translate(sx, sy);
          canvas.rotate(tilt);
          canvas.drawOval(orbitRect, ep);
          final eAng = engine.time * 6.5 + k * 2.1;
          final ex = cos(eAng) * r * 1.45;
          final ey = sin(eAng) * r * 0.51;
          canvas.drawCircle(
            Offset(ex, ey),
            4.8 * scale,
            Paint()..color = orbColor.withValues(alpha: 0.36),
          );
          canvas.drawCircle(Offset(ex, ey), 2.3 * scale, Paint()..color = Colors.white);
          canvas.restore();
        }
        canvas.drawCircle(
          center,
          r * (0.60 + 0.06 * pulse),
          Paint()
            ..shader = RadialGradient(
              colors: [Colors.white, orbColor],
            ).createShader(Rect.fromCircle(center: center, radius: r * 0.65)),
        );
        break;
      case OrbSkinType.solarCrown:
        canvas.drawCircle(
          center,
          r * 1.58,
          Paint()
            ..color = theme.gold.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0 * scale,
        );
        for (int i = 0; i < 12; i++) {
          final a = i * (2 * pi / 12) + engine.time * 2.1;
          final wave = 0.85 + 0.25 * sin(engine.time * 6.0 + i * 1.1);
          final outerLen = (i.isEven ? 1.58 : 1.24) * wave;
          canvas.drawLine(
            Offset(sx + cos(a) * r * 0.80, sy + sin(a) * r * 0.80),
            Offset(sx + cos(a) * r * outerLen, sy + sin(a) * r * outerLen),
            Paint()
              ..color = i.isEven ? theme.gold : orbColor
              ..strokeWidth = (i.isEven ? 2.1 : 1.3) * scale
              ..strokeCap = StrokeCap.round,
          );
        }
        final crownPaint = Paint()
          ..color = theme.gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.7 * scale
          ..strokeCap = StrokeCap.round;
        for (int k = 0; k < 3; k++) {
          final a = -engine.time * 3.0 + k * (2 * pi / 3);
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: r * 1.60),
            a,
            0.95,
            false,
            crownPaint,
          );
          canvas.drawCircle(
            Offset(sx + cos(a) * r * 1.60, sy + sin(a) * r * 1.60),
            2.3 * scale,
            Paint()..color = Colors.white,
          );
        }
        canvas.drawCircle(
          center,
          r * 0.88,
          Paint()
            ..shader = RadialGradient(
              colors: [Colors.white, theme.gold, orbColor],
            ).createShader(Rect.fromCircle(center: center, radius: r * 0.88)),
        );
        canvas.drawCircle(
          center,
          r * (0.44 + 0.06 * pulse),
          Paint()..color = Colors.white,
        );
        break;
      case OrbSkinType.blackHole:
        final pulse = sin(engine.time * 5.0);
        // Soft violet gravitational lensing halo
        _drawSoftGlow(canvas, center, r * 2.15, const Color(0xFF8B5CF6), 0.34);
        _drawSoftGlow(canvas, center, r * 1.55, theme.gold, 0.42);
        // Back half of tilted glowing golden accretion disk
        canvas.save();
        canvas.translate(sx, sy);
        canvas.rotate(-0.34 + sin(engine.time * 1.8) * 0.08);
        canvas.drawArc(
          Rect.fromCenter(center: Offset.zero, width: r * 3.45, height: r * 1.15),
          pi,
          pi,
          false,
          Paint()
            ..color = const Color(0xFFF59E0B).withValues(alpha: 0.90)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6 * scale,
        );
        canvas.restore();
        // Pitch-black event horizon singularity
        canvas.drawCircle(
          center,
          r * 0.92,
          Paint()..color = const Color(0xFF05040A),
        );
        // Razor-sharp white-gold photon ring
        canvas.drawCircle(
          center,
          r * (0.96 + 0.04 * pulse),
          Paint()
            ..color = theme.gold.withValues(alpha: 0.95)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.9 * scale,
        );
        canvas.drawCircle(
          center,
          r * 0.84,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.9 * scale,
        );
        // Front half of tilted glowing accretion disk
        canvas.save();
        canvas.translate(sx, sy);
        canvas.rotate(-0.34 + sin(engine.time * 1.8) * 0.08);
        canvas.drawArc(
          Rect.fromCenter(center: Offset.zero, width: r * 3.45, height: r * 1.15),
          0,
          pi,
          false,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.92)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.1 * scale
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawArc(
          Rect.fromCenter(center: Offset.zero, width: r * 3.85, height: r * 1.32),
          0.15,
          pi - 0.30,
          false,
          Paint()
            ..color = theme.gold.withValues(alpha: 0.72)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4 * scale
            ..strokeCap = StrokeCap.round,
        );
        canvas.restore();
        // Orbiting relativistic micro-sparks
        for (int i = 0; i < 3; i++) {
          final a = engine.time * 3.2 + i * (2 * pi / 3);
          canvas.drawCircle(
            Offset(sx + cos(a) * r * 1.45, sy + sin(a) * r * 1.45),
            1.7 * scale,
            Paint()..color = i == 0 ? Colors.white : theme.gold,
          );
        }
        break;
      case OrbSkinType.chronosCore:
        final pulse = sin(engine.time * 5.2);
        // Radiant cyan-gold prismatic aura
        _drawSoftGlow(canvas, center, r * 2.3, const Color(0xFF00F0FF), 0.34);
        _drawSoftGlow(canvas, center, r * 1.6, theme.gold, 0.42);
        // Dual counter-rotating 3D gyroscope gimbal rings
        canvas.save();
        canvas.translate(sx, sy);
        canvas.rotate(engine.time * 1.9);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: r * 3.3, height: r * 1.25),
          Paint()
            ..color = theme.gold.withValues(alpha: 0.92)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.9 * scale,
        );
        canvas.restore();
        canvas.save();
        canvas.translate(sx, sy);
        canvas.rotate(-engine.time * 1.45 + pi / 3);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: r * 3.1, height: r * 1.15),
          Paint()
            ..color = const Color(0xFF00F0FF).withValues(alpha: 0.88)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6 * scale,
        );
        canvas.restore();
        // Prismatic diamond-white core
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
        // 4-point breathing starlight cross-flare inside core
        final fl = r * (0.72 + 0.16 * pulse);
        final flarePaint = Paint()
          ..color = Colors.white.withValues(alpha: 0.94)
          ..strokeWidth = 1.6 * scale
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(Offset(sx - fl, sy), Offset(sx + fl, sy), flarePaint);
        canvas.drawLine(Offset(sx, sy - fl), Offset(sx, sy + fl), flarePaint);
        // 4 orbiting celestial micro-moons
        for (int i = 0; i < 4; i++) {
          final a = engine.time * 2.8 + i * (pi / 2);
          canvas.drawCircle(
            Offset(sx + cos(a) * r * 1.62, sy + sin(a) * r * 1.62),
            (i.isEven ? 2.1 : 1.5) * scale,
            Paint()..color = i.isEven ? Colors.white : theme.gold,
          );
        }
        break;
      case OrbSkinType.classic:
        final orbRect = Rect.fromCircle(center: center, radius: r);
        canvas.drawCircle(
          center,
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
        break;
    }

    canvas.restore();
  }

  void _drawGlassWaveTide(
    Canvas canvas,
    Size size,
    double scale,
    double tideScreenY,
  ) {
    if (tideScreenY > size.height + 70) return;

    // Soft rising atmospheric mist above the wave crest so the red edge never feels harsh
    final mistTop = tideScreenY - 64 * scale;
    final mistRect = Rect.fromLTWH(0, mistTop, size.width, 78 * scale);
    canvas.drawRect(
      mistRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0.0, 0.55, 1.0],
          colors: [
            Colors.transparent,
            theme.danger.withValues(alpha: 0.06),
            theme.danger.withValues(alpha: 0.18),
          ],
        ).createShader(mistRect),
    );

    final backPath = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, tideScreenY - 5 * scale);
    for (double x = 0; x <= size.width; x += 14) {
      final wave = sin(x * 0.022 - engine.time * 2.4) * 6.5 * scale;
      backPath.lineTo(x, tideScreenY - 5 * scale + wave);
    }
    backPath
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(
      backPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            theme.danger.withValues(alpha: 0.14),
            theme.danger.withValues(alpha: 0.04),
          ],
        ).createShader(Rect.fromLTWH(0, tideScreenY - 14, size.width, 140)),
    );

    final frontPath = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, tideScreenY);
    final crestPath = Path()..moveTo(0, tideScreenY);
    for (double x = 0; x <= size.width; x += 14) {
      final wave = sin(x * 0.028 + engine.time * 3.4) * 4.5 * scale;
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
          stops: const [0.0, 0.38, 1.0],
          colors: [
            theme.danger.withValues(alpha: 0.24),
            theme.danger.withValues(alpha: 0.48),
            theme.danger.withValues(alpha: 0.72),
          ],
        ).createShader(Rect.fromLTWH(0, tideScreenY - 10, size.width, 200)),
    );

    // Subtle feathered glow rim + delicate warm-ivory highlight along the crest
    canvas.drawPath(
      crestPath,
      Paint()
        ..color = theme.danger.withValues(alpha: 0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5 * scale
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      crestPath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * scale
        ..strokeCap = StrokeCap.round,
    );

    if (tideScreenY < size.height - 26 * scale) {
      final labelAlpha = ((size.height - tideScreenY) / (80 * scale))
          .clamp(0.0, 1.0) *
          0.55;
      final tp = TextPainter(
        text: TextSpan(
          text: 'GAMA RADYASYONU',
          style: TextStyle(
            color: Colors.white.withValues(alpha: labelAlpha),
            fontSize: 9.5 * scale,
            fontWeight: FontWeight.w700,
            letterSpacing: 2.6,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset((size.width - tp.width) / 2, tideScreenY + 12 * scale),
      );
    }
  }

  void _drawBumper(
    Canvas canvas,
    Bumper b,
    double sx,
    double sy,
    double scale,
  ) {
    final bounce = 1.0 + b.hitAnim * 0.34;
    final r = b.radius * scale * bounce;
    final center = Offset(sx, sy);

    // Shadow
    _drawSoftGlow(
      canvas,
      Offset(sx + 2 * scale, sy + 4 * scale),
      r * 1.24,
      Colors.black,
      theme.isLight ? 0.18 : 0.42,
    );

    // Brushed bronze-gold bumper body
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.3),
          colors: [
            Color.lerp(theme.gold, Colors.white, 0.35)!,
            theme.accent,
            theme.nodeBody,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );
    // Glowing coral outer elastic ring
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = Color.lerp(theme.gold, theme.primary, 0.5 + b.hitAnim * 0.5)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = (2.4 + b.hitAnim * 1.6) * scale,
    );
    // Inner bullseye dot
    canvas.drawCircle(
      center,
      r * 0.36,
      Paint()..color = theme.surface.withValues(alpha: 0.9),
    );
  }

  void _drawPortalPair(
    Canvas canvas,
    PortalPair p,
    double ex,
    double ey,
    double ox,
    double oy,
    double scale,
  ) {
    // Subtle dotted link between entry and exit
    final dx = ox - ex;
    final dy = oy - ey;
    final dist = sqrt(dx * dx + dy * dy);
    final steps = (dist / (14 * scale)).floor().clamp(4, 24);
    final linkPaint = Paint()
      ..color = theme.secondary.withValues(alpha: 0.24)
      ..strokeWidth = 1.2 * scale;
    for (int i = 1; i < steps; i += 2) {
      final t1 = i / steps;
      final t2 = min(1.0, (i + 0.55) / steps);
      canvas.drawLine(
        Offset(ex + dx * t1, ey + dy * t1),
        Offset(ex + dx * t2, ey + dy * t2),
        linkPaint,
      );
    }

    _drawPortalRing(canvas, ex, ey, p.radius * scale, theme.secondary,
        engine.time * 3.5, scale, p.pulseAnim);
    _drawPortalRing(canvas, ox, oy, p.radius * scale, theme.primary,
        -engine.time * 3.5, scale, p.pulseAnim);
  }

  void _drawPortalRing(
    Canvas canvas,
    double sx,
    double sy,
    double r,
    Color col,
    double spin,
    double scale,
    double pulse,
  ) {
    final center = Offset(sx, sy);
    final rr = r * (1.0 + pulse * 0.25);
    _drawSoftGlow(canvas, center, rr * 1.55, col, 0.32);
    canvas.drawCircle(
      center,
      rr * 0.85,
      Paint()..color = col.withValues(alpha: 0.16),
    );
    final rect = Rect.fromCircle(center: center, radius: rr);
    final arcPaint = Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6 * scale
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, spin, 2.1, false, arcPaint);
    canvas.drawArc(rect, spin + pi, 2.1, false, arcPaint);
    canvas.drawCircle(
      center,
      rr * 0.3,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
  }

  void _drawGlassBarrier(
    Canvas canvas,
    GlassBarrier g,
    double sx,
    double sy,
    double scale,
  ) {
    final w = g.width * scale;
    final h = g.height * scale;
    final rect = Rect.fromCenter(center: Offset(sx, sy), width: w, height: h);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(h * 0.45));

    // Soft shadow
    canvas.drawRRect(
      rrect.shift(Offset(1.5 * scale, 3 * scale)),
      Paint()..color = Colors.black.withValues(alpha: theme.isLight ? 0.10 : 0.28),
    );

    // Frosted glass body
    final glassCol = Color.lerp(
      theme.isLight ? Colors.white : theme.accent,
      theme.primary,
      g.flashAnim * 0.5,
    )!;
    canvas.drawRRect(
      rrect,
      Paint()..color = glassCol.withValues(alpha: theme.isLight ? 0.65 : 0.32),
    );
    // Crisp crystalline border
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = (theme.isLight ? theme.ink : Colors.white)
            .withValues(alpha: 0.45 + g.flashAnim * 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4 * scale,
    );
    // Specular highlight line across top edge
    canvas.drawLine(
      Offset(rect.left + 6 * scale, rect.top + 2.2 * scale),
      Offset(rect.right - 6 * scale, rect.top + 2.2 * scale),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.78)
        ..strokeWidth = 1.3 * scale
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => true;
}
