import 'dart:math';
import 'package:flutter/material.dart';
import 'native_bridge.dart';
import 'themes.dart';

enum GameState { menu, playing, gameOver }

class OrbitNode {
  final int index;
  double baseX;
  double x;
  double y;
  double captureRadius;
  double perfectRadius;
  double orbitRadius;
  double orbitSpeed; // rad/s
  double moveAmp;
  double moveSpeed;
  double movePhase;
  double pulseAmp;
  double pulsePhase;
  List<double> shieldStarts; // world-space angles
  double shieldSweep;
  double shieldRotSpeed;
  bool smashed;
  bool visited;
  double landAnim; // 0..1 ripple on land

  OrbitNode({
    required this.index,
    required this.baseX,
    required this.x,
    required this.y,
    required this.captureRadius,
    required this.perfectRadius,
    required this.orbitRadius,
    required this.orbitSpeed,
    this.moveAmp = 0,
    this.moveSpeed = 0,
    this.movePhase = 0,
    this.pulseAmp = 0,
    this.pulsePhase = 0,
    List<double>? shieldStarts,
    this.shieldSweep = 0.9,
    this.shieldRotSpeed = 0,
    this.smashed = false,
    this.visited = false,
    this.landAnim = 0,
  }) : shieldStarts = shieldStarts ?? [];

  void update(double dt, double time) {
    if (moveAmp > 0) {
      x = baseX + sin(time * moveSpeed + movePhase) * moveAmp;
    }
    if (shieldStarts.isNotEmpty && !smashed) {
      for (int i = 0; i < shieldStarts.length; i++) {
        shieldStarts[i] = (shieldStarts[i] + shieldRotSpeed * dt) % (2 * pi);
      }
    }
    if (landAnim > 0) {
      landAnim = max(0.0, landAnim - dt * 2.5);
    }
  }

  double currentCaptureRadius(double time) {
    if (pulseAmp <= 0) return captureRadius;
    return captureRadius + sin(time * 3.5 + pulsePhase) * pulseAmp;
  }
}

class EnergyShard {
  double x;
  double y;
  bool collected;
  double phase;

  EnergyShard({
    required this.x,
    required this.y,
    this.collected = false,
    this.phase = 0,
  });
}

class Particle {
  double x;
  double y;
  double vx;
  double vy;
  double life;
  double maxLife;
  double size;
  Color color;

  Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.maxLife,
    required this.size,
    required this.color,
  }) : life = maxLife;
}

class Shockwave {
  double x;
  double y;
  double radius;
  double maxRadius;
  double life;
  double maxLife;
  Color color;

  Shockwave({
    required this.x,
    required this.y,
    required this.maxRadius,
    required this.maxLife,
    required this.color,
  })  : radius = 8,
        life = maxLife;
}

class FloatingText {
  String text;
  double x;
  double y;
  double vy;
  double life;
  double maxLife;
  Color color;
  double fontSize;

  FloatingText({
    required this.text,
    required this.x,
    required this.y,
    required this.color,
    this.fontSize = 18,
    this.maxLife = 0.85,
  })  : vy = 65,
        life = maxLife;
}

class TrailPoint {
  double x;
  double y;
  double life;
  TrailPoint(this.x, this.y, this.life);
}

class Star {
  double x;
  double y;
  double size;
  double alpha;
  double speed;
  Star(this.x, this.y, this.size, this.alpha, this.speed);
}

class GameEngine {
  static const double logicalWidth = 400.0;
  static const double wallMargin = 16.0;
  static const double gravity = 430.0;
  static const double baseLaunchSpeed = 760.0;

  final Random _rng = Random();

  GameState state = GameState.menu;
  int score = 0;
  int bestScore = 0;
  int runShards = 0;
  int totalShards = 0;
  int combo = 0;
  int maxCombo = 0;
  bool isNewBest = false;

  // Fever / Overdrive
  double feverMeter = 0.0; // 0.0 .. 1.0
  double feverTimeLeft = 0.0;
  bool get isFever => feverTimeLeft > 0;

  // Camera & Tide
  double camY = 0.0;
  double targetCamY = 0.0;
  double tideY = -260.0;
  double shakeIntensity = 0.0;
  double time = 0.0;
  double logicalHeight = 800.0;

