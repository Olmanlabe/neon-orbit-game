import 'dart:math';
import 'package:flutter/material.dart';
import 'native_bridge.dart';
import 'skins_missions.dart';
import 'themes.dart';

enum GameState { menu, playing, gameOver }

enum GameMode { classic, daily, sprint, zen, hardcore }

enum DailyRule { diamondRain, fastOrbits, laserStorm, lowGravity }

enum NodeType {
  normal,
  timed,
  reverse,
  gravity,
  boss,
  treasure,
  boost,
  repulsor,
  pulsar,
  fragile,
}

enum PowerUpType { magnet, shield, slowMo }

enum VisualCosmicEvent { none, solarEclipse, meteorShower, cosmicAurora }

class SpaceMeteor {
  double x;
  double y;
  double startX;
  double startY;
  double vx;
  double vy;
  double radius;
  double telegraphLeft;
  double rotAngle;
  bool destroyed;

  SpaceMeteor({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    this.radius = 30.0,
    this.telegraphLeft = 1.20,
    this.rotAngle = 0.0,
    this.destroyed = false,
  })  : startX = x,
        startY = y;

  bool get isActive => telegraphLeft <= 0.0 && !destroyed;
}

class OrbitNode {
  final int index;
  final NodeType type;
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
  bool boostUsed = false;
  double landAnim;
  double timedMax;
  double timedLeft;
  double recoilX = 0.0;
  double recoilY = 0.0;
  double recoilVx = 0.0;
  double recoilVy = 0.0;
  double scaleSpring = 1.0;
  double scaleVel = 0.0;
  double binaryCenterX;
  double binaryCenterY;
  double binaryOrbitR;
  double binaryAngle;
  double binarySpeed;
  double pulsarPhase;
  double fragileCrack = 0.0;
  double fragileDecayLeft = -1.0;
  bool shattered = false;

  OrbitNode({
    required this.index,
    this.type = NodeType.normal,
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
    this.timedMax = 3.2,
    this.timedLeft = 3.2,
    this.binaryCenterX = 0.0,
    this.binaryCenterY = 0.0,
    this.binaryOrbitR = 0.0,
    this.binaryAngle = 0.0,
    this.binarySpeed = 0.0,
    this.pulsarPhase = 0.0,
  }) : shieldStarts = shieldStarts ?? [];

  bool get isBinary => binaryOrbitR > 0.0;
  bool get isPulsarPeak =>
      type == NodeType.pulsar && (pulsarPhase >= 0.78 || pulsarPhase <= 0.14);

  void applyImpulse(double ix, double iy, double scaleImpulse) {
    recoilVx += ix;
    recoilVy += iy;
    scaleVel += scaleImpulse;
  }

  void update(double dt, double time, double slowFactor) {
    if (shattered) return;
    if (binaryOrbitR > 0) {
      if (moveAmp > 0) {
        binaryCenterX = baseX + sin(time * moveSpeed + movePhase) * moveAmp;
      }
      binaryAngle = (binaryAngle + binarySpeed * slowFactor * dt) % (2 * pi);
      x = binaryCenterX + cos(binaryAngle) * binaryOrbitR;
      y = binaryCenterY + sin(binaryAngle) * binaryOrbitR;
    } else if (moveAmp > 0) {
      x = baseX + sin(time * moveSpeed + movePhase) * moveAmp;
    }
    if (type == NodeType.pulsar) {
      pulsarPhase = (pulsarPhase + 0.58 * slowFactor * dt) % 1.0;
    }
    if (shieldStarts.isNotEmpty && !smashed) {
      for (int i = 0; i < shieldStarts.length; i++) {
        shieldStarts[i] =
            (shieldStarts[i] + shieldRotSpeed * slowFactor * dt) % (2 * pi);
      }
    }
    if (landAnim > 0) {
      landAnim = max(0.0, landAnim - dt * 1.15);
    }

    // Slower, clearly visible damped spring recoil (~0.8s settle)
    final ax = -75.0 * recoilX - 4.6 * recoilVx;
    final ay = -75.0 * recoilY - 4.6 * recoilVy;
    recoilVx += ax * dt;
    recoilVy += ay * dt;
    recoilX = (recoilX + recoilVx * dt).clamp(-20.0, 20.0);
    recoilY = (recoilY + recoilVy * dt).clamp(-20.0, 20.0);

    // Lush elastic scale bounce (~0.75s settle)
    final sa = -85.0 * (scaleSpring - 1.0) - 4.5 * scaleVel;
    scaleVel += sa * dt;
    scaleSpring = (scaleSpring + scaleVel * dt).clamp(0.76, 1.30);
  }

  double currentCaptureRadius(double time) {
    if (pulseAmp <= 0) return captureRadius;
    return captureRadius + sin(time * 3.5 + pulsePhase) * pulseAmp;
  }
}

class Bumper {
  double x;
  double y;
  double radius;
  double hitAnim;
  double cooldown;

  Bumper({
    required this.x,
    required this.y,
    this.radius = 17.0,
    this.hitAnim = 0.0,
    this.cooldown = 0.0,
  });
}

class PortalPair {
  double entryX;
  double entryY;
  double exitX;
  double exitY;
  double radius;
  double cooldown;
  double pulseAnim;

  PortalPair({
    required this.entryX,
    required this.entryY,
    required this.exitX,
    required this.exitY,
    this.radius = 18.0,
    this.cooldown = 0.0,
    this.pulseAnim = 0.0,
  });
}

class GlassBarrier {
  double x;
  double y;
  double width;
  double height;
  bool broken;
  double flashAnim;

  GlassBarrier({
    required this.x,
    required this.y,
    this.width = 74.0,
    this.height = 10.0,
    this.broken = false,
    this.flashAnim = 0.0,
  });
}

class EnergyShard {
  double x;
  double y;
  bool collected;
  double phase;
  double? startX;
  double? startY;
  double? targetX;
  double? targetY;
  double spawnDelay;
  double spawnProgress;
  double spawnScale;

  EnergyShard({
    required this.x,
    required this.y,
    this.collected = false,
    this.phase = 0,
    this.startX,
    this.startY,
    this.targetX,
    this.targetY,
    this.spawnDelay = 0.0,
    this.spawnProgress = 1.0,
    this.spawnScale = 1.0,
  });

  void updateAnim(double dt) {
    if (spawnProgress >= 1.0 || targetX == null || targetY == null) {
      spawnScale = 1.0;
      return;
    }
    if (spawnDelay > 0) {
      spawnDelay = max(0.0, spawnDelay - dt);
      spawnScale = 0.0;
      return;
    }
    spawnProgress = (spawnProgress + dt * 2.35).clamp(0.0, 1.0);
    // Smooth easeOutCubic position glide + subtle easeOutBack scale pop
    final t = spawnProgress;
    final posEase = 1.0 - pow(1.0 - t, 3).toDouble();
    final sx = startX ?? x;
    final sy = startY ?? y;
    x = sx + (targetX! - sx) * posEase;
    y = sy + (targetY! - sy) * posEase;
    const c1 = 1.70158;
    const c3 = c1 + 1.0;
    final back = 1.0 + c3 * pow(t - 1.0, 3).toDouble() + c1 * pow(t - 1.0, 2).toDouble();
    spawnScale = back.clamp(0.0, 1.25);
  }
}

class PowerUpItem {
  final PowerUpType type;
  double x;
  double y;
  bool collected;
  double phase;