  // Player Orb
  bool isOrbiting = true;
  late OrbitNode currentNode;
  OrbitNode? lastLeftNode;
  double orbitAngle = pi / 2;
  int orbitDir = 1;
  double orbX = 200.0;
  double orbY = 38.0;
  double orbVx = 0.0;
  double orbVy = 0.0;
  double orbRadius = 9.5;
  double gameOverCooldown = 0.0;

  // World entities
  final List<OrbitNode> nodes = [];
  final List<EnergyShard> shards = [];
  final List<Particle> particles = [];
  final List<Shockwave> shockwaves = [];
  final List<FloatingText> floatingTexts = [];
  final List<TrailPoint> trail = [];
  final List<Star> stars = [];

  VoidCallback? onStateChanged;

  GameEngine() {
    _initStars();
    resetWorld(toMenu: true);
  }

  void _initStars() {
    stars.clear();
    for (int i = 0; i < 65; i++) {
      stars.add(Star(
        _rng.nextDouble() * logicalWidth,
        _rng.nextDouble() * 1200 - 200,
        0.8 + _rng.nextDouble() * 1.8,
        0.2 + _rng.nextDouble() * 0.6,
        0.15 + _rng.nextDouble() * 0.35,
      ));
    }
  }

  void resetWorld({bool toMenu = false}) {
    state = toMenu ? GameState.menu : GameState.playing;
    score = 0;
    runShards = 0;
    combo = 0;
    maxCombo = 0;
    isNewBest = false;
    feverMeter = 0.0;
    feverTimeLeft = 0.0;
    camY = 0.0;
    targetCamY = 0.0;
    tideY = -300.0;
    shakeIntensity = 0.0;
    gameOverCooldown = 0.0;

    nodes.clear();
    shards.clear();
    particles.clear();
    shockwaves.clear();
    floatingTexts.clear();
    trail.clear();

    final startNode = OrbitNode(
      index: 0,
      baseX: logicalWidth / 2,
      x: logicalWidth / 2,
      y: 0,
      captureRadius: 46,
      perfectRadius: 18,
      orbitRadius: 38,
      orbitSpeed: 2.8,
      visited: true,
    );
    nodes.add(startNode);
    currentNode = startNode;
    lastLeftNode = null;
    isOrbiting = true;
    orbitAngle = pi * 0.35;
    orbitDir = 1;
    orbX = startNode.x + cos(orbitAngle) * startNode.orbitRadius;
    orbY = startNode.y + sin(orbitAngle) * startNode.orbitRadius;
    orbVx = 0;
    orbVy = 0;

    for (int i = 1; i <= 10; i++) {
      _spawnNextNode();
    }
  }

  void startGame() {
    resetWorld(toMenu: false);
    NativeBridge.playSound('launch');
    NativeBridge.hapticLight();
    onStateChanged?.call();
  }

  void _spawnNextNode() {
    final prev = nodes.last;
    final idx = prev.index + 1;
    final difficulty = (idx / 35.0).clamp(0.0, 1.0);

    final dy = 148.0 + _rng.nextDouble() * (55.0 + difficulty * 35.0);
    final newY = prev.y + dy;

    double newX;
    if (idx == 1) {
      newX = logicalWidth / 2 + (_rng.nextBool() ? 65 : -65);
    } else {
      final minX = 68.0;
      final maxX = logicalWidth - 68.0;
      newX = minX + _rng.nextDouble() * (maxX - minX);
      if ((newX - prev.baseX).abs() < 45 && _rng.nextBool()) {
        newX = (newX < logicalWidth / 2)
            ? (newX + 95).clamp(minX, maxX)
            : (newX - 95).clamp(minX, maxX);
      }
    }

    final capR = (45.0 - difficulty * 11.0).clamp(32.0, 46.0);
    final perfR = capR * 0.40;
    final orbR = capR * 0.82;
    final orbSpd = (2.9 + difficulty * 1.85) * (_rng.nextBool() ? 1 : 1);

    // Moving nodes from index 5+
    double moveAmp = 0;
    double moveSpd = 0;
    if (idx >= 5 && _rng.nextDouble() < (0.25 + difficulty * 0.45)) {
      final roomLeft = newX - 58.0;
      final roomRight = (logicalWidth - 58.0) - newX;
      final maxAmp = min(roomLeft, roomRight).clamp(0.0, 65.0);
      if (maxAmp > 18.0) {
        moveAmp = 18.0 + _rng.nextDouble() * (maxAmp - 18.0);
        moveSpd = 1.3 + _rng.nextDouble() * (1.2 + difficulty * 1.2);
      }
    }

    // Pulse nodes from index 12+
    double pulseAmp = 0;
    if (idx >= 12 && _rng.nextDouble() < 0.28) {
      pulseAmp = 4.5 + difficulty * 3.0;
    }

    // Hazard shields from index 6+
    final shields = <double>[];
    double shieldSweep = 0.85;
    double shieldRot = 0.0;
    if (idx >= 6 && idx % 10 != 0 && _rng.nextDouble() < (0.28 + difficulty * 0.47)) {
      final startA = _rng.nextDouble() * 2 * pi;
      shields.add(startA);
      if (idx >= 18 && _rng.nextDouble() < (0.22 + difficulty * 0.35)) {
        shields.add((startA + pi) % (2 * pi));
        shieldSweep = 0.72 + difficulty * 0.2;
      } else {
        shieldSweep = 0.85 + difficulty * 0.35;
      }
      shieldRot = (1.1 + _rng.nextDouble() * (1.4 + difficulty * 1.3)) *
          (_rng.nextBool() ? 1.0 : -1.0);
    }

    final node = OrbitNode(
      index: idx,
      baseX: newX,
      x: newX,
      y: newY,
      captureRadius: capR,
      perfectRadius: perfR,
      orbitRadius: orbR,
      orbitSpeed: orbSpd,
      moveAmp: moveAmp,
      moveSpeed: moveSpd,
      movePhase: _rng.nextDouble() * 2 * pi,
      pulseAmp: pulseAmp,
      pulsePhase: _rng.nextDouble() * 2 * pi,
      shieldStarts: shields,
      shieldSweep: shieldSweep,
      shieldRotSpeed: shieldRot,
    );
    nodes.add(node);

    // Spawn energy shards between prev and node
    if (idx % 10 == 0) {
      // Milestone ring of 3 shards
      for (int k = -1; k <= 1; k++) {
        shards.add(EnergyShard(
          x: (newX + k * 34.0).clamp(32.0, logicalWidth - 32.0),
          y: newY - 58.0 + k.abs() * 12.0,
          phase: _rng.nextDouble() * 2 * pi,
        ));
      }
    } else if (_rng.nextDouble() < 0.62) {
      final midX = (prev.baseX + newX) * 0.5 + (_rng.nextDouble() - 0.5) * 40.0;
      final midY = (prev.y + newY) * 0.5;
      shards.add(EnergyShard(
        x: midX.clamp(30.0, logicalWidth - 30.0),
        y: midY,
        phase: _rng.nextDouble() * 2 * pi,
      ));
    }
  }

  void tap(GameTheme theme) {
    if (state == GameState.menu) {
      startGame();
      return;
    }
    if (state == GameState.gameOver) {
      if (gameOverCooldown <= 0) {
        startGame();
      }
      return;
    }
    if (!isOrbiting) return;

    // Launch tangentially!
    isOrbiting = false;
    lastLeftNode = currentNode;
    final speed = isFever ? baseLaunchSpeed * 1.12 : baseLaunchSpeed;
    orbVx = -orbitDir * sin(orbitAngle) * speed;
    orbVy = orbitDir * cos(orbitAngle) * speed;

    NativeBridge.playSound('launch');
    NativeBridge.hapticLight();
    _spawnBurst(orbX, orbY, theme.primary, 10, speed: 140);
  }