  PowerUpItem({
    required this.type,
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
  static const double fixedDt = 1.0 / 120.0;
  static const double comboMaxTime = 2.2;
  static const double minAimDrag = 14.0;
  static const double maxAimDrag = 140.0;
  static const int reviveCost = 150;
  static const double sprintDuration = 60.0;

  Random _rng = Random();
  final PersistentProfile profile = PersistentProfile();

  GameState state = GameState.menu;
  GameMode mode = GameMode.classic;
  bool devMode = false;
  bool isTutorial = false;
  int tutorialStep = 0;
  bool tutorialCompleted = false;

  int score = 0;
  int bestScore = 0;
  int dailyBest = 0;
  int sprintBest = 0;
  int hardcoreBest = 0;
  double bestHeight = 0.0;
  bool passedRecordLine = false;
  double recordBannerTimer = 0.0;
  double camZoom = 1.0;
  double flowIntensity = 0.0;
  double tideDangerIntensity = 0.0;
  int runShards = 0;
  int runSlingshots = 0;
  int runWallBounces = 0;
  int runShieldsSmashed = 0;
  int totalShards = 0;
  double sprintTimeLeft = sprintDuration;

  int combo = 0;
  int maxCombo = 0;
  double comboTimeLeft = 0.0;
  double comboPopAnim = 0.0;
  bool hasShotOnce = false;
  bool isNewBest = false;
  bool usedRevive = false;
  bool bouncedThisFlight = false;
  int lastRunScore = 0;
  int lastRunMaxCombo = 0;
  int lastRunBest = 0;
  bool lastRunIsNewBest = false;
  GameMode lastRunMode = GameMode.classic;
  String lastRunTitle = 'Yörünge Kâşifi';

  String get currentRunTitle {
    if (runSlingshots >= 2) return 'Yerçekimi Bükücü';
    if (runShieldsSmashed >= 2) return 'Lazer Avcısı';
    if (maxCombo >= 10) return 'Kombo Makinesi';
    if (runWallBounces >= 3) return 'Duvar Sihirbazı';
    if (mode == GameMode.hardcore && score >= 800) return 'Usta Tırmanıcı';
    if (mode == GameMode.sprint && score >= 400) return 'Hız Şeytanı';
    if (isNewBest && score > 0) return 'Rekor Kıran';
    if (score >= 1500) return 'Gökyüzü Yolcusu';
    return 'Yörünge Kâşifi';
  }
  bool sensitiveAim = false;
  int _lastSprintTickSec = 11;
  VoidCallback? onHudChanged;
  void Function(String tag, String title, int rewardShards)?
      onBannerNotification;

  // Slingshot drag-to-aim state (screen coordinates)
  bool isAiming = false;
  double aimStartX = 0.0;
  double aimStartY = 0.0;
  double aimCurrX = 0.0;
  double aimCurrY = 0.0;
  int _lastAimTickStep = 0;

  static DailyRule get todayDailyRule {
    final seed = int.tryParse(todayDateKey) ?? 20261223;
    return DailyRule.values[seed % DailyRule.values.length];
  }

  DailyRule? get activeDailyRule =>
      (!isTutorial && mode == GameMode.daily) ? todayDailyRule : null;

  static String dailyRuleTitle(DailyRule rule) {
    switch (rule) {
      case DailyRule.diamondRain:
        return 'Elmas Yağmuru 2x';
      case DailyRule.fastOrbits:
        return 'Hızlı Yörüngeler';
      case DailyRule.laserStorm:
        return 'Lazer Fırtınası';
      case DailyRule.lowGravity:
        return 'Süper Sıçrayış';
    }
  }

  static String dailyRuleSubtitle(DailyRule rule) {
    switch (rule) {
      case DailyRule.diamondRain:
        return 'Tüm kristaller 2 kat ♦ verir';
      case DailyRule.fastOrbits:
        return 'Yörüngeler +%35 hızlı · puan +%25';
      case DailyRule.laserStorm:
        return 'Daha fazla lazer · kırınca +2 ♦';
      case DailyRule.lowGravity:
        return 'Düşük yerçekimi · dev yörünge kavisleri';
    }
  }

  double get effectiveGravity =>
      activeDailyRule == DailyRule.lowGravity ? gravity * 0.84 : gravity;

  int get nodesToRecord {
    if (mode != GameMode.classic ||
        state != GameState.playing ||
        isTutorial ||
        passedRecordLine ||
        bestHeight <= 50) {
      return 0;
    }
    final rem = bestHeight - currentNode.y;
    if (rem <= 0) return 0;
    int count = 0;
    for (final n in nodes) {
      if (n.y > currentNode.y + 8 && n.y <= bestHeight + 35) {
        count++;
      }
    }
    if (count == 0) {
      count = (rem / 172.0).ceil();
    }
    return count.clamp(1, 99);
  }

  static const List<(double minY, String name, String sub)> altitudeLayers = [
    (0.0, 'ATMOSFER', '0m'),
    (1400.0, 'YÖRÜNGE', '1.400m'),
    (3200.0, 'NEBULA', '3.200m'),
    (5400.0, 'DERİN UZAY', '5.400m'),
    (8200.0, 'TEKİLLİK', '8.200m'),
  ];

  int currentAltitudeLayer = 0;
  double altitudeBannerTimer = 0.0;
  String altitudeBannerTitle = '';
  String altitudeBannerSub = '';

  // Purely visual cosmic spectacles (zero gameplay/physics impact!)
  VisualCosmicEvent activeVisualEvent = VisualCosmicEvent.none;
  double visualEventTimer = 0.0;
  double visualEventCooldown = 24.0;
  double visualEventBannerTimer = 0.0;

  double get visualEventIntensity {
    if (activeVisualEvent == VisualCosmicEvent.none || visualEventTimer <= 0) {
      return 0.0;
    }
    const total = 12.0;
    final elapsed = total - visualEventTimer;
    if (elapsed < 2.0) return (elapsed / 2.0).clamp(0.0, 1.0);
    if (visualEventTimer < 2.0) return (visualEventTimer / 2.0).clamp(0.0, 1.0);
    return 1.0;
  }

  String get visualEventLabel {
    switch (activeVisualEvent) {
      case VisualCosmicEvent.solarEclipse:
        return 'GÜNEŞ TUTULMASI';
      case VisualCosmicEvent.meteorShower:
        return 'YILDIZ YAĞMURU';
      case VisualCosmicEvent.cosmicAurora:
        return 'KUZEY IŞIKLARI';
      case VisualCosmicEvent.none:
        return '';
    }
  }

  int get masteryXp => computeMasteryXp(
        bestScore: bestScore,
        hardcoreBest: hardcoreBest,
        allTimeMaxCombo: profile.allTimeMaxCombo,
        totalSlingshots: profile.totalSlingshots,
        totalShieldsSmashed: profile.totalShieldsSmashed,
        unlockedBadgesCount: profile.unlockedBadges.length,
        totalGames: profile.totalGames,
        bonusMasteryXp: profile.bonusMasteryXp,
      );

  CosmicRank get currentCosmicRank => cosmicRankForXp(masteryXp);
  CosmicRank? get nextCosmicRank => nextCosmicRankForXp(masteryXp);
  int get ascensionLevel => cosmicAscensionLevel(masteryXp);
  int get cycleMasteryXp => cosmicCycleXp(masteryXp);
  String get fullCosmicRankTitle => formatFullRankTitle(masteryXp);

  // Active theme index (synced from main.dart for Star Polish visuals)
  int activeThemeIdx = 0;

  bool get isThemePolished => profile.polishedThemes.contains(activeThemeIdx);
  bool get isSkinPolished =>
      profile.polishedSkins.contains(profile.selectedSkinIdx);
  bool get isTrailPolished =>
      profile.polishedTrails.contains(profile.selectedTrailIdx);
  bool get isNodePolished =>
      profile.polishedNodes.contains(profile.selectedNodeIdx);
  bool get isImpactPolished =>
      profile.polishedImpacts.contains(profile.selectedImpactIdx);

  // Pre-Run Boosters (only available in Classic & 60s Sprint for fair competition)
  bool armedShieldBoost = false;
  bool armedHeadStartBoost = false;
  bool armedDoubleShardsBoost = false;
  bool activeDoubleShardsRun = false;
  int _doubledShardsAwarded = 0;

  bool get boostersAllowed =>
      mode == GameMode.classic || mode == GameMode.sprint;

  int get armedBoostCost {
    if (!boostersAllowed) return 0;
    int sum = 0;
    if (armedShieldBoost) sum += kBoostShieldCost;
    if (armedHeadStartBoost) sum += kBoostHeadStartCost;
    if (armedDoubleShardsBoost) sum += kBoostDoubleShardsCost;
    return sum;
  }

  /// Spend shards at the Cosmic Altar to gain permanent Mastery / Ascension XP.
  Future<bool> offerAltarXp(int cost, int xpGain) async {
    if (!devMode && totalShards < cost) return false;
    if (!devMode) {
      totalShards -= cost;
      await NativeBridge.setInt('total_shards', totalShards);
      await profile.saveBonusMasteryXp(profile.bonusMasteryXp + xpGain);
    } else {
      profile.bonusMasteryXp += xpGain;
    }
    NativeBridge.playSound('unlock');
    NativeBridge.hapticMedium();
    return true;
  }

  /// Upgrade the infinite Orbelis Monument for permanent prestige.
  Future<bool> upgradeMonument() async {
    final cost = monumentUpgradeCost(profile.monumentLevel);
    if (!devMode && totalShards < cost) return false;
    if (!devMode) {
      totalShards -= cost;
      await NativeBridge.setInt('total_shards', totalShards);
      await profile.saveMonumentLevel(profile.monumentLevel + 1);
    } else {
      profile.monumentLevel += 1;
    }
    NativeBridge.playSound('unlock');
    NativeBridge.hapticHeavy();
    return true;
  }

  /// Spend 100 shards to immediately reroll the active mission.
  Future<bool> rerollActiveMission() async {
    if (!devMode && totalShards < kMissionRerollCost) return false;
    if (!devMode) {
      totalShards -= kMissionRerollCost;
      await NativeBridge.setInt('total_shards', totalShards);
      await profile.rerollMission();
    } else {
      profile.missionIndex = (profile.missionIndex + 1) % missionPool.length;
      profile.missionProgress = 0;
    }
    NativeBridge.playSound('shard');
    NativeBridge.hapticLight();
    return true;
  }

  int altitudeLayerForY(double y) {
    int idx = 0;
    for (int i = altitudeLayers.length - 1; i >= 0; i--) {
      if (y >= altitudeLayers[i].$1) {
        idx = i;
        break;
      }
    }
    return idx;
  }

  OrbitNode? activeGravityNode;
  double activeGravityStrength = 0.0;

  double gravityFieldRadiusFor(OrbitNode node) {
    if (node.type == NodeType.gravity) return node.captureRadius * 2.85;
    if (node.type == NodeType.repulsor) return node.captureRadius * 2.25;
    if (node.type == NodeType.treasure || node.type == NodeType.boss) {
      return node.captureRadius * 1.36;
    }
    return node.captureRadius * 1.62;
  }

  /// Inverse-square gravitational & anti-gravity field around every node:
  /// - Purple (gravity): wide attractive field (inverse-square slingshot & capture)
  /// - Ice-white (repulsor): inverse-square outward push (anti-gravity deflection!)
  /// - Yellow (treasure/boss): narrower field, stronger gravitational pull
  ({double vx, double vy, OrbitNode? pulledBy, double pullStrength})
      applyNodeGravity(
    double px,
    double py,
    double vx,
    double vy,
    double dt, {
    OrbitNode? ignoreNode,
  }) {
    const double slowThreshold = 460.0;
    OrbitNode? bestNode;
    double bestStrength = 0.0;

    for (final node in nodes) {
      if (node == ignoreNode || node.shattered) continue;
      final dx = node.x - px;
      final dy = node.y - py;
      final fieldR = gravityFieldRadiusFor(node);
      final d2 = dx * dx + dy * dy;
      if (d2 >= fieldR * fieldR || d2 <= 25.0) continue;

      final d = sqrt(d2);
      final nx = dx / d;
      final ny = dy / d;
      final spd = sqrt(vx * vx + vy * vy);
      final isPurple = node.type == NodeType.gravity;
      final isRepulsor = node.type == NodeType.repulsor;
      final isYellow =
          node.type == NodeType.treasure || node.type == NodeType.boss;

      // Smooth inverse-square law: peaks sharply near center, vanishes smoothly at fieldR
      final softR = node.captureRadius * 0.72;
      final invSq = (softR * softR) / (d2 + softR * softR);
      final boundaryFade = (1.0 - d2 / (fieldR * fieldR)).clamp(0.0, 1.0);
      final strength = (invSq * boundaryFade * 2.2).clamp(0.0, 1.0);

      if (isRepulsor) {
        // Outward anti-gravity inverse-square push!
        final push = 2550.0 * invSq * boundaryFade;
        vx -= nx * push * dt;
        vy -= ny * push * dt;
      } else {
        final double massMult = isYellow ? 1.75 : (isPurple ? 1.48 : 1.0);
        final double baseG = isPurple ? 2650.0 : (isYellow ? 2450.0 : 1750.0);

        if (spd > slowThreshold) {
          // High-speed inverse-square slingshot deflection
          final pull = baseG * massMult * invSq * boundaryFade;
          vx += nx * pull * dt;
          vy += ny * pull * dt;
        } else {
          // Speed & proximity dependent orbital capture pull
          final slowRatio =
              ((slowThreshold - spd) / slowThreshold).clamp(0.0, 1.0);
          final pull = baseG *
              massMult *
              invSq *
              boundaryFade *
              (1.05 + slowRatio * 1.25);
          final damp = exp(-(1.2 + 2.4 * slowRatio * strength) * dt);
          vx = vx * damp + nx * pull * dt;
          vy = vy * damp + ny * pull * dt;
        }
      }

      if (strength > bestStrength) {
        bestStrength = strength;
        bestNode = node;
      }
    }

    return (vx: vx, vy: vy, pulledBy: bestNode, pullStrength: bestStrength);
  }

  double get effectiveMaxAimDrag => sensitiveAim ? 94.0 : maxAimDrag;

  double get aimDragDist {
    final dx = aimStartX - aimCurrX;
    final dy = aimCurrY - aimStartY;
    return sqrt(dx * dx + dy * dy);
  }

  double get aimPower {
    if (!isAiming) return 0.0;
    final d = aimDragDist;
    if (d < minAimDrag) return 0.0;
    return ((d - minAimDrag) / (effectiveMaxAimDrag - minAimDrag))
        .clamp(0.0, 1.0);
  }

  bool get hasValidAim => isAiming && aimDragDist >= minAimDrag;

  double get aimLaunchSpeed {
    final base = 520.0 + aimPower * 400.0;
    return isFever ? base * 1.12 : base;
  }

  double get aimVx {
    final dx = aimStartX - aimCurrX;
    final dy = aimCurrY - aimStartY;
    final d = sqrt(dx * dx + dy * dy);
    if (d < 1.0) return 0.0;
    return (dx / d) * aimLaunchSpeed;
  }

  double get aimVy {
    final dx = aimStartX - aimCurrX;
    final dy = aimCurrY - aimStartY;
    final d = sqrt(dx * dx + dy * dy);
    if (d < 1.0) return 0.0;
    return (dy / d) * aimLaunchSpeed;
  }

  static String get todayDateKey {
    final now = DateTime.now();
    return '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
  }

  int get activeModeBest {
    switch (mode) {
      case GameMode.daily:
        return dailyBest;
      case GameMode.sprint:
        return sprintBest;
      case GameMode.hardcore:
        return hardcoreBest;
      case GameMode.classic:
      case GameMode.zen:
        return bestScore;
    }
  }

  // Fever / Overdrive
  double feverMeter = 0.0;
  double feverTimeLeft = 0.0;
  bool get isFever => feverTimeLeft > 0;

  // Active Power-ups
  double magnetTimeLeft = 0.0;
  double slowMoTimeLeft = 0.0;
  bool hasShield = false;
  double invulnTimeLeft = 0.0;
  double portalGraceTime = 0.0;

  // Hit-stop
  double hitStopLeft = 0.0;
  String? _pendingDeathReason;
  GameTheme? _pendingDeathTheme;

  // Camera & Tide
  double camY = 0.0;
  double targetCamY = 0.0;
  double tideY = -260.0;
  double shakeIntensity = 0.0;
  double time = 0.0;
  double logicalHeight = 800.0;
  double _accumulator = 0.0;
  int _lastMusicIntensity = -1;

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
  double currentOrbitRadius = 38.0;
  double orbitRadiusVel = 0.0;
  double orbitAngularBoost = 0.0;
  double captureTetherAlpha = 0.0;
  double orbStretch = 1.0;
  double orbStretchVel = 0.0;
  double orbHeading = 0.0;
  double gameOverCooldown = 0.0;

  // World entities
  final List<OrbitNode> nodes = [];
  final List<EnergyShard> shards = [];
  final List<PowerUpItem> powerUps = [];
  final List<Bumper> bumpers = [];
  final List<PortalPair> portals = [];
  final List<GlassBarrier> barriers = [];
  final List<SpaceMeteor> meteors = [];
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
    final starRng = Random(101);
    for (int i = 0; i < 65; i++) {
      stars.add(Star(
        starRng.nextDouble() * logicalWidth,
        starRng.nextDouble() * 1200 - 200,
        0.8 + starRng.nextDouble() * 1.8,
        0.2 + starRng.nextDouble() * 0.6,
        0.15 + starRng.nextDouble() * 0.35,
      ));
    }
  }

  int currentRunSeed = 1000;
  int? challengeSeed;
  int? challengeTargetScore;
  bool challengeBeaten = false;
  bool usedPortalThisFlight = false;
  bool nearMissThisFlight = false;
  double meteorSpawnCooldown = 6.0;
  final Set<int> _slingshotDeflectedNodes = {};
  final Set<int> _repulsorDeflectedNodes = {};

  bool get isChallenge => challengeSeed != null && challengeTargetScore != null;

  void resetWorld({bool toMenu = false, int? customSeed}) {
    if (customSeed != null) {
      currentRunSeed = customSeed;
      _rng = Random(customSeed);
    } else if (mode == GameMode.daily) {
      final seed = int.tryParse(todayDateKey) ?? 20261222;
      currentRunSeed = seed;
      _rng = Random(seed);
    } else {
      currentRunSeed = 1000 + Random().nextInt(9000);
      _rng = Random(currentRunSeed);
    }
    if (toMenu) {
      challengeSeed = null;
      challengeTargetScore = null;
      challengeBeaten = false;
    }

    state = toMenu ? GameState.menu : GameState.playing;
    score = 0;
    runShards = 0;
    runSlingshots = 0;
    runWallBounces = 0;
    runShieldsSmashed = 0;
    combo = 0;
    maxCombo = 0;
    comboTimeLeft = 0.0;
    comboPopAnim = 0.0;
    hasShotOnce = false;
    isAiming = false;
    _lastAimTickStep = 0;
    isNewBest = false;
    sprintTimeLeft = sprintDuration;
    _lastSprintTickSec = 11;
    passedRecordLine = mode != GameMode.classic || bestHeight <= 50;
    recordBannerTimer = 0.0;
    currentAltitudeLayer = 0;
    altitudeBannerTimer = 0.0;
    altitudeBannerTitle = '';
    altitudeBannerSub = '';
    activeVisualEvent = VisualCosmicEvent.none;
    visualEventTimer = 0.0;
    visualEventCooldown = 24.0;
    visualEventBannerTimer = 0.0;
    camZoom = 1.0;
    flowIntensity = 0.0;
    tideDangerIntensity = 0.0;
    activeGravityNode = null;
    activeGravityStrength = 0.0;
    _slingshotDeflectedNodes.clear();
    _repulsorDeflectedNodes.clear();
    isTutorial = false;
    tutorialStep = 0;
    tutorialCompleted = false;
    usedRevive = false;
    bouncedThisFlight = false;
    usedPortalThisFlight = false;
    nearMissThisFlight = false;
    meteorSpawnCooldown = 6.0;
    feverMeter = 0.0;
    feverTimeLeft = 0.0;
    magnetTimeLeft = 0.0;
    slowMoTimeLeft = 0.0;
    hasShield = false;
    invulnTimeLeft = 0.0;
    portalGraceTime = 0.0;
    hitStopLeft = 0.0;
    _pendingDeathReason = null;
    _pendingDeathTheme = null;
    camY = 0.0;
    targetCamY = 0.0;
    tideY = -300.0;
    shakeIntensity = 0.0;
    gameOverCooldown = 0.0;
    _accumulator = 0.0;
    _lastMusicIntensity = -1;

    nodes.clear();
    shards.clear();
    powerUps.clear();
    bumpers.clear();
    portals.clear();
    barriers.clear();
    meteors.clear();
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
    currentOrbitRadius = startNode.orbitRadius;
    orbitRadiusVel = 0.0;
    orbitAngularBoost = 0.0;
    captureTetherAlpha = 0.0;
    orbStretch = 1.0;
    orbStretchVel = 0.0;
    orbX = startNode.x + cos(orbitAngle) * currentOrbitRadius;
    orbY = startNode.y + sin(orbitAngle) * currentOrbitRadius;
    orbVx = 0;
    orbVy = 0;

    for (int i = 1; i <= 10; i++) {
      _spawnNextNode();
    }
  }

  void startGame() {
    challengeSeed = null;
    challengeTargetScore = null;
    challengeBeaten = false;
    resetWorld(toMenu: false);
    activeDoubleShardsRun = false;
    _doubledShardsAwarded = 0;

    // Apply armed Pre-Run Boosters (Classic & 60s Sprint only, auto-disarmed after launch)
    if (boostersAllowed && armedBoostCost > 0) {
      final cost = armedBoostCost;
      if (devMode || totalShards >= cost) {
        if (!devMode) {
          totalShards -= cost;
          NativeBridge.setInt('total_shards', totalShards);
        }
        if (armedShieldBoost) {
          hasShield = true;
        }
        if (armedDoubleShardsBoost) {
          activeDoubleShardsRun = true;
        }
        if (armedHeadStartBoost) {
          // Spawn cleanly up to node 25 and place player safely on Node 15
          while (nodes.length <= 25) {
            _spawnNextNode();
          }
          final startNode = nodes[15];
          startNode.shieldStarts.clear();
          startNode.shattered = false;
          currentNode = startNode;
          currentOrbitRadius = startNode.orbitRadius;
          orbitAngle = pi / 2;
          orbX = startNode.x + cos(orbitAngle) * currentOrbitRadius;
          orbY = startNode.y + sin(orbitAngle) * currentOrbitRadius;
          camY = startNode.y;
          targetCamY = startNode.y;
          tideY = startNode.y - 340.0;
          score = 1500;
          combo = 3;
          maxCombo = 3;
          comboTimeLeft = comboMaxTime;
          currentAltitudeLayer = altitudeLayerForY(camY);
          floatingTexts.add(FloatingText(
            text: 'HIZLI TIRMANIŞ! · 15. DÜĞÜM',
            x: logicalWidth * 0.5,
            y: startNode.y + 72,
            color: const Color(0xFFFFD166),
            fontSize: 15,
            maxLife: 1.5,
          ));
        }
      }
      armedShieldBoost = false;
      armedHeadStartBoost = false;
      armedDoubleShardsBoost = false;
    }

    if (!devMode) {
      profile.totalGames += 1;
    }
    NativeBridge.playSound('launch');
    NativeBridge.hapticLight();
    onStateChanged?.call();
    Future.delayed(const Duration(milliseconds: 70), () {
      if (!devMode) {
        profile.saveStats();
      }
      if (state == GameState.playing) {
        NativeBridge.startMusic();
        _syncMusicIntensity();
      }
    });
  }

  /// Launches a deterministic Friend Challenge on the exact same map seed with a target score.
  void startChallenge(int seed, int targetScore) {
    mode = GameMode.classic;
    challengeSeed = seed;
    challengeTargetScore = targetScore;
    challengeBeaten = false;
    resetWorld(toMenu: false, customSeed: seed);
    if (!devMode) {
      profile.totalGames += 1;
    }
    NativeBridge.playSound('launch');
    NativeBridge.hapticLight();
    onStateChanged?.call();
    Future.delayed(const Duration(milliseconds: 70), () {
      if (!devMode) {
        profile.saveStats();
      }
      if (state == GameState.playing) {
        NativeBridge.startMusic();
        _syncMusicIntensity();
      }
    });
  }

  /// Launches a controlled 4-stage interactive tutorial (never alters real saves).
  void startTutorial() {
    resetWorld(toMenu: false);
    isTutorial = true;
    tutorialStep = 0;
    tutorialCompleted = false;
    passedRecordLine = true;

    nodes.clear();
    shards.clear();
    powerUps.clear();
    bumpers.clear();
    portals.clear();
    barriers.clear();

    final n0 = OrbitNode(
      index: 0,
      baseX: logicalWidth / 2,
      x: logicalWidth / 2,
      y: 120,
      captureRadius: 62,
      perfectRadius: 20,
      orbitRadius: 44,
      orbitSpeed: 2.0,
      visited: true,
    );
    // Stage 0 -> 1: Straight upward slingshot launch
    final n1 = OrbitNode(
      index: 1,
      baseX: logicalWidth / 2,
      x: logicalWidth / 2,
      y: 310,
      captureRadius: 62,
      perfectRadius: 22,
      orbitRadius: 44,
      orbitSpeed: 2.1,
    );
    // Stage 1 -> 2: Quick combo follow-up
    final n2 = OrbitNode(
      index: 2,
      baseX: logicalWidth * 0.34,
      x: logicalWidth * 0.34,
      y: 495,
      captureRadius: 60,
      perfectRadius: 22,
      orbitRadius: 44,
      orbitSpeed: 2.2,
    );
    // Stage 2 -> 3: Angle / wall bounce practice
    final n3 = OrbitNode(
      index: 3,
      baseX: logicalWidth * 0.72,
      x: logicalWidth * 0.72,
      y: 685,
      captureRadius: 60,
      perfectRadius: 22,
      orbitRadius: 44,
      orbitSpeed: 2.2,
    );
    // Stage 3 -> Done: Gentle slow-rotating coral laser arc dodge
    final n4 = OrbitNode(
      index: 4,
      baseX: logicalWidth / 2,
      x: logicalWidth / 2,
      y: 880,
      captureRadius: 62,
      perfectRadius: 24,
      orbitRadius: 46,
      orbitSpeed: 2.1,
      shieldStarts: [0.4],
      shieldSweep: 0.95,
      shieldRotSpeed: 0.95,
    );

    nodes.addAll([n0, n1, n2, n3, n4]);
    currentNode = n0;
    isOrbiting = true;
    orbitAngle = -pi / 2;
    orbitDir = 1;
    currentOrbitRadius = n0.orbitRadius;
    camY = 120;
    targetCamY = 120;
    tideY = -9999;
    orbX = n0.x + cos(orbitAngle) * n0.orbitRadius;
    orbY = n0.y + sin(orbitAngle) * n0.orbitRadius;

    NativeBridge.playSound('launch');
    NativeBridge.hapticLight();
    onStateChanged?.call();
  }

  bool canRevive() =>
      mode != GameMode.sprint &&
      mode != GameMode.zen &&
      mode != GameMode.hardcore &&
      !usedRevive &&
      (devMode || totalShards >= reviveCost) &&
      state == GameState.gameOver;

  void revive(GameTheme theme) {
    if (!canRevive()) return;
    if (!devMode) {
      totalShards -= reviveCost;
      NativeBridge.setInt('total_shards', totalShards);
    }
    usedRevive = true;

    OrbitNode target = currentNode;
    double bestDist = double.infinity;
    for (final n in nodes) {
      final d = (n.y - camY).abs();
      if (d < bestDist) {
        bestDist = d;
        target = n;
      }
    }

    currentNode = target;
    lastLeftNode = null;
    isOrbiting = true;
    orbitAngle = pi * 0.35;
    currentOrbitRadius = target.orbitRadius;
    orbitRadiusVel = 0.0;
    orbitAngularBoost = 0.0;
    captureTetherAlpha = 0.0;
    orbStretch = 1.0;
    orbStretchVel = 0.0;
    orbX = target.x + cos(orbitAngle) * currentOrbitRadius;
    orbY = target.y + sin(orbitAngle) * currentOrbitRadius;
    orbVx = 0;
    orbVy = 0;
    tideY = target.y - logicalHeight * 0.36;
    targetCamY = target.y;
    invulnTimeLeft = 2.0;
    hasShield = true;
    state = GameState.playing;

    NativeBridge.playSound('revive');
    NativeBridge.startMusic();
    _syncMusicIntensity();
    NativeBridge.hapticHeavy();
    _spawnBurst(orbX, orbY, theme.gold, 26, speed: 240);
    shockwaves.add(Shockwave(
      x: orbX,
      y: orbY,
      maxRadius: 140,
      maxLife: 0.5,
      color: theme.gold,
    ));
    floatingTexts.add(FloatingText(
      text: 'DEVAM!',
      x: orbX,
      y: orbY + 34,
      color: theme.gold,
      fontSize: 22,
    ));
    onStateChanged?.call();
  }

  void _spawnNextNode() {
    if (isTutorial) return;
    final prev = nodes.last;
    final idx = prev.index + 1;
    final difficulty = (idx / 38.0).clamp(0.0, 1.0);
    final isZen = mode == GameMode.zen;

    final dy = 148.0 + _rng.nextDouble() * (55.0 + difficulty * 35.0);
    final newY = prev.y + dy;

    double newX;
    if (idx == 1) {
      newX = logicalWidth / 2 + (_rng.nextBool() ? 65 : -65);
    } else {
      const minX = 68.0;
      const maxX = logicalWidth - 68.0;
      newX = minX + _rng.nextDouble() * (maxX - minX);
      if ((newX - prev.baseX).abs() < 45 && _rng.nextBool()) {
        newX = (newX < logicalWidth / 2)
            ? (newX + 95).clamp(minX, maxX)
            : (newX - 95).clamp(minX, maxX);
      }
    }

    final dRule = activeDailyRule;
    // Tension & Release Pacing: every 12 nodes, a 3-node "Altın Akış Koridoru" breather
    // lets skilled players recover rhythm and chain fast combos between intense waves.
    final isBreatherCorridor =
        idx >= 12 && (idx % 12 == 0 || idx % 12 == 1 || idx % 12 == 2);
    NodeType type = NodeType.normal;
    if (!isZen && !isBreatherCorridor) {
      if (idx % 25 == 0) {
        type = NodeType.boss;
      } else if (idx >= 12 && idx % 13 == 0) {
        type = NodeType.treasure;
      } else if (idx >= 10 && _rng.nextDouble() < 0.065) {
        type = NodeType.boost;
      } else if (idx >= 9 && _rng.nextDouble() < 0.10) {
        type = NodeType.pulsar;
      } else if (idx >= 11 && _rng.nextDouble() < 0.10) {
        type = NodeType.repulsor;
      } else if (idx >= 14 && _rng.nextDouble() < 0.11) {
        type = NodeType.fragile;
      } else if (idx >= 15 && _rng.nextDouble() < 0.15) {
        type = NodeType.gravity;
      } else if (idx >= 12 && _rng.nextDouble() < 0.14) {
        type = NodeType.reverse;
      } else if (idx >= 8 && _rng.nextDouble() < 0.15) {
        type = NodeType.timed;
      }
    } else if (isZen && !isBreatherCorridor) {
      if (idx >= 10 && _rng.nextDouble() < 0.06) {
        type = NodeType.boost;
      } else if (idx >= 9 && _rng.nextDouble() < 0.10) {
        type = NodeType.pulsar;
      } else if (idx >= 11 && _rng.nextDouble() < 0.10) {
        type = NodeType.repulsor;
      } else if (idx >= 10 && _rng.nextDouble() < 0.14) {
        type = NodeType.gravity;
      }
    }

    final isHardcore = mode == GameMode.hardcore;
    double capR = (45.0 - difficulty * 11.0).clamp(32.0, 46.0);
    if (isBreatherCorridor) capR = max(capR, 41.0);
    if (type == NodeType.boss) capR = 52.0;
    if (type == NodeType.treasure ||
        type == NodeType.boost ||
        type == NodeType.pulsar) {
      capR = 49.0;
    }
    if (isHardcore) capR = (capR * 0.86).clamp(28.0, 44.0);
    final perfR = capR * 0.40;
    final orbR = capR * 0.82;
    double orbSpd = 2.9 + difficulty * 1.85;
    if (type == NodeType.reverse) orbSpd *= 1.18;
    if (dRule == DailyRule.fastOrbits) orbSpd *= 1.35;
    if (isHardcore) orbSpd *= 1.25;

    double moveAmp = 0;
    double moveSpd = 0;
    if (!isBreatherCorridor &&
        type != NodeType.boss &&
        type != NodeType.treasure &&
        type != NodeType.boost &&
        type != NodeType.pulsar &&
        idx >= 5 &&
        _rng.nextDouble() < (0.24 + difficulty * 0.42)) {
      final roomLeft = newX - 58.0;
      final roomRight = (logicalWidth - 58.0) - newX;
      final maxAmp = min(roomLeft, roomRight).clamp(0.0, 65.0);
      if (maxAmp > 18.0) {
        moveAmp = 18.0 + _rng.nextDouble() * (maxAmp - 18.0);
        moveSpd = 1.3 + _rng.nextDouble() * (1.2 + difficulty * 1.2);
      }
    }

    double pulseAmp = 0;
    if (!isBreatherCorridor &&
        type == NodeType.normal &&
        idx >= 12 &&
        _rng.nextDouble() < 0.28) {
      pulseAmp = 4.5 + difficulty * 3.0;
    }

    final shields = <double>[];
    double shieldSweep = 0.85;
    double shieldRot = 0.0;
    if (!isZen &&
        !isBreatherCorridor &&
        type != NodeType.treasure &&
        type != NodeType.boost &&
        type != NodeType.repulsor) {
      final laserChance = isHardcore
          ? (0.45 + difficulty * 0.42)
          : (dRule == DailyRule.laserStorm
              ? (0.48 + difficulty * 0.40)
              : (0.26 + difficulty * 0.45));
      if (type == NodeType.boss) {
        final startA = _rng.nextDouble() * 2 * pi;
        shields.add(startA);
        shields.add((startA + pi) % (2 * pi));
        shieldSweep = 0.95;
        shieldRot = (isHardcore ? 2.45 : 1.9) * (_rng.nextBool() ? 1.0 : -1.0);
      } else if (idx >= (isHardcore ? 3 : 6) &&
          idx % 10 != 0 &&
          _rng.nextDouble() < laserChance) {
        final startA = _rng.nextDouble() * 2 * pi;
        shields.add(startA);
        if (idx >= (isHardcore ? 12 : 18) &&
            _rng.nextDouble() < (0.22 + difficulty * 0.35)) {
          shields.add((startA + pi) % (2 * pi));
          shieldSweep = 0.72 + difficulty * 0.2;
        } else {
          shieldSweep = 0.85 + difficulty * 0.35;
        }
        shieldRot = (1.1 + _rng.nextDouble() * (1.4 + difficulty * 1.3)) *
            (isHardcore ? 1.32 : 1.0) *
            (_rng.nextBool() ? 1.0 : -1.0);
      }
    }

    // High-altitude Binary Orbit (İkiz Yörünge): twin companion nodes orbiting a shared center
    // ~55% of binary systems also drift horizontally as a whole (moving barycenter!)
    if (type == NodeType.normal &&
        idx >= 18 &&
        !prev.isBinary &&
        _rng.nextDouble() < 0.14) {
      final bx = newX.clamp(112.0, logicalWidth - 112.0);
      const bR = 46.0;
      const bCap = 34.0;
      final bAng = _rng.nextDouble() * 2 * pi;
      final bSpd = (1.08 + difficulty * 0.42) * (_rng.nextBool() ? 1.0 : -1.0);
      double bMoveAmp = 0.0;
      double bMoveSpd = 0.0;
      final bMovePhase = _rng.nextDouble() * 2 * pi;
      if (_rng.nextDouble() < 0.55) {
        final maxBShift =
            min(bx - 96.0, (logicalWidth - 96.0) - bx).clamp(0.0, 48.0);
        if (maxBShift >= 18.0) {
          bMoveAmp = 18.0 + _rng.nextDouble() * (maxBShift - 18.0);
          bMoveSpd = 0.85 + _rng.nextDouble() * 0.65;
        }
      }
      for (int k = 0; k < 2; k++) {
        final ang = (bAng + k * pi) % (2 * pi);
        nodes.add(OrbitNode(
          index: idx + k,
          type: NodeType.normal,
          baseX: bx,
          x: bx + cos(ang) * bR,
          y: newY + sin(ang) * bR,
          captureRadius: bCap,
          perfectRadius: bCap * 0.42,
          orbitRadius: bCap * 0.80,
          orbitSpeed: orbSpd * 1.08,
          moveAmp: bMoveAmp,
          moveSpeed: bMoveSpd,
          movePhase: bMovePhase,
          binaryCenterX: bx,
          binaryCenterY: newY,
          binaryOrbitR: bR,
          binaryAngle: ang,
          binarySpeed: bSpd,
        ));
      }
      return;
    }

    final node = OrbitNode(
      index: idx,
      type: type,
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
      timedMax: 3.4 - difficulty * 0.6,
      timedLeft: 3.4 - difficulty * 0.6,
    );
    nodes.add(node);

    final midX = (prev.baseX + newX) * 0.5;
    final midY = (prev.y + newY) * 0.5;

    // Spawn Bumpers, Portals, or Glass Barriers
    if (idx >= 4 && _rng.nextDouble() < 0.20) {
      final bx = (newX < logicalWidth / 2)
          ? (logicalWidth - 52.0 - _rng.nextDouble() * 40.0)
          : (52.0 + _rng.nextDouble() * 40.0);
      bumpers.add(Bumper(x: bx, y: midY));
    } else if (idx >= 7 && idx % 9 == 0 && _rng.nextDouble() < 0.75) {
      final entryX = (prev.baseX < logicalWidth / 2)
          ? (logicalWidth - 68.0)
          : 68.0;
      final exitX = (logicalWidth - entryX).clamp(72.0, logicalWidth - 72.0);
      portals.add(PortalPair(
        entryX: entryX,
        entryY: midY,
        exitX: exitX,
        exitY: newY + 82.0,
      ));
    } else if (!isZen && idx >= 6 && _rng.nextDouble() < 0.17) {
      barriers.add(GlassBarrier(
        x: midX.clamp(78.0, logicalWidth - 78.0),
        y: midY,
        width: 72.0 + _rng.nextDouble() * 22.0,
      ));
    }

    // Spawn shards or power-up (no shards or shield/magnet in Zen mode)
    if (isZen) {
      if (idx >= 4 && _rng.nextDouble() < 0.08) {
        final px = (midX + (_rng.nextDouble() - 0.5) * 35.0)
            .clamp(36.0, logicalWidth - 36.0);
        powerUps.add(PowerUpItem(
          type: PowerUpType.slowMo,
          x: px,
          y: midY,
          phase: _rng.nextDouble() * 2 * pi,
        ));
      }
    } else if (type == NodeType.boss) {
      for (int k = -1; k <= 1; k++) {
        shards.add(EnergyShard(
          x: (newX + k * 34.0).clamp(30.0, logicalWidth - 30.0),
          y: newY - 64.0 + k.abs() * 12.0,
          phase: _rng.nextDouble() * 2 * pi,
        ));
      }
    } else if (idx % 10 == 0) {
      for (final offset in [-26.0, 26.0]) {
        shards.add(EnergyShard(
          x: (newX + offset).clamp(32.0, logicalWidth - 32.0),
          y: newY - 56.0,
          phase: _rng.nextDouble() * 2 * pi,
        ));
      }
    } else if (idx >= 4 && _rng.nextDouble() < 0.14) {
      final pType = PowerUpType.values[_rng.nextInt(PowerUpType.values.length)];
      final px = (midX + (_rng.nextDouble() - 0.5) * 35.0)
          .clamp(36.0, logicalWidth - 36.0);
      powerUps.add(PowerUpItem(
        type: pType,
        x: px,
        y: midY,
        phase: _rng.nextDouble() * 2 * pi,
      ));
    } else if (_rng.nextDouble() < 0.34) {
      final sx = (midX + (_rng.nextDouble() - 0.5) * 40.0)
          .clamp(30.0, logicalWidth - 30.0);
      shards.add(EnergyShard(
        x: sx,
        y: midY,
        phase: _rng.nextDouble() * 2 * pi,
      ));
    }
  }

  void _syncMusicIntensity() {
    final target = (isFever || combo >= 5)
        ? 2
        : (combo >= 3 ? 1 : 0);
    if (target != _lastMusicIntensity) {
      _lastMusicIntensity = target;
      NativeBridge.setMusicIntensity(target);
    }
  }

  void startAim(double screenX, double screenY) {
    if (state != GameState.playing) return;
    if (hitStopLeft > 0 || !isOrbiting) return;
    isAiming = true;
    aimStartX = screenX;
    aimStartY = screenY;
    aimCurrX = screenX;
    aimCurrY = screenY;
    _lastAimTickStep = 0;
  }

  void updateAim(double screenX, double screenY) {
    if (!isAiming) return;
    if (state != GameState.playing || !isOrbiting) {
      isAiming = false;
      return;
    }
    aimCurrX = screenX;
    aimCurrY = screenY;

    // Mechanical watch-wind slingshot tension tick as pull increases
    final step = hasValidAim ? (aimPower * 8.0).floor() + 1 : 0;
    if (step != _lastAimTickStep && step > 0) {
      _lastAimTickStep = step;
      NativeBridge.playSound('tick', combo: step);
      if (step % 2 == 0) NativeBridge.hapticLight();
    }
  }

  void releaseAim(GameTheme theme) {
    if (!isAiming) return;
    final valid = hasValidAim;
    final vx = aimVx;
    final vy = aimVy;
    isAiming = false;
    _lastAimTickStep = 0;
    if (!valid || state != GameState.playing || !isOrbiting || hitStopLeft > 0) {
      return;
    }
    _launchOrb(theme, customVx: vx, customVy: vy);
  }

  void cancelAim() {
    isAiming = false;
    _lastAimTickStep = 0;
  }

  void tap(GameTheme theme) {
    if (state != GameState.playing) return;
    if (hitStopLeft > 0 || !isOrbiting) return;

    _launchOrb(theme);
  }

  void _launchOrb(GameTheme theme, {double? customVx, double? customVy}) {
    final launchedFrom = currentNode;
    isOrbiting = false;
    isAiming = false;
    hasShotOnce = true;
    bouncedThisFlight = false;
    usedPortalThisFlight = false;
    nearMissThisFlight = false;
    _slingshotDeflectedNodes.clear();
    _repulsorDeflectedNodes.clear();
    lastLeftNode = launchedFrom;
    captureTetherAlpha = 0.0;

    // Orbital tangent unit vector at launch instant
    final tanX = -orbitDir * sin(orbitAngle);
    final tanY = orbitDir * cos(orbitAngle);

    if (customVx != null && customVy != null) {
      orbVx = customVx;
      orbVy = customVy;
    } else {
      final speed = isFever ? baseLaunchSpeed * 1.12 : baseLaunchSpeed;
      orbVx = tanX * speed;
      orbVy = tanY * speed;
    }

    final mult = (isFever ? 2 : 1) * (mode == GameMode.hardcore ? 2 : 1);

    // Tangential Angular Momentum Bonus (Teğet İtkisi): launching aligned with orbital motion
    final launchSpd = sqrt(orbVx * orbVx + orbVy * orbVy);
    if (!isTutorial && launchSpd > 10.0) {
      final align = (orbVx / launchSpd) * tanX + (orbVy / launchSpd) * tanY;
      if (align >= 0.72) {
        orbVx *= 1.14;
        orbVy *= 1.14;
        final tanPts = 25 * mult;
        score += tanPts;
        _checkBestScore();
        floatingTexts.add(FloatingText(
          text: 'TEĞET İTKİSİ! +$tanPts',
          x: orbX.clamp(84.0, logicalWidth - 84.0),
          y: orbY + 26,
          color: theme.secondary,
          fontSize: 15,
          maxLife: 0.9,
        ));
      }
    }

    // Pulsar Peak Launch Bonus (Pulsar İtkisi): timed launch during pulse peak
    if (!isTutorial && launchedFrom.isPulsarPeak) {
      orbVx *= 1.22;
      orbVy *= 1.22;
      final pSpd = sqrt(orbVx * orbVx + orbVy * orbVy);
      if (pSpd > 1280.0) {
        orbVx = orbVx / pSpd * 1280.0;
        orbVy = orbVy / pSpd * 1280.0;
      }
      invulnTimeLeft = max(invulnTimeLeft, 1.15);
      final pPts = 65 * mult;
      score += pPts;
      _checkBestScore();
      shakeIntensity = 7.5;
      NativeBridge.playSound('fever');
      NativeBridge.hapticHeavy();
      _spawnBurst(launchedFrom.x, launchedFrom.y, theme.gold, 22, speed: 240);
      shockwaves.add(Shockwave(
        x: launchedFrom.x,
        y: launchedFrom.y,
        maxRadius: launchedFrom.captureRadius * 2.6,
        maxLife: 0.65,
        color: theme.gold,
      ));
      floatingTexts.add(FloatingText(
        text: 'PULSAR İTKİSİ! +$pPts',
        x: logicalWidth / 2,
        y: orbY + 52,
        color: theme.gold,
        fontSize: 19,
        maxLife: 1.1,
      ));
    }

    // Fragile Node departure: shatters 0.45s after launch so player cannot return to it
    if (launchedFrom.type == NodeType.fragile && !launchedFrom.shattered) {
      launchedFrom.fragileDecayLeft = 0.45;
      launchedFrom.fragileCrack = max(launchedFrom.fragileCrack, 0.55);
    }

    orbHeading = atan2(orbVy, orbVx);
    orbStretch = 1.40;
    orbStretchVel = 0.0;

    launchedFrom.applyImpulse(-orbVx * 0.09, -orbVy * 0.09, -2.4);

    if (!devMode && !isTutorial) profile.totalLaunches += 1;

    // Last-second escape from the rising tide!
    if (!isTutorial && tideDangerIntensity >= 0.45) {
      final escPts = 30 * (isFever ? 2 : 1);
      score += escPts;
      if (!devMode && mode != GameMode.zen) {
        totalShards += 1;
        runShards += 1;
      }
      tideDangerIntensity = 0.0;
      NativeBridge.playSound('perfect', combo: max(combo, 2));
      NativeBridge.hapticMedium();
      floatingTexts.add(FloatingText(
        text: 'DALGADAN KAÇIŞ! +$escPts',
        x: logicalWidth / 2,
        y: orbY + 38,
        color: theme.gold,
        fontSize: 18,
        maxLife: 1.05,
      ));
      onHudChanged?.call();
    } else {
      NativeBridge.playSound('launch');
      NativeBridge.hapticLight();
    }
    _spawnBurst(orbX, orbY, theme.primary, 12 + min(combo, 6) * 2, speed: 165);
    shockwaves.add(Shockwave(
      x: orbX,
      y: orbY,
      maxRadius: 42,
      maxLife: 0.42,
      color: theme.accent,
    ));
  }

  void update(double dt, GameTheme theme) {
    if (dt > 0.05) dt = 0.05;
    time += dt;

    if (hitStopLeft > 0) {
      hitStopLeft = max(0.0, hitStopLeft - dt);
      if (hitStopLeft == 0 && _pendingDeathReason != null) {
        _finalizeGameOver(_pendingDeathTheme ?? theme, _pendingDeathReason!);
        _pendingDeathReason = null;
        _pendingDeathTheme = null;
      }
      return;
    }

    _accumulator += dt;
    while (_accumulator >= fixedDt) {
      _fixedStep(fixedDt, theme);
      _accumulator -= fixedDt;
    }
  }

  void _fixedStep(double dt, GameTheme theme) {
    if (shakeIntensity > 0) {
      shakeIntensity = max(0.0, shakeIntensity - dt * 28.0);
    }
    if (state == GameState.gameOver && gameOverCooldown > 0) {
      gameOverCooldown = max(0.0, gameOverCooldown - dt);
    }
    if (invulnTimeLeft > 0) {
      invulnTimeLeft = max(0.0, invulnTimeLeft - dt);
    }
    if (portalGraceTime > 0) {
      portalGraceTime = max(0.0, portalGraceTime - dt);
    }
    if (magnetTimeLeft > 0) {
      magnetTimeLeft = max(0.0, magnetTimeLeft - dt);
    }
    if (slowMoTimeLeft > 0) {
      slowMoTimeLeft = max(0.0, slowMoTimeLeft - dt);
    }

    final slowFactor = slowMoTimeLeft > 0 ? 0.55 : 1.0;

    for (final n in nodes) {
      n.update(dt, time, slowFactor);
      if (n.type == NodeType.fragile &&
          !n.shattered &&
          n.fragileDecayLeft > 0) {
        n.fragileDecayLeft = max(0.0, n.fragileDecayLeft - dt);
        n.fragileCrack = (1.0 - n.fragileDecayLeft / 0.45).clamp(0.45, 1.0);
        if (n.fragileDecayLeft <= 0) {
          n.shattered = true;
          NativeBridge.playSound('shatter');
          _spawnBurst(n.x, n.y, theme.gold, 16, speed: 210);
          _spawnBurst(n.x, n.y, theme.danger, 10, speed: 170);
          shockwaves.add(Shockwave(
            x: n.x,
            y: n.y,
            maxRadius: n.captureRadius * 1.9,
            maxLife: 0.48,
            color: theme.gold,
          ));
        }
      }
    }
    for (final b in bumpers) {
      if (b.hitAnim > 0) b.hitAnim = max(0.0, b.hitAnim - dt * 2.8);
      if (b.cooldown > 0) b.cooldown = max(0.0, b.cooldown - dt);
    }
    for (final p in portals) {
      if (p.cooldown > 0) p.cooldown = max(0.0, p.cooldown - dt);
      if (p.pulseAnim > 0) p.pulseAnim = max(0.0, p.pulseAnim - dt * 2.2);
    }
    for (final g in barriers) {
      if (g.flashAnim > 0) g.flashAnim = max(0.0, g.flashAnim - dt * 3.0);
    }
    for (final sh in shards) {
      if (!sh.collected && sh.spawnProgress < 1.0) {
        sh.updateAnim(dt);
      }
    }

    _updateEffects(dt);

    if (state == GameState.menu) {
      orbitAngle =
          (orbitAngle + orbitDir * currentNode.orbitSpeed * dt) % (2 * pi);
      orbX = currentNode.x + cos(orbitAngle) * currentNode.orbitRadius;
      orbY = currentNode.y + sin(orbitAngle) * currentNode.orbitRadius;
      trail.add(TrailPoint(orbX, orbY, 0.35));
      return;
    }

    if (state == GameState.gameOver) return;

    // 60-second Sprint timer (with subtle audio+haptic tick in final 10s)
    if (!isTutorial && mode == GameMode.sprint) {
      sprintTimeLeft = max(0.0, sprintTimeLeft - dt);
      if (sprintTimeLeft <= 10.0 && sprintTimeLeft > 0) {
        final sec = sprintTimeLeft.ceil();
        if (sec < _lastSprintTickSec) {
          _lastSprintTickSec = sec;
          NativeBridge.playSound('aim_tick');
          NativeBridge.hapticLight();
          onHudChanged?.call();
        }
      }
      if (sprintTimeLeft <= 0) {
        _finalizeGameOver(theme, 'SÜRE DOLDU!');
        return;
      }
    }

    if (feverTimeLeft > 0) {
      feverTimeLeft = max(0.0, feverTimeLeft - dt);
      if (feverTimeLeft == 0) {
        feverMeter = 0.0;
        _syncMusicIntensity();
        onHudChanged?.call();
      }
    }

    if (comboPopAnim > 0) {
      comboPopAnim = max(0.0, comboPopAnim - dt * 2.4);
    }
    if (recordBannerTimer > 0) {
      recordBannerTimer = max(0.0, recordBannerTimer - dt);
    }
    if (altitudeBannerTimer > 0) {
      altitudeBannerTimer = max(0.0, altitudeBannerTimer - dt);
    }
    if (!isTutorial) {
      final layer = altitudeLayerForY(camY);
      if (layer > currentAltitudeLayer) {
        currentAltitudeLayer = layer;
        altitudeBannerTitle = altitudeLayers[layer].$2;
        altitudeBannerSub = altitudeLayers[layer].$3;
        altitudeBannerTimer = 2.4;
        NativeBridge.playSound('unlock');
        onHudChanged?.call();
      }
    }
    if (comboTimeLeft > 0) {
      final timerRate = isAiming ? 0.65 : 1.0;
      comboTimeLeft = max(0.0, comboTimeLeft - dt * timerRate);
      if (comboTimeLeft == 0 && combo > 0) {
        combo = 0;
        _syncMusicIntensity();
        onHudChanged?.call();
      }
    }

    // 5x+ Flow State smooth visual & atmospheric intensity
    final targetFlow = (combo >= 5 || isFever) ? 1.0 : 0.0;
    flowIntensity += (targetFlow - flowIntensity) * (1.0 - exp(-4.5 * dt));

    // Dynamic camera zoom: pulls back gently during flight & flow state, settles warmly in orbit
    final double targetZoom;
    if (!isOrbiting) {
      targetZoom = flowIntensity > 0.3 ? 0.935 : 0.955;
    } else if (isAiming && hasValidAim) {
      targetZoom = 1.0 - aimPower * 0.028;
    } else {
      targetZoom = 1.0;
    }
    camZoom += (targetZoom - camZoom) * (1.0 - exp(-6.2 * dt));

    // Camera follows orb upward as it flies
    if (!isOrbiting && orbY > targetCamY) {
      targetCamY = orbY;
    }
    camY += (targetCamY - camY) * (1.0 - exp(-9.2 * dt));

    if (!passedRecordLine &&
        mode == GameMode.classic &&
        bestHeight > 50 &&
        orbY >= bestHeight) {
      passedRecordLine = true;
      recordBannerTimer = 1.9;
      NativeBridge.playSound('unlock');
      NativeBridge.hapticMedium();
      // Shatter the record line with golden sparkles across the width of the screen
      for (int i = 0; i < 24; i++) {
        final sx = 24.0 + (logicalWidth - 48.0) * (i / 23.0);
        final a = -pi / 2 + (_rng.nextDouble() - 0.5) * 1.6;
        final spd = 70.0 + _rng.nextDouble() * 140.0;
        particles.add(Particle(
          x: sx,
          y: bestHeight,
          vx: cos(a) * spd,
          vy: sin(a) * spd + 80.0,
          size: 2.2 + _rng.nextDouble() * 2.6,
          maxLife: 0.65 + _rng.nextDouble() * 0.45,
          color: i.isEven ? theme.gold : Colors.white,
        ));
      }
      shockwaves.add(Shockwave(
        x: orbX,
        y: orbY,
        maxRadius: 145,
        maxLife: 0.60,
        color: theme.gold,
      ));
      floatingTexts.add(FloatingText(
        text: 'YENİ REKOR!',
        x: logicalWidth / 2,
        y: orbY + 46,
        color: theme.gold,
        fontSize: 22,
        maxLife: 1.25,
      ));
    }

    // Rising Gama Radyasyonu (Classic, Daily & Hardcore modes, never in Tutorial)
    // Moves gently while orbiting and slows to 25% during flight/fall so players
    // can safely recover onto lower nodes without Gama jumping up beneath them.
    final hasTide = !isTutorial &&
        (mode == GameMode.classic ||
            mode == GameMode.daily ||
            mode == GameMode.hardcore);
    if (hasTide) {
      final baseTideSpeed = 10.0 + (score / 185.0).clamp(0.0, 26.0);
      final modeSpeed =
          mode == GameMode.hardcore ? baseTideSpeed * 1.18 : baseTideSpeed;
      final stateFactor = isOrbiting ? 1.0 : 0.25;
      tideY += modeSpeed * stateFactor * dt;
      if (isOrbiting) {
        final minTideY = camY - logicalHeight * 0.54;
        if (tideY < minTideY) tideY = minTideY;
      }
      final gap = orbY - tideY;
      final targetDanger =
          isOrbiting ? (1.0 - (gap / 185.0)).clamp(0.0, 1.0) : 0.0;
      tideDangerIntensity +=
          (targetDanger - tideDangerIntensity) * (1.0 - exp(-6.0 * dt));
    } else {
      tideY = camY - logicalHeight * 0.65;
      tideDangerIntensity = 0.0;
    }

    if (isOrbiting) {
      orbitAngularBoost *= exp(-2.4 * dt);
      captureTetherAlpha = max(0.0, captureTetherAlpha - dt * 1.15);

      final disp = currentOrbitRadius - currentNode.orbitRadius;
      final springAcc = -50.0 * disp - 3.1 * orbitRadiusVel;
      orbitRadiusVel += springAcc * dt;
      currentOrbitRadius = (currentOrbitRadius + orbitRadiusVel * dt)
          .clamp(10.0, currentNode.captureRadius * 1.60);

      final stretchAcc = -85.0 * (orbStretch - 1.0) - 5.0 * orbStretchVel;
      orbStretchVel += stretchAcc * dt;
      orbStretch = (orbStretch + orbStretchVel * dt).clamp(0.68, 1.44);

      final aimSlow = isAiming ? 0.45 : 1.0;
      final angSpeed =
          (currentNode.orbitSpeed + orbitAngularBoost) * slowFactor * aimSlow;
      orbitAngle = (orbitAngle + orbitDir * angSpeed * dt) % (2 * pi);

      final prevX = orbX;
      final prevY = orbY;
      orbX = currentNode.x +
          currentNode.recoilX +
          cos(orbitAngle) * currentOrbitRadius;
      orbY = currentNode.y +
          currentNode.recoilY +
          sin(orbitAngle) * currentOrbitRadius;
      final dxMove = orbX - prevX;
      final dyMove = orbY - prevY;
      if (dxMove * dxMove + dyMove * dyMove > 0.0001) {
        orbHeading = atan2(dyMove, dxMove);
      }
      trail.add(TrailPoint(orbX, orbY, 0.36 + min(combo, 6) * 0.03));

      if (currentNode.type == NodeType.timed) {
        currentNode.timedLeft -= dt;
        if (currentNode.timedLeft <= 0) {
          floatingTexts.add(FloatingText(
            text: 'OTOMATİK FIRLATMA!',
            x: currentNode.x,
            y: currentNode.y + 38,
            color: theme.secondary,
            fontSize: 15,
          ));
          _launchOrb(theme);
          return;
        }
      }

      activeGravityNode = null;
      activeGravityStrength = 0.0;
      if (hasTide && portalGraceTime <= 0 && orbY < tideY + 8) {
        _beginHitStop(theme, 'GAMA RADYASYONU!');
      }
    } else {
      // Universal speed-sensitive node gravity field (deflects fast orbs, captures slow orbs)
      final gRes = applyNodeGravity(
        orbX,
        orbY,
        orbVx,
        orbVy,
        dt,
        ignoreNode: lastLeftNode,
      );
      orbVx = gRes.vx;
      orbVy = gRes.vy;
      activeGravityNode = gRes.pulledBy;
      activeGravityStrength = gRes.pullStrength;
      if (gRes.pulledBy != null && gRes.pulledBy != lastLeftNode) {
        if (gRes.pulledBy!.type == NodeType.repulsor) {
          _repulsorDeflectedNodes.add(gRes.pulledBy!.index);
        } else if (sqrt(orbVx * orbVx + orbVy * orbVy) > 460.0) {
          _slingshotDeflectedNodes.add(gRes.pulledBy!.index);
        }
      }

      // Magnet shard attraction
      if (magnetTimeLeft > 0) {
        for (final sh in shards) {
          if (sh.collected) continue;
          final dx = orbX - sh.x;
          final dy = orbY - sh.y;
          final d2 = dx * dx + dy * dy;
          if (d2 < 145 * 145 && d2 > 4) {
            final d = sqrt(d2);
            sh.x += (dx / d) * 420.0 * dt;
            sh.y += (dy / d) * 420.0 * dt;
          }
        }
      }

      orbVy -= effectiveGravity * dt;
      orbX += orbVx * dt;
      orbY += orbVy * dt;

      final spd = sqrt(orbVx * orbVx + orbVy * orbVy);
      final targetStretch = 1.0 + (spd / 1350.0).clamp(0.0, 0.34);
      orbStretch += (targetStretch - orbStretch) * (1.0 - exp(-14.0 * dt));
      if (spd > 5.0) {
        orbHeading = atan2(orbVy, orbVx);
      }

      // Side wall bounces
      if (orbX - orbRadius < wallMargin) {
        orbX = wallMargin + orbRadius;
        orbVx = orbVx.abs() * 0.94;
        bouncedThisFlight = true;
        runWallBounces += 1;
        NativeBridge.playSound('land');
        NativeBridge.hapticLight();
        _spawnBurst(orbX, orbY, theme.secondary, 8, speed: 120);
      } else if (orbX + orbRadius > logicalWidth - wallMargin) {
        orbX = logicalWidth - wallMargin - orbRadius;
        orbVx = -orbVx.abs() * 0.94;
        bouncedThisFlight = true;
        runWallBounces += 1;
        NativeBridge.playSound('land');
        NativeBridge.hapticLight();
        _spawnBurst(orbX, orbY, theme.secondary, 8, speed: 120);
      }

      // Bronze Bumper collisions
      for (final b in bumpers) {
        if (b.cooldown > 0) continue;
        final dx = orbX - b.x;
        final dy = orbY - b.y;
        final minD = b.radius + orbRadius;
        final d2 = dx * dx + dy * dy;
        if (d2 <= minD * minD && d2 > 0.01) {
          final d = sqrt(d2);
          final nx = dx / d;
          final ny = dy / d;
          orbX = b.x + nx * (minD + 1.0);
          orbY = b.y + ny * (minD + 1.0);
          final dot = orbVx * nx + orbVy * ny;
          orbVx = (orbVx - 2 * dot * nx) * 1.15;
          orbVy = max((orbVy - 2 * dot * ny) * 1.15, 360.0);
          final newSpd = sqrt(orbVx * orbVx + orbVy * orbVy);
          if (newSpd > 1020.0) {
            orbVx = orbVx / newSpd * 1020.0;
            orbVy = orbVy / newSpd * 1020.0;
          }
          b.hitAnim = 1.0;
          b.cooldown = 0.22;
          final pts = isFever ? 50 : 25;
          score += pts;
          _checkBestScore();
          shakeIntensity = 5.0;
          NativeBridge.playSound('bumper');
          NativeBridge.hapticMedium();
          _spawnBurst(b.x, b.y, theme.gold, 14, speed: 190);
          shockwaves.add(Shockwave(
            x: b.x,
            y: b.y,
            maxRadius: 56,
            maxLife: 0.45,
            color: theme.gold,
          ));
          floatingTexts.add(FloatingText(
            text: 'TAMPON! +$pts',
            x: b.x,
            y: b.y + 24,
            color: theme.gold,
            fontSize: 16,
          ));
        }
      }

      // Portal Pair teleports (2x momentum boost & Gama-safe wormhole exit!)
      for (final p in portals) {
        if (p.cooldown > 0) continue;
        final dx = orbX - p.entryX;
        final dy = orbY - p.entryY;
        final hitR = p.radius + orbRadius + 4.0;
        if (dx * dx + dy * dy <= hitR * hitR) {
          p.cooldown = 1.2;
          p.pulseAnim = 1.0;
          orbX = p.exitX;
          orbY = p.exitY;
          // Preserve & double momentum (photon momentum!) with anti-tunneling cap
          orbVx *= 2.0;
          orbVy = max(orbVy * 2.0, 580.0);
          final outSpd = sqrt(orbVx * orbVx + orbVy * orbVy);
          if (outSpd > 1480.0) {
            orbVx = orbVx / outSpd * 1480.0;
            orbVy = orbVy / outSpd * 1480.0;
          }
          lastLeftNode = null;
          usedPortalThisFlight = true;
          // Cancel any Gama hit-stop race & grant brief post-wormhole Gama immunity
          portalGraceTime = 0.85;
          _pendingDeathReason = null;
          _pendingDeathTheme = null;
          hitStopLeft = 0.0;
          if (tideY > p.exitY - logicalHeight * 0.44) {
            tideY = p.exitY - logicalHeight * 0.44;
          }
          final pts = (isFever ? 90 : 45) * (mode == GameMode.hardcore ? 2 : 1);
          score += pts;
          _checkBestScore();
          shakeIntensity = 6.5;
          NativeBridge.playSound('portal');
          NativeBridge.hapticMedium();
          _spawnBurst(p.entryX, p.entryY, theme.secondary, 16, speed: 180);
          _spawnBurst(p.exitX, p.exitY, theme.primary, 22, speed: 250);
          shockwaves.add(Shockwave(
            x: p.entryX,
            y: p.entryY,
            maxRadius: 55,
            maxLife: 0.45,
            color: theme.secondary,
          ));
          shockwaves.add(Shockwave(
            x: p.exitX,
            y: p.exitY,
            maxRadius: 78,
            maxLife: 0.55,
            color: theme.primary,
          ));
          floatingTexts.add(FloatingText(
            text: 'PORTAL 2x HIZ! +$pts',
            x: p.exitX,
            y: p.exitY + 26,
            color: theme.primary,
            fontSize: 18,
          ));
          break;
        }
      }

      // Breakable Glass Barriers
      for (final g in barriers) {
        if (g.broken) continue;
        final halfW = g.width * 0.5 + orbRadius;
        final halfH = g.height * 0.5 + orbRadius;
        if ((orbX - g.x).abs() <= halfW && (orbY - g.y).abs() <= halfH) {
          final speedNow = sqrt(orbVx * orbVx + orbVy * orbVy);
          if (speedNow >= 680.0 || isFever) {
            // Shatter through at high speed!
            g.broken = true;
            orbVx *= 0.92;
            orbVy *= 0.92;
            final pts = isFever ? 70 : 35;
            score += pts;
            _checkBestScore();
            shakeIntensity = 6.5;
            NativeBridge.playSound('shatter');
            NativeBridge.hapticMedium();
            _spawnBurst(g.x, g.y, Colors.white, 16, speed: 220);
            _spawnBurst(g.x, g.y, theme.accent, 10, speed: 170);
            floatingTexts.add(FloatingText(
              text: 'CAM KIRILDI! +$pts',
              x: g.x,
              y: g.y + 22,
              color: theme.primary,
              fontSize: 16,
            ));
          } else {
            // Bounce off at low speed
            g.flashAnim = 1.0;
            if (orbY < g.y) {
              orbY = g.y - halfH - 1.0;
              orbVy = -orbVy.abs() * 0.85;
            } else {
              orbY = g.y + halfH + 1.0;
              orbVy = orbVy.abs() * 0.85;
            }
            NativeBridge.playSound('land');
            NativeBridge.hapticLight();
            _spawnBurst(orbX, orbY, theme.accent, 6, speed: 110);
          }
        }
      }

      // Shard collection
      for (final sh in shards) {
        if (!sh.collected) {
          final dx = orbX - sh.x;
          final dy = orbY - sh.y;
          if (dx * dx + dy * dy <= 24.0 * 24.0) {
            sh.collected = true;
            final shardGain = (activeDailyRule == DailyRule.diamondRain ||
                    mode == GameMode.hardcore)
                ? 2
                : 1;
            runShards += shardGain;
            if (!devMode) totalShards += shardGain;
            final pts =
                (isFever ? 30 : 15) * (mode == GameMode.hardcore ? 2 : 1);
            score += pts;
            _checkBestScore();
            _checkPrestigeUnlocks(theme);
            _progressMission(MissionKind.collectShards, shardGain, theme);
            _progressMission(MissionKind.reachScore, score, theme,
                absolute: true);
            if (!isFever) _addFever(0.17, theme);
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

      // PowerUp collection
      for (final pu in powerUps) {
        if (!pu.collected) {
          final dx = orbX - pu.x;
          final dy = orbY - pu.y;
          if (dx * dx + dy * dy <= 26.0 * 26.0) {
            pu.collected = true;
            _activatePowerUp(pu, theme);
          }
        }
      }

      // Node capture (direct orbit snap when entering dotted outer ring slowly)
      final flightSpd = sqrt(orbVx * orbVx + orbVy * orbVy);
      for (final node in nodes) {
        if (node == lastLeftNode || node.shattered) continue;
        final dx = orbX - node.x;
        final dy = orbY - node.y;
        final distSq = dx * dx + dy * dy;
        final capR = node.currentCaptureRadius(time);
        final effectiveCapR =
            flightSpd <= 440.0 ? capR * 1.26 : capR;
        if (distSq <= effectiveCapR * effectiveCapR) {
          final dist = sqrt(distSq);
          final entryAngle = atan2(dy, dx);

          if (node.shieldStarts.isNotEmpty && !node.smashed) {
            final hitShield = _hitsShield(entryAngle, node);
            if (hitShield) {
              if (isFever || invulnTimeLeft > 0) {
                node.smashed = true;
                final smashPts = mode == GameMode.hardcore ? 100 : 50;
                score += smashPts;
                if (activeDailyRule == DailyRule.laserStorm) {
                  runShards += 2;
                  if (!devMode) totalShards += 2;
                }
                _checkBestScore();
                runShieldsSmashed += 1;
                if (!devMode) profile.totalShieldsSmashed += 1;
                _checkPrestigeUnlocks(theme);
                _progressMission(MissionKind.smashShield, 1, theme);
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
              } else if (hasShield) {
                hasShield = false;
                node.smashed = true;
                invulnTimeLeft = 0.7;
                shakeIntensity = 8.0;
                NativeBridge.playSound('shield_save');
                NativeBridge.hapticHeavy();
                _spawnBurst(orbX, orbY, theme.primary, 20, speed: 220);
                floatingTexts.add(FloatingText(
                  text: 'KALKAN KURTARDI!',
                  x: node.x,
                  y: node.y + 34,
                  color: theme.primary,
                  fontSize: 18,
                ));
              } else if (mode == GameMode.sprint) {
                // Sprint mode bounces off lasers without dying (loses combo)
                combo = 0;
                comboTimeLeft = 0;
                _syncMusicIntensity();
                orbVx = -orbVx * 0.7;
                orbVy = -orbVy * 0.7;
                shakeIntensity = 6.0;
                NativeBridge.playSound('shield_save');
                continue;
              } else {
                _beginHitStop(theme, 'LAZERE ÇARPTIN!');
                return;
              }
            } else if (_isNearShield(entryAngle, node)) {
              nearMissThisFlight = true;
              score += 30;
              if (!devMode) profile.totalCloseCalls += 1;
              _progressMission(MissionKind.nearMiss, 1, theme);
              floatingTexts.add(FloatingText(
                text: 'KIL PAYI! +30',
                x: node.x,
                y: node.y + 58,
                color: theme.secondary,
                fontSize: 17,
              ));
            }
          }

          _landOnNode(node, min(dist, capR), capR, entryAngle, theme);
          break;
        }
      }

      // Instant screen-bottom fall check + Gama Radyasyonu check
      // Even if Gama is far below, falling below the visible screen bottom ends the run immediately!
      final screenBottom = camY - logicalHeight * 0.32;
      final hitGama = hasTide && portalGraceTime <= 0 && orbY < tideY + 8;
      final fellOffScreen = orbY < screenBottom;
      if (hitGama) {
        _beginHitStop(theme, 'GAMA RADYASYONU!');
        return;
      } else if (fellOffScreen) {
        _beginHitStop(theme, 'YÖRÜNGEDEN DÜŞTÜN!');
        return;
      }

      trail.add(TrailPoint(orbX, orbY, isFever ? 0.55 : 0.36));
    }

    // Purely Visual Cosmic Spectacles (Solar Eclipse, Meteor Shower, Cosmic Aurora — zero physics change!)
    if (!isTutorial) {
      if (visualEventBannerTimer > 0) {
        visualEventBannerTimer = max(0.0, visualEventBannerTimer - dt);
      }
      if (activeVisualEvent != VisualCosmicEvent.none) {
        visualEventTimer = max(0.0, visualEventTimer - dt);
        if (visualEventTimer <= 0) {
          activeVisualEvent = VisualCosmicEvent.none;
          visualEventCooldown = 26.0 + _rng.nextDouble() * 12.0;
        }
      } else {
        visualEventCooldown -= dt;
        if (visualEventCooldown <= 0) {
          const events = [
            VisualCosmicEvent.solarEclipse,
            VisualCosmicEvent.meteorShower,
            VisualCosmicEvent.cosmicAurora,
          ];
          activeVisualEvent = events[_rng.nextInt(events.length)];
          visualEventTimer = 12.0;
          visualEventBannerTimer = 2.4;
        }
      }
    }

    // Deep-Space Giant Meteor event (high altitude: score >= 1200 or camY >= 2400)
    // Targets the elevation of 2-3 nodes ahead so it sweeps right across the player's climb path!
    if (!isTutorial &&
        mode != GameMode.zen &&
        (score >= 1200 || camY >= 2400.0)) {
      meteorSpawnCooldown -= dt;
      if (meteorSpawnCooldown <= 0) {
        meteorSpawnCooldown = 7.2 + _rng.nextDouble() * 4.5;
        final fromLeft = _rng.nextBool();
        final sx = fromLeft ? -38.0 : logicalWidth + 38.0;
        final speedX =
            (fromLeft ? 1.0 : -1.0) * (255.0 + _rng.nextDouble() * 85.0);
        final speedY = -(64.0 + _rng.nextDouble() * 52.0);

        // Find 2nd or 3rd node ahead of currentNode (or climb height ahead if flying)
        final aheadOffset = 2 + _rng.nextInt(2); // 2 or 3 nodes ahead
        final desiredIdx = currentNode.index + aheadOffset;
        double targetY = max(camY, orbY) + 320.0 + _rng.nextDouble() * 140.0;
        double targetX = logicalWidth * 0.5;
        for (final n in nodes) {
          if (!n.shattered && n.index == desiredIdx) {
            targetY = n.y;
            targetX = n.x;
            break;
          }
        }
        // Compute starting Y so the meteor crosses right through (targetX, targetY)
        final tCross = ((targetX - sx) / speedX).abs().clamp(0.4, 1.8);
        final sy = targetY - speedY * tCross;

        meteors.add(SpaceMeteor(
          x: sx,
          y: sy,
          vx: speedX,
          vy: speedY,
          radius: 30.0,
          telegraphLeft: 1.20,
        ));
      }
    }

    for (final m in meteors) {
      if (m.destroyed) continue;
      if (m.telegraphLeft > 0) {
        m.telegraphLeft = max(0.0, m.telegraphLeft - dt);
        continue;
      }
      m.x += m.vx * dt;
      m.y += m.vy * dt;
      m.rotAngle += dt * 4.2;
      // Subtle cinematic micro-rumble while the giant meteor roars across the viewport
      if (m.x > -20 && m.x < logicalWidth + 20) {
        shakeIntensity = max(shakeIntensity, 1.8);
      }
      if (!isOrbiting) {
        final dx = orbX - m.x;
        final dy = orbY - m.y;
        final hitR = m.radius + orbRadius;
        if (dx * dx + dy * dy <= hitR * hitR) {
          m.destroyed = true;
          if (isFever || invulnTimeLeft > 0) {
            final mult =
                (isFever ? 2 : 1) * (mode == GameMode.hardcore ? 2 : 1);
            final pts = 120 * mult;
            score += pts;
            final bonusShards = mode == GameMode.hardcore ? 6 : 3;
            if (!devMode) {
              totalShards += bonusShards;
              runShards += bonusShards;
            }
            _checkBestScore();
            shakeIntensity = 9.5;
            NativeBridge.playSound('smash');
            NativeBridge.hapticHeavy();
            _spawnBurst(m.x, m.y, theme.gold, 28, speed: 270);
            _spawnBurst(m.x, m.y, theme.danger, 16, speed: 220);
            shockwaves.add(Shockwave(
              x: m.x,
              y: m.y,
              maxRadius: 96,
              maxLife: 0.55,
              color: theme.gold,
            ));
            floatingTexts.add(FloatingText(
              text: 'GÖKTAŞI PARÇALANDI! +$bonusShards ♦',
              x: logicalWidth / 2,
              y: m.y + 34,
              color: theme.gold,
              fontSize: 18,
              maxLife: 1.2,
            ));
          } else if (hasShield) {
            hasShield = false;
            invulnTimeLeft = 0.75;
            shakeIntensity = 8.0;
            NativeBridge.playSound('shield_save');
            NativeBridge.hapticHeavy();
            _spawnBurst(m.x, m.y, theme.primary, 22, speed: 220);
            floatingTexts.add(FloatingText(
              text: 'KALKAN KURTARDI!',
              x: m.x.clamp(80.0, logicalWidth - 80.0),
              y: m.y + 28,
              color: theme.primary,
              fontSize: 17,
            ));
          } else {
            _beginHitStop(theme, 'GÖKTAŞI ÇARPTI!');
            return;
          }
        }
      }
    }

    if (!isTutorial) {
      while (nodes.last.y < camY + logicalHeight * 1.4) {
        _spawnNextNode();
      }
    }
    final pruneY = camY - logicalHeight * 0.8;
    nodes.removeWhere((n) => (n.y < pruneY || n.shattered) && n != currentNode);
    shards.removeWhere((s) => s.y < pruneY || s.collected);
    powerUps.removeWhere((p) => p.y < pruneY || p.collected);
    bumpers.removeWhere((b) => b.y < pruneY);
    portals.removeWhere((p) => p.exitY < pruneY);
    barriers.removeWhere((g) => g.y < pruneY || g.broken);
    meteors.removeWhere(
      (m) =>
          m.destroyed ||
          m.y < pruneY ||
          m.x < -80.0 ||
          m.x > logicalWidth + 80.0,
    );
  }

  void _activatePowerUp(PowerUpItem pu, GameTheme theme) {
    NativeBridge.playSound('powerup');
    NativeBridge.hapticMedium();
    String label = '';
    Color col = theme.primary;
    switch (pu.type) {
      case PowerUpType.magnet:
        magnetTimeLeft = 7.0;
        label = 'MIKNATIS 7sn';
        col = theme.gold;
        break;
      case PowerUpType.shield:
        hasShield = true;
        label = 'KALKAN AKTİF';
        col = theme.primary;
        break;
      case PowerUpType.slowMo:
        slowMoTimeLeft = 5.0;
        label = 'AĞIR ÇEKİM 5sn';
        col = theme.secondary;
        break;
    }
    _spawnBurst(pu.x, pu.y, col, 16, speed: 180);
    floatingTexts.add(FloatingText(
      text: label,
      x: pu.x,
      y: pu.y + 18,
      color: col,
      fontSize: 17,
    ));
    onStateChanged?.call();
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

  bool _isNearShield(double angle, OrbitNode node) {
    final normAngle = (angle % (2 * pi) + 2 * pi) % (2 * pi);
    for (final start in node.shieldStarts) {
      final s = (start % (2 * pi) + 2 * pi) % (2 * pi);
      final e = (s + node.shieldSweep) % (2 * pi);
      final d1 = min((normAngle - s).abs(), 2 * pi - (normAngle - s).abs());
      final d2 = min((normAngle - e).abs(), 2 * pi - (normAngle - e).abs());
      if (d1 < 0.25 || d2 < 0.25) return true;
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

    final rx = orbX - node.x;
    final ry = orbY - node.y;
    final cross = rx * orbVy - ry * orbVx;
    orbitDir = cross >= 0 ? 1 : -1;
    if (node.type == NodeType.reverse) {
      orbitDir = -orbitDir;
    }
    orbitAngle = entryAngle;

    currentOrbitRadius = dist.clamp(12.0, capR * 1.25);
    final radialV = (dist > 1.0) ? (rx * orbVx + ry * orbVy) / dist : -260.0;
    orbitRadiusVel = radialV.clamp(-420.0, 260.0) * 0.78;
    if ((currentOrbitRadius - node.orbitRadius).abs() < 14.0 &&
        orbitRadiusVel.abs() < 190.0) {
      orbitRadiusVel = (radialV <= 0 ? -240.0 : 210.0);
    }
    orbitAngularBoost = (node.orbitSpeed * 0.95).clamp(1.6, 3.6);
    captureTetherAlpha = 1.0;
    orbStretch = 0.68;
    orbStretchVel = 3.6;

    node.applyImpulse(orbVx * 0.11, orbVy * 0.11, 3.2);

    final wasVisited = node.visited;
    currentNode = node;
    node.visited = true;
    node.landAnim = 1.0;
    isOrbiting = true;
    targetCamY = max(targetCamY, node.y);

    if (bouncedThisFlight) {
      _progressMission(MissionKind.wallBounceLand, 1, theme);
    }

    final mult = (isFever ? 2 : 1) * (mode == GameMode.hardcore ? 2 : 1);

    if (!wasVisited) {
      if (comboTimeLeft > 0) {
        combo += 1;
      } else {
        combo = 1;
      }
      comboTimeLeft = comboMaxTime;
      comboPopAnim = 1.0;
      if (combo > maxCombo) maxCombo = combo;
      if (!devMode && combo > profile.allTimeMaxCombo) profile.allTimeMaxCombo = combo;
      _progressMission(MissionKind.perfectStreak, combo, theme, absolute: true);
      _syncMusicIntensity();
    }

    if (node.type == NodeType.boss) {
      final bossPts = 100 * mult;
      score += bossPts;
      floatingTexts.add(FloatingText(
        text: 'GEÇİT DÜĞÜMÜ! +$bossPts',
        x: node.x,
        y: node.y + 58,
        color: theme.gold,
        fontSize: 20,
      ));
    } else if (node.type == NodeType.treasure && !wasVisited) {
      final trPts = 50 * mult;
      score += trPts;
      NativeBridge.playSound('treasure');
      NativeBridge.hapticMedium();
      _spawnBurst(node.x, node.y, theme.gold, 28, speed: 250);
      shockwaves.add(Shockwave(
        x: node.x,
        y: node.y,
        maxRadius: capR * 2.5,
        maxLife: 0.72,
        color: theme.gold,
      ));
      // Find the next node above to lay out a clean 6-crystal golden flight path toward it
      OrbitNode? nextNode;
      for (final n in nodes) {
        if (n.index == node.index + 1) {
          nextNode = n;
          break;
        }
      }
      final destX = nextNode?.baseX ?? logicalWidth / 2;
      final destY = nextNode?.y ?? (node.y + 185.0);
      final dx = destX - node.x;
      final dy = destY - node.y;
      // Subtle graceful arc matching natural slingshot trajectory
      final arcSide = dx >= 0 ? -1.0 : 1.0;

      for (int k = 0; k < 6; k++) {
        final f = 0.22 + (k / 5.0) * 0.62; // 0.22 .. 0.84 between treasure node and next node
        final arcLift = sin(f * pi) * 18.0;
        final tx = (node.x + dx * f + arcSide * sin(f * pi) * 10.0)
            .clamp(wallMargin + 24.0, logicalWidth - wallMargin - 24.0);
        final ty = node.y + dy * f + arcLift;
        shards.add(EnergyShard(
          x: node.x,
          y: node.y,
          phase: k * 0.55,
          startX: node.x,
          startY: node.y,
          targetX: tx,
          targetY: ty,
          spawnDelay: k * 0.055,
          spawnProgress: 0.0,
          spawnScale: 0.0,
        ));
      }
      floatingTexts.add(FloatingText(
        text: 'HAZİNE DÜĞÜMÜ! +$trPts',
        x: logicalWidth / 2,
        y: node.y + 62,
        color: theme.gold,
        fontSize: 19,
        maxLife: 1.2,
      ));
    }

    final comboBonus = (combo > 1 ? combo * 6 : 0);
    final rawPts = (12 + comboBonus) * mult;
    final basePts = activeDailyRule == DailyRule.fastOrbits
        ? (rawPts * 1.25).round()
        : rawPts;
    score += basePts;

    final burstCount = 14 + min(combo, 10) * 5;
    final burstSpeed = 160.0 + min(combo, 10) * 20.0;
    final fxColor = combo >= 5
        ? theme.gold
        : (combo >= 2 ? theme.primary : theme.accent);

    if (combo >= 2) {
      shakeIntensity = (4.0 + min(combo, 8) * 0.9);
      NativeBridge.playSound('perfect', combo: combo);
      NativeBridge.hapticMedium();
      _spawnBurst(node.x, node.y, fxColor, burstCount, speed: burstSpeed);
      if (combo >= 4) {
        _spawnBurst(orbX, orbY, theme.gold, 12 + combo * 2,
            speed: burstSpeed * 1.15);
      }
      shockwaves.add(Shockwave(
        x: node.x,
        y: node.y,
        maxRadius: capR * (1.8 + min(combo, 6) * 0.16),
        maxLife: 0.65,
        color: fxColor,
      ));
      if (combo >= 3) {
        shockwaves.add(Shockwave(
          x: node.x,
          y: node.y,
          maxRadius: capR * (2.4 + min(combo, 6) * 0.18),
          maxLife: 0.85,
          color: theme.gold,
        ));
      }
      if (combo >= 5) {
        shockwaves.add(Shockwave(
          x: orbX,
          y: orbY,
          maxRadius: capR * 1.5,
          maxLife: 0.55,
          color: theme.secondary,
        ));
      }
      floatingTexts.add(FloatingText(
        text: 'KOMBO x$combo! +$basePts',
        x: node.x,
        y: node.y + 36,
        color: fxColor,
        fontSize: (19 + min(combo, 6)).toDouble(),
        maxLife: 0.95,
      ));
      if (!isFever) {
        _addFever(0.16 + min(combo, 6) * 0.03, theme);
      }
    } else {
      NativeBridge.playSound('land');
      NativeBridge.hapticLight();
      _spawnBurst(orbX, orbY, theme.accent, burstCount, speed: 140);
      shockwaves.add(Shockwave(
        x: node.x,
        y: node.y,
        maxRadius: capR * 1.6,
        maxLife: 0.55,
        color: theme.primary.withValues(alpha: 0.7),
      ));
    }

    if (isPerfect) {
      final centerPts = 15 * mult;
      score += centerPts;
      hitStopLeft = 0.032; // Crisp 32ms tactile micro hit-stop on center lock
      camZoom = 1.018;
      if (combo < 2) {
        NativeBridge.playSound('perfect', combo: 1);
        NativeBridge.hapticMedium();
      }
      if (!isFever) _addFever(0.12, theme);
      floatingTexts.add(FloatingText(
        text: 'MERKEZ! +$centerPts',
        x: node.x,
        y: node.y + (combo >= 2 ? 62 : 34),
        color: theme.gold,
        fontSize: 16,
      ));
    } else if (isCloseCall) {
      if (!devMode) profile.totalCloseCalls += 1;
      _progressMission(MissionKind.nearMiss, 1, theme);
      final pts = 15 * mult;
      score += pts;
      floatingTexts.add(FloatingText(
        text: 'SON ANDA! +$pts',
        x: node.x,
        y: node.y + (combo >= 2 ? 62 : 34),
        color: theme.secondary,
        fontSize: 16,
      ));
    }

    // Risk = Reward Trick Shots (Double Skip & Wall Bounce Landing)
    if (!wasVisited && !isTutorial && (skipped || bouncedThisFlight)) {
      final trickPts = (skipped && bouncedThisFlight ? 90 : (skipped ? 55 : 40)) * mult;
      score += trickPts;
      combo += 1; // Bonus +1 combo stack!
      if (combo > maxCombo) maxCombo = combo;
      if (!devMode && combo > profile.allTimeMaxCombo) {
        profile.allTimeMaxCombo = combo;
      }
      final trickShards = mode == GameMode.hardcore ? 4 : 2;
      if (!devMode && mode != GameMode.zen) {
        totalShards += trickShards;
        runShards += trickShards;
      }
      hitStopLeft = 0.052; // Crisp cinematic micro hit-stop
      camZoom = 1.032;
      _spawnBurst(node.x, node.y, theme.gold, 22, speed: 240);
      NativeBridge.playSound('unlock');
      NativeBridge.hapticMedium();
      final label = (skipped && bouncedThisFlight)
          ? 'EFSANE ATIŞ! +$trickShards ♦'
          : (skipped ? 'ÇİFT ATLAYIŞ! +$trickShards ♦' : 'SEKME USTASI! +$trickShards ♦');
      floatingTexts.add(FloatingText(
        text: label,
        x: logicalWidth / 2,
        y: node.y + 78,
        color: theme.gold,
        fontSize: 19,
        maxLife: 1.15,
      ));
    }

    // Fragile node landing crack & bonus
    if (node.type == NodeType.fragile && !wasVisited) {
      node.fragileCrack = 0.38;
      final fPts = 45 * mult;
      score += fPts;
      floatingTexts.add(FloatingText(
        text: 'KIRILGAN DÜĞÜM! +$fPts',
        x: node.x.clamp(86.0, logicalWidth - 86.0),
        y: node.y + 44,
        color: theme.gold,
        fontSize: 15,
      ));
    } else if (node.type == NodeType.repulsor && !wasVisited && !isTutorial) {
      final rPts = 55 * mult;
      score += rPts;
      floatingTexts.add(FloatingText(
        text: 'ANTİ-ÇEKİM USTASI! +$rPts',
        x: logicalWidth / 2,
        y: node.y + 48,
        color: const Color(0xFF38BDF8),
        fontSize: 16,
      ));
    }

    // Repulsor deflection mastery bonus: curved off an anti-gravity node & landed on another!
    final didRepulsorBounce = !wasVisited &&
        !isTutorial &&
        _repulsorDeflectedNodes.any((id) => id != node.index);
    _repulsorDeflectedNodes.clear();
    if (didRepulsorBounce) {
      final repPts = 65 * mult;
      score += repPts;
      final repShards = mode == GameMode.hardcore ? 4 : 2;
      if (!devMode && mode != GameMode.zen) {
        totalShards += repShards;
        runShards += repShards;
      }
      _spawnBurst(node.x, node.y, const Color(0xFF38BDF8), 18, speed: 220);
      floatingTexts.add(FloatingText(
        text: 'İTİCİ SEKMESİ! +$repShards ♦',
        x: logicalWidth / 2,
        y: node.y + 84,
        color: const Color(0xFF38BDF8),
        fontSize: 17,
        maxLife: 1.15,
      ));
    }

    // Gravitational Slingshot mastery bonus: curved through another node's gravity field & landed!
    final didGravitySlingshot = !wasVisited &&
        !isTutorial &&
        _slingshotDeflectedNodes.any((id) => id != node.index);
    _slingshotDeflectedNodes.clear();
    if (didGravitySlingshot) {
      final slingPts = 80 * mult;
      score += slingPts;
      combo += 1;
      runSlingshots += 1;
      if (!devMode) profile.totalSlingshots += 1;
      if (combo > maxCombo) maxCombo = combo;
      if (!devMode && combo > profile.allTimeMaxCombo) {
        profile.allTimeMaxCombo = combo;
      }
      final slingShards = mode == GameMode.hardcore ? 6 : 3;
      if (!devMode && mode != GameMode.zen) {
        totalShards += slingShards;
        runShards += slingShards;
      }
      hitStopLeft = max(hitStopLeft, 0.055);
      camZoom = 1.04;
      _spawnBurst(node.x, node.y, theme.gold, 24, speed: 260);
      _spawnBurst(node.x, node.y, theme.secondary, 16, speed: 210);
      NativeBridge.playSound('unlock');
      NativeBridge.hapticMedium();
      floatingTexts.add(FloatingText(
        text: 'YERÇEKİMİ SAPANI! +$slingShards ♦',
        x: logicalWidth / 2,
        y: node.y + 94,
        color: theme.gold,
        fontSize: 19,
        maxLife: 1.25,
      ));
    }

    // Acrobatics / Style Chain (combining 2+ distinct flight techniques in one jump!)
    int techCount = 0;
    if (bouncedThisFlight) techCount++;
    if (didGravitySlingshot) techCount++;
    if (didRepulsorBounce) techCount++;
    if (usedPortalThisFlight) techCount++;
    if (skipped) techCount++;
    if (isPerfect) techCount++;
    if (nearMissThisFlight) techCount++;
    if (!wasVisited && !isTutorial && techCount >= 2) {
      final isLegend = techCount >= 3;
      final acroPts = (isLegend ? 180 : 90) * mult;
      score += acroPts;
      final extraCombo = isLegend ? 2 : 1;
      combo += extraCombo;
      if (combo > maxCombo) maxCombo = combo;
      if (!devMode && combo > profile.allTimeMaxCombo) {
        profile.allTimeMaxCombo = combo;
      }
      final acroShards =
          (isLegend ? 4 : 2) * (mode == GameMode.hardcore ? 2 : 1);
      if (!devMode && mode != GameMode.zen) {
        totalShards += acroShards;
        runShards += acroShards;
      }
      hitStopLeft = max(hitStopLeft, 0.06);
      camZoom = 1.045;
      _spawnBurst(node.x, node.y, theme.gold, isLegend ? 32 : 22, speed: 280);
      shockwaves.add(Shockwave(
        x: node.x,
        y: node.y,
        maxRadius: capR * (isLegend ? 3.0 : 2.3),
        maxLife: 0.75,
        color: theme.gold,
      ));
      NativeBridge.playSound('mission');
      NativeBridge.hapticHeavy();
      floatingTexts.add(FloatingText(
        text: isLegend
            ? 'EFSANEVİ AKROBASİ! +$acroShards ♦'
            : 'KOZMİK AKROBASİ! +$acroShards ♦',
        x: logicalWidth / 2,
        y: node.y + 112,
        color: theme.gold,
        fontSize: isLegend ? 21 : 19,
        maxLife: 1.35,
      ));
    }
    usedPortalThisFlight = false;
    nearMissThisFlight = false;

    // Friend Challenge target beat celebration!
    if (isChallenge &&
        !challengeBeaten &&
        score > (challengeTargetScore ?? 0)) {
      challengeBeaten = true;
      if (!devMode) {
        totalShards += 15;
        runShards += 15;
        NativeBridge.setInt('total_shards', totalShards);
      }
      NativeBridge.playSound('mission');
      NativeBridge.hapticHeavy();
      _spawnBurst(node.x, node.y, theme.gold, 34, speed: 290);
      onBannerNotification?.call(
        'MEYDAN OKUMA KAZANILDI',
        'Hedef $challengeTargetScore geçildi!',
        15,
      );
    }

    // Rare Super Launch Boost Node: rockets orb 2 nodes upward with temporary shield!
    if (node.type == NodeType.boost && !node.boostUsed && !isTutorial) {
      node.boostUsed = true;
      OrbitNode? target;
      for (final n in nodes) {
        if (n.index == node.index + 2) {
          target = n;
          break;
        }
      }
      target ??= nodes.lastWhere(
        (n) => n.index > node.index,
        orElse: () => node,
      );
      if (target != node) {
        const double tFlight = 0.62;
        orbX = node.x;
        orbY = node.y;
        final dx = target.baseX - orbX;
        final dy = target.y - orbY;
        orbVx = dx / tFlight;
        orbVy = (dy + 0.5 * effectiveGravity * tFlight * tFlight) / tFlight;
        isOrbiting = false;
        lastLeftNode = node;
        invulnTimeLeft = max(invulnTimeLeft, 2.2);
        shakeIntensity = 9.0;
        camZoom = 1.045;
        NativeBridge.playSound('fever');
        NativeBridge.hapticHeavy();
        _spawnBurst(node.x, node.y, theme.secondary, 26, speed: 270);
        _spawnBurst(node.x, node.y, theme.gold, 16, speed: 210);
        shockwaves.add(Shockwave(
          x: node.x,
          y: node.y,
          maxRadius: capR * 2.8,
          maxLife: 0.72,
          color: theme.secondary,
        ));
        floatingTexts.add(FloatingText(
          text: 'SÜPER FIRLATMA!',
          x: logicalWidth / 2,
          y: node.y + 68,
          color: theme.secondary,
          fontSize: 20,
          maxLife: 1.15,
        ));
      }
    }

    // Controlled 4-stage Interactive Tutorial progression
    if (isTutorial && !tutorialCompleted) {
      if (node.index >= 4) {
        tutorialStep = 4;
        tutorialCompleted = true;
        NativeBridge.playSound('unlock');
        NativeBridge.hapticMedium();
        _spawnBurst(node.x, node.y, theme.gold, 34, speed: 260);
        onStateChanged?.call();
      } else if (node.index > tutorialStep) {
        tutorialStep = node.index;
        onStateChanged?.call();
      }
    }

    _checkBestScore();
    _progressMission(MissionKind.reachScore, score, theme, absolute: true);
    _checkBadges(theme);
    _checkPrestigeUnlocks(theme);
    onHudChanged?.call();
  }

  void _checkBadges(GameTheme theme) {
    if (devMode || isTutorial || mode == GameMode.zen) return;
    final checks = <(String, bool)>[
      ('first_climb', score >= 500),
      ('combo_master', combo >= 8 || profile.allTimeMaxCombo >= 8),
      ('sky_walker', score >= 2000),
      ('wall_artist', profile.totalCloseCalls >= 15),
      ('shield_breaker', profile.totalShieldsSmashed >= 10),
      ('veteran', profile.totalGames >= 25),
    ];
    for (final entry in checks) {
      final id = entry.$1;
      if (!entry.$2 || profile.unlockedBadges.contains(id)) continue;
      final badge = masteryBadges.firstWhere((b) => b.id == id);
      profile.saveUnlockBadge(id);
      totalShards += badge.rewardShards;
      runShards += badge.rewardShards;
      NativeBridge.setInt('total_shards', totalShards);
      NativeBridge.playSound('mission');
      NativeBridge.hapticMedium();
      onBannerNotification?.call(
        'BAŞARIM AÇILDI',
        badge.title,
        badge.rewardShards,
      );
      floatingTexts.add(FloatingText(
        text: '${badge.title.toUpperCase()}! +${badge.rewardShards} ♦',
        x: logicalWidth / 2,
        y: orbY + 72,
        color: theme.gold,
        fontSize: 17,
        maxLife: 1.35,
      ));
    }
  }

  void _progressMission(
    MissionKind kind,
    int value,
    GameTheme theme, {
    bool absolute = false,
  }) {
    if (devMode || isTutorial || mode == GameMode.zen) return;
    final m = profile.currentMission;
    if (m.kind != kind) return;
    if (absolute) {
      if (value > profile.missionProgress) {
        profile.missionProgress = value;
      }
    } else {
      profile.missionProgress += value;
    }

    if (profile.missionProgress >= m.target) {
      totalShards += m.rewardShards;
      runShards += m.rewardShards;
      NativeBridge.setInt('total_shards', totalShards);
      profile.missionIndex += 1;
      profile.missionProgress = 0;
      NativeBridge.playSound('mission');
      NativeBridge.hapticMedium();
      onBannerNotification?.call(
        'GÖREV TAMAMLANDI',
        m.title,
        m.rewardShards,
      );
      floatingTexts.add(FloatingText(
        text: 'GÖREV TAMAM! +${m.rewardShards} ♦',
        x: logicalWidth / 2,
        y: orbY + 64,
        color: theme.gold,
        fontSize: 19,
        maxLife: 1.2,
      ));
    }
    profile.saveMission();
  }

  void _addFever(double amount, GameTheme theme) {
    feverMeter = (feverMeter + amount).clamp(0.0, 1.0);
    if (feverMeter >= 1.0) {
      feverTimeLeft = 5.5;
      shakeIntensity = 8.0;
      NativeBridge.playSound('fever');
      _syncMusicIntensity();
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
    if (devMode || isTutorial) return;
    if (mode == GameMode.daily) {
      if (score > dailyBest) {
        dailyBest = score;
        isNewBest = true;
      }
    } else if (mode == GameMode.sprint) {
      if (score > sprintBest) {
        sprintBest = score;
        isNewBest = true;
      }
    } else if (mode == GameMode.hardcore) {
      if (score > hardcoreBest) {
        hardcoreBest = score;
        isNewBest = true;
      }
    } else if (mode == GameMode.classic) {
      if (score > bestScore) {
        bestScore = score;
        isNewBest = true;
        if (orbY > bestHeight) {
          bestHeight = orbY;
        }
      }
    }
  }

  void _checkPrestigeUnlocks(GameTheme theme) {
    if (devMode || isTutorial || mode == GameMode.zen) return;

    void celebrate(String itemName) {
      NativeBridge.playSound('mission');
      NativeBridge.hapticHeavy();
      onBannerNotification?.call('PRESTİJ AÇILDI', itemName, 0);
      floatingTexts.add(FloatingText(
        text: 'PRESTİJ: $itemName!',
        x: logicalWidth / 2,
        y: orbY + 86,
        color: theme.gold,
        fontSize: 18,
        maxLife: 1.5,
      ));
    }

    final prestigeThemeIdx =
        gameThemes.indexWhere((e) => e.prestigeQuest != null);
    if (prestigeThemeIdx >= 0 &&
        max(score, bestScore) >= 20000 &&
        !profile.unlockedThemes.contains(prestigeThemeIdx)) {
      profile.saveUnlockTheme(prestigeThemeIdx);
      celebrate('Yıldız İmparatoru Teması');
    }

    final prestigeSkinIdx =
        orbSkins.indexWhere((e) => e.prestigeQuest != null);
    if (prestigeSkinIdx >= 0 &&
        profile.totalSlingshots >= 15 &&
        !profile.unlockedSkins.contains(prestigeSkinIdx)) {
      profile.saveUnlockSkin(prestigeSkinIdx);
      celebrate('Karadelik Küresi');
    }

    final prestigeTrailIdx =
        trailStyles.indexWhere((e) => e.prestigeQuest != null);
    if (prestigeTrailIdx >= 0 &&
        max(combo, profile.allTimeMaxCombo) >= 18 &&
        !profile.unlockedTrails.contains(prestigeTrailIdx)) {
      profile.saveUnlockTrail(prestigeTrailIdx);
      celebrate('Süpernova İzi');
    }

    final prestigeNodeIdx =
        nodeStyles.indexWhere((e) => e.prestigeQuest != null);
    if (prestigeNodeIdx >= 0 &&
        profile.totalShieldsSmashed >= 40 &&
        !profile.unlockedNodes.contains(prestigeNodeIdx)) {
      profile.saveUnlockNode(prestigeNodeIdx);
      celebrate('Göksel Mühür Yörüngesi');
    }

    final prestigeImpactIdx =
        impactStyles.indexWhere((e) => e.prestigeQuest != null);
    if (prestigeImpactIdx >= 0 &&
        (hardcoreBest >= 5000 || (mode == GameMode.hardcore && score >= 5000)) &&
        !profile.unlockedImpacts.contains(prestigeImpactIdx)) {
      profile.saveUnlockImpact(prestigeImpactIdx);
      celebrate('Kıyamet Halkası Efekti');
    }
  }

  void _respawnTutorialOrb(GameTheme theme, String hint) {
    isOrbiting = true;
    isAiming = false;
    orbVx = 0;
    orbVy = 0;
    currentOrbitRadius = currentNode.orbitRadius;
    orbitRadiusVel = 0;
    orbitAngle = -pi / 2;
    orbX = currentNode.x + cos(orbitAngle) * currentNode.orbitRadius;
    orbY = currentNode.y + sin(orbitAngle) * currentNode.orbitRadius;
    trail.clear();
    NativeBridge.playSound('land');
    NativeBridge.hapticLight();
    floatingTexts.add(FloatingText(
      text: hint,
      x: logicalWidth / 2,
      y: currentNode.y + 46,
      color: theme.primary,
      fontSize: 16,
      maxLife: 1.0,
    ));
  }

  void _beginHitStop(GameTheme theme, String reason) {
    if (isTutorial) {
      _respawnTutorialOrb(
        theme,
        reason.contains('LAZER') ? 'Boşluktan geç!' : 'Tekrar dene!',
      );
      return;
    }
    hitStopLeft = 0.085;
    shakeIntensity = 15.0;
    _pendingDeathReason = reason;
    _pendingDeathTheme = theme;
    NativeBridge.hapticHeavy();
  }

  void _applyDoubleHarvestIfActive() {
    if (!activeDoubleShardsRun || isTutorial || devMode) return;
    final undoubled = runShards - _doubledShardsAwarded;
    if (undoubled > 0) {
      totalShards += undoubled;
      runShards += undoubled;
      _doubledShardsAwarded = runShards;
    }
  }

  void _finalizeGameOver(GameTheme theme, String reason) {
    if (isTutorial) {
      _respawnTutorialOrb(theme, 'Tekrar dene!');
      return;
    }
    _applyDoubleHarvestIfActive();
    state = GameState.gameOver;
    gameOverCooldown = 0.35;
    NativeBridge.stopMusic();
    NativeBridge.playSound('gameover');
    _spawnBurst(orbX, orbY, theme.danger, 34, speed: 290);
    _spawnBurst(orbX, orbY, theme.primary, 18, speed: 210);
    shockwaves.add(Shockwave(
      x: orbX,
      y: orbY,
      maxRadius: 145,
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
    if (!devMode) {
      if (mode != GameMode.zen) {
        profile.recordScore(score);
      }
      profile.saveStats();
      NativeBridge.setInt('best_score', bestScore);
      NativeBridge.setInt('daily_best_$todayDateKey', dailyBest);
      NativeBridge.setInt('sprint_best', sprintBest);
      NativeBridge.setInt('hardcore_best', hardcoreBest);
      NativeBridge.setInt('best_height', bestHeight.round());
      NativeBridge.setInt('total_shards', totalShards);
    }
    _captureLastRunSnapshot();
    onStateChanged?.call();
  }

  /// Ends an active run from the Pause popup using the same persistence & menu
  /// transition mechanics as losing and returning to the main screen.
  void abandonRunToMenu() {
    _applyDoubleHarvestIfActive();
    NativeBridge.stopMusic();
    NativeBridge.playSound('shard');
    NativeBridge.hapticLight();
    if (!devMode && !isTutorial) {
      if (mode != GameMode.zen && score > 0) {
        profile.recordScore(score);
      }
      profile.saveStats();
      NativeBridge.setInt('best_score', bestScore);
      NativeBridge.setInt('daily_best_$todayDateKey', dailyBest);
      NativeBridge.setInt('sprint_best', sprintBest);
      NativeBridge.setInt('hardcore_best', hardcoreBest);
      NativeBridge.setInt('best_height', bestHeight.round());
      NativeBridge.setInt('total_shards', totalShards);
    }
    _captureLastRunSnapshot();
    resetWorld(toMenu: true);
    onStateChanged?.call();
  }

  void _captureLastRunSnapshot() {
    if (isTutorial || score <= 0) return;
    lastRunScore = score;
    lastRunMaxCombo = maxCombo;
    lastRunBest = activeModeBest;
    lastRunIsNewBest = isNewBest;
    lastRunMode = mode;
    lastRunTitle = currentRunTitle;
    if (!devMode) {
      NativeBridge.setInt('last_run_score', lastRunScore);
      NativeBridge.setInt('last_run_combo', lastRunMaxCombo);
      NativeBridge.setInt('last_run_best', lastRunBest);
      NativeBridge.setBool('last_run_new_best', lastRunIsNewBest);
      NativeBridge.setInt('last_run_mode', lastRunMode.index);
      NativeBridge.setString('last_run_title', lastRunTitle);
    }
  }

  void _spawnBurst(double x, double y, Color color, int count,
      {double speed = 160}) {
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