  void update(double dt, GameTheme theme) {
    if (dt > 0.05) dt = 0.05;
    time += dt;

    if (shakeIntensity > 0) {
      shakeIntensity = max(0.0, shakeIntensity - dt * 28.0);
    }

    if (state == GameState.gameOver && gameOverCooldown > 0) {
      gameOverCooldown = max(0.0, gameOverCooldown - dt);
    }

    // Update nodes
    for (final n in nodes) {
      n.update(dt, time);
    }

    // Update particles, shockwaves, floating texts, trail
    _updateEffects(dt);

    if (state == GameState.menu) {
      orbitAngle = (orbitAngle + orbitDir * currentNode.orbitSpeed * dt) % (2 * pi);
      orbX = currentNode.x + cos(orbitAngle) * currentNode.orbitRadius;
      orbY = currentNode.y + sin(orbitAngle) * currentNode.orbitRadius;
      trail.add(TrailPoint(orbX, orbY, 0.35));
      return;
    }

    if (state == GameState.gameOver) {
      return;
    }

    // Fever countdown
    if (feverTimeLeft > 0) {
      feverTimeLeft = max(0.0, feverTimeLeft - dt);
      if (feverTimeLeft == 0) {
        feverMeter = 0.0;
        onStateChanged?.call();
      }
    }

    // Smooth camera
    camY += (targetCamY - camY) * (1.0 - exp(-7.5 * dt));

    // Rising Plasma Tide
    final tideSpeed = 16.0 + (score / 120.0).clamp(0.0, 42.0);
    tideY += tideSpeed * dt;
    final minTideY = camY - logicalHeight * 0.32;
    if (tideY < minTideY) {
      tideY = minTideY;
    }

    if (isOrbiting) {
      orbitAngle = (orbitAngle + orbitDir * currentNode.orbitSpeed * dt) % (2 * pi);
      orbX = currentNode.x + cos(orbitAngle) * currentNode.orbitRadius;
      orbY = currentNode.y + sin(orbitAngle) * currentNode.orbitRadius;
      trail.add(TrailPoint(orbX, orbY, 0.32));

      // Check if tide caught the orb
      if (orbY < tideY + 10) {
        _triggerGameOver(theme, 'PLAZMA YÜKSELDİ!');
      }
    } else {
      // Flying physics with substeps for crisp collision
      const int subSteps = 3;
      final subDt = dt / subSteps;
      for (int s = 0; s < subSteps; s++) {
        orbVy -= gravity * subDt;
        orbX += orbVx * subDt;
        orbY += orbVy * subDt;

        // Side wall bounces
        if (orbX - orbRadius < wallMargin) {
          orbX = wallMargin + orbRadius;
          orbVx = orbVx.abs() * 0.94;
          NativeBridge.playSound('land');
          NativeBridge.hapticLight();
          _spawnBurst(orbX, orbY, theme.secondary, 8, speed: 120);
        } else if (orbX + orbRadius > logicalWidth - wallMargin) {
          orbX = logicalWidth - wallMargin - orbRadius;
          orbVx = -orbVx.abs() * 0.94;
          NativeBridge.playSound('land');
          NativeBridge.hapticLight();
          _spawnBurst(orbX, orbY, theme.secondary, 8, speed: 120);
        }

        // Shard collection
        for (final sh in shards) {
          if (!sh.collected) {
            final dx = orbX - sh.x;
            final dy = orbY - sh.y;
            if (dx * dx + dy * dy <= 24.0 * 24.0) {
              sh.collected = true;
              runShards += 1;
              totalShards += 1;
              final pts = isFever ? 30 : 15;
              score += pts;
              _checkBestScore();
              if (!isFever) {
                _addFever(0.17, theme);
              }
              NativeBridge.playSound('shard');
              NativeBridge.hapticLight();
              _spawnBurst(sh.x, sh.y, theme.gold, 14, speed: 170);
              floatingTexts.add(FloatingText(
                text: '+$pts',
                x: sh.x,
                y: sh.y + 10,
                color: theme.gold,
                fontSize: 16,
              ));
              onStateChanged?.call();
            }
          }
        }

        // Node capture check
        bool captured = false;
        for (final node in nodes) {
          if (node == lastLeftNode) continue;
          final dx = orbX - node.x;
          final dy = orbY - node.y;
          final distSq = dx * dx + dy * dy;
          final capR = node.currentCaptureRadius(time);
          if (distSq <= capR * capR) {
            final dist = sqrt(distSq);
            final entryAngle = atan2(dy, dx);

            // Check hazard shields
            if (node.shieldStarts.isNotEmpty && !node.smashed) {
              final hitShield = _hitsShield(entryAngle, node);
              if (hitShield) {
                if (isFever) {
                  node.smashed = true;
                  final smashPts = 50;
                  score += smashPts;
                  _checkBestScore();
                  shakeIntensity = 9.0;
                  NativeBridge.playSound('smash');
                  NativeBridge.hapticHeavy();
                  _spawnBurst(orbX, orbY, theme.danger, 22, speed: 240);
                  shockwaves.add(Shockwave(
                    x: node.x,
                    y: node.y,
                    maxRadius: capR * 2.2,
                    maxLife: 0.45,
                    color: theme.danger,
                  ));
                  floatingTexts.add(FloatingText(
                    text: 'YIKIM! +$smashPts',
                    x: node.x,
                    y: node.y + 30,
                    color: theme.gold,
                    fontSize: 20,
                  ));
                } else {
                  _triggerGameOver(theme, 'LAZERE ÇARPTIN!');
                  return;
                }
              }
            }

            _landOnNode(node, dist, capR, entryAngle, theme);
            captured = true;
            break;
          }
        }
        if (captured) break;

        // Check fall into plasma tide
        if (orbY < tideY + 8) {
          _triggerGameOver(theme, 'YÖRÜNGEDEN DÜŞTÜN!');
          return;
        }
      }

      trail.add(TrailPoint(orbX, orbY, isFever ? 0.55 : 0.36));
    }

    // Spawn more nodes ahead and prune far-behind entities
    while (nodes.last.y < camY + logicalHeight * 1.4) {
      _spawnNextNode();
    }
    final pruneY = camY - logicalHeight * 0.8;
    nodes.removeWhere((n) => n.y < pruneY && n != currentNode);
    shards.removeWhere((s) => s.y < pruneY || s.collected);
  }

  bool _hitsShield(double angle, OrbitNode node) {
    final normAngle = (angle % (2 * pi) + 2 * pi) % (2 * pi);
    const forgiveness = 0.08;
    for (final start in node.shieldStarts) {
      final s = (start % (2 * pi) + 2 * pi) % (2 * pi);
      final end = (s + node.shieldSweep) % (2 * pi);
      final sForg = (s + forgiveness) % (2 * pi);
      final eForg = (end - forgiveness + 2 * pi) % (2 * pi);
      if (node.shieldSweep - 2 * forgiveness <= 0) continue;
      if (sForg <= eForg) {
        if (normAngle >= sForg && normAngle <= eForg) return true;
      } else {
        if (normAngle >= sForg || normAngle <= eForg) return true;
      }
    }
    return false;
  }

  void _landOnNode(
    OrbitNode node,
    double dist,
    double capR,
    double entryAngle,
    GameTheme theme,
  ) {
    final skipped = (node.index - currentNode.index) > 1;
    final isPerfect = dist <= node.perfectRadius;
    final isCloseCall = !isPerfect && dist >= capR * 0.83;

    // Angular momentum direction
    final rx = orbX - node.x;
    final ry = orbY - node.y;
    final cross = rx * orbVy - ry * orbVx;
    orbitDir = cross >= 0 ? 1 : -1;
    orbitAngle = entryAngle;

    currentNode = node;
    node.visited = true;
    node.landAnim = 1.0;
    isOrbiting = true;
    targetCamY = max(targetCamY, node.y);

    final mult = isFever ? 2 : 1;

    if (isPerfect) {
      combo += 1;
      if (combo > maxCombo) maxCombo = combo;
      final pts = (20 + combo * 5) * mult;
      score += pts;
      shakeIntensity = 5.5;
      NativeBridge.playSound('perfect', combo: combo);
      NativeBridge.hapticMedium();
      _spawnBurst(node.x, node.y, theme.primary, 18, speed: 200);
      shockwaves.add(Shockwave(
        x: node.x,
        y: node.y,
        maxRadius: capR * 1.9,
        maxLife: 0.42,
        color: theme.primary,
      ));
      floatingTexts.add(FloatingText(
        text: combo > 1 ? 'MÜKEMMEL! x$combo' : 'MÜKEMMEL! +$pts',
        x: node.x,
        y: node.y + 34,
        color: theme.primary,
        fontSize: 20,
      ));
      if (!isFever) {
        _addFever(0.26, theme);
      }
    } else if (isCloseCall) {
      combo = 0;
      final pts = 22 * mult;
      score += pts;
      NativeBridge.playSound('land');
      NativeBridge.hapticLight();
      _spawnBurst(orbX, orbY, theme.secondary, 12, speed: 150);
      floatingTexts.add(FloatingText(
        text: 'SON ANDA! +$pts',
        x: node.x,
        y: node.y + 30,
        color: theme.secondary,
        fontSize: 17,
      ));
    } else {
      combo = 0;
      final pts = 10 * mult;
      score += pts;
      NativeBridge.playSound('land');
      NativeBridge.hapticLight();
      _spawnBurst(orbX, orbY, Colors.white, 8, speed: 110);
      shockwaves.add(Shockwave(
        x: node.x,
        y: node.y,
        maxRadius: capR * 1.4,
        maxLife: 0.30,
        color: theme.primary.withValues(alpha: 0.6),
      ));
    }

    if (skipped) {
      final skipPts = 40 * mult;
      score += skipPts;
      floatingTexts.add(FloatingText(
        text: 'ATLAYIŞ! +$skipPts',
        x: node.x,
        y: node.y + 56,
        color: theme.gold,
        fontSize: 18,
      ));
    }

    _checkBestScore();
    onStateChanged?.call();
  }

  void _addFever(double amount, GameTheme theme) {
    feverMeter = (feverMeter + amount).clamp(0.0, 1.0);
    if (feverMeter >= 1.0) {
      feverTimeLeft = 5.5;
      shakeIntensity = 8.0;
      NativeBridge.playSound('fever');
      NativeBridge.hapticHeavy();
      shockwaves.add(Shockwave(
        x: orbX,
        y: orbY,
        maxRadius: 150,
        maxLife: 0.55,
        color: theme.gold,
      ));
      floatingTexts.add(FloatingText(
        text: 'AŞIRI YÜK! 2x',
        x: logicalWidth / 2,
        y: orbY + 48,
        color: theme.gold,
        fontSize: 24,
        maxLife: 1.1,
      ));
    }
  }

  void _checkBestScore() {
    if (score > bestScore) {
      bestScore = score;
      isNewBest = true;
    }
  }

  void _triggerGameOver(GameTheme theme, String reason) {
    state = GameState.gameOver;
    gameOverCooldown = 0.35;
    shakeIntensity = 14.0;
    NativeBridge.playSound('gameover');
    NativeBridge.hapticHeavy();
    _spawnBurst(orbX, orbY, theme.danger, 32, speed: 280);
    _spawnBurst(orbX, orbY, theme.primary, 16, speed: 200);
    shockwaves.add(Shockwave(
      x: orbX,
      y: orbY,
      maxRadius: 140,
      maxLife: 0.55,
      color: theme.danger,
    ));
    floatingTexts.add(FloatingText(
      text: reason,
      x: orbX.clamp(90.0, logicalWidth - 90.0),
      y: orbY + 30,
      color: theme.danger,
      fontSize: 18,
      maxLife: 1.0,
    ));
    NativeBridge.setInt('best_score', bestScore);
    NativeBridge.setInt('total_shards', totalShards);
    onStateChanged?.call();
  }

  void _spawnBurst(double x, double y, Color color, int count, {double speed = 160}) {
    for (int i = 0; i < count; i++) {
      final a = _rng.nextDouble() * 2 * pi;
      final spd = speed * (0.35 + _rng.nextDouble() * 0.85);
      particles.add(Particle(
        x: x,
        y: y,
        vx: cos(a) * spd,
        vy: sin(a) * spd,
        maxLife: 0.35 + _rng.nextDouble() * 0.35,
        size: 2.0 + _rng.nextDouble() * 3.5,
        color: color,
      ));
    }
  }

  void _updateEffects(double dt) {
    for (int i = particles.length - 1; i >= 0; i--) {
      final p = particles[i];
      p.life -= dt;
      if (p.life <= 0) {
        particles.removeAt(i);
      } else {
        p.x += p.vx * dt;
        p.y += p.vy * dt;
        p.vx *= 0.96;
        p.vy *= 0.96;
      }
    }

    for (int i = shockwaves.length - 1; i >= 0; i--) {
      final sw = shockwaves[i];
      sw.life -= dt;
      if (sw.life <= 0) {
        shockwaves.removeAt(i);
      } else {
        final t = 1.0 - (sw.life / sw.maxLife);
        sw.radius = 8.0 + (sw.maxRadius - 8.0) * (1.0 - pow(1.0 - t, 3));
      }
    }

    for (int i = floatingTexts.length - 1; i >= 0; i--) {
      final ft = floatingTexts[i];
      ft.life -= dt;
      if (ft.life <= 0) {
        floatingTexts.removeAt(i);
      } else {
        ft.y += ft.vy * dt;
        ft.vy *= 0.94;
      }
    }

    for (int i = trail.length - 1; i >= 0; i--) {
      trail[i].life -= dt;
      if (trail[i].life <= 0) {
        trail.removeAt(i);
      }
    }
  }
}
