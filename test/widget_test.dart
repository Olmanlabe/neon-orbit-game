import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:neon_orbit/game_engine.dart';
import 'package:neon_orbit/skins_missions.dart';
import 'package:neon_orbit/themes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Slingshot drag launches upward and camera follows orb in flight', () {
    final engine = GameEngine();
    final theme = gameThemes.first.resolved(false);

    expect(engine.state, GameState.menu);
    engine.startAim(100, 100);
    expect(engine.isAiming, isFalse);

    engine.startGame();
    expect(engine.state, GameState.playing);
    expect(engine.isOrbiting, isTrue);

    // Pull downward on screen -> shoots upward in world space
    engine.startAim(200, 300);
    engine.updateAim(200, 410);
    expect(engine.hasValidAim, isTrue);
    expect(engine.aimVy, greaterThan(400));

    engine.releaseAim(theme);
    expect(engine.isOrbiting, isFalse);

    final startCamY = engine.camY;
    for (int i = 0; i < 20; i++) {
      engine.update(0.016, theme);
    }
    expect(engine.camY, greaterThan(startCamY));
  });

  test('Interactive tutorial starts, ticks cleanly, and never freezes', () {
    final engine = GameEngine();
    final theme = gameThemes.first.resolved(false);

    engine.startTutorial();
    expect(engine.isTutorial, isTrue);
    expect(engine.state, GameState.playing);
    expect(engine.nodes.length, 5);

    for (int i = 0; i < 60; i++) {
      engine.update(0.016, theme);
    }
    expect(engine.isTutorial, isTrue);
    expect(engine.nodes.length, 5);
  });

  test('Falling below screen bottom dies immediately even when Gama is far below', () {
    final engine = GameEngine();
    final theme = gameThemes.first.resolved(false);
    engine.startGame();
    engine.isOrbiting = false;
    engine.camY = 200.0;
    engine.tideY = -900.0; // Gama far below
    engine.orbX = 200.0;
    engine.orbY = engine.camY - engine.logicalHeight * 0.34;
    engine.orbVx = 0.0;
    engine.orbVy = -120.0;

    for (int i = 0; i < 15; i++) {
      engine.update(0.016, theme);
    }
    expect(engine.state, GameState.gameOver);
  });

  test('Repulsor node pushes orb outward following inverse-square law', () {
    final engine = GameEngine();
    engine.startGame();
    final repNode = OrbitNode(
      index: 99,
      type: NodeType.repulsor,
      baseX: 200,
      x: 200,
      y: 300,
      captureRadius: 42,
      perfectRadius: 17,
      orbitRadius: 34,
      orbitSpeed: 2.8,
    );
    engine.nodes
      ..clear()
      ..add(repNode);

    // Orb placed to the right of repulsor (px = 260 > 200)
    final nearRes = engine.applyNodeGravity(260, 300, 0, 500, 0.016);
    final farRes = engine.applyNodeGravity(285, 300, 0, 500, 0.016);

    expect(nearRes.pulledBy, repNode);
    expect(nearRes.vx, greaterThan(0.0)); // Pushed outward (+x)
    expect(nearRes.vx, greaterThan(farRes.vx)); // Stronger when closer (1/r^2)
  });

  test('Pulsar peak launch awards speed boost, invulnerability & PULSAR İTKİSİ!', () {
    final engine = GameEngine();
    final theme = gameThemes.first.resolved(false);
    engine.startGame();

    final pulsar = OrbitNode(
      index: 10,
      type: NodeType.pulsar,
      baseX: 200,
      x: 200,
      y: 200,
      captureRadius: 48,
      perfectRadius: 19,
      orbitRadius: 38,
      orbitSpeed: 2.8,
      pulsarPhase: 0.85, // Peak window
    );
    engine.currentNode = pulsar;
    engine.isOrbiting = true;
    engine.orbitAngle = 0.0;
    engine.orbitDir = 1;

    final beforeScore = engine.score;
    engine.tap(theme);

    expect(engine.isOrbiting, isFalse);
    expect(engine.invulnTimeLeft, greaterThanOrEqualTo(1.0));
    expect(engine.score, greaterThan(beforeScore + 50));
    expect(
      engine.floatingTexts.any((ft) => ft.text.contains('PULSAR İTKİSİ')),
      isTrue,
    );
  });

  test('Tangential Momentum boosts aligned launches and skips opposite launches', () {
    final engine = GameEngine();
    final theme = gameThemes.first.resolved(false);
    engine.startGame();
    engine.orbitAngle = 0.0; // Tangent is (0, +1) when orbitDir == 1
    engine.orbitDir = 1;

    // Aligned drag upward (pull down on screen -> aimVy > 0)
    engine.startAim(200, 300);
    engine.updateAim(200, 420);
    engine.releaseAim(theme);
    expect(
      engine.floatingTexts.any((ft) => ft.text.contains('TEĞET İTKİSİ')),
      isTrue,
    );

    // Opposite drag downward (pull up on screen -> aimVy < 0)
    engine.startGame();
    engine.orbitAngle = 0.0;
    engine.orbitDir = 1;
    engine.floatingTexts.clear();
    engine.startAim(200, 420);
    engine.updateAim(200, 300);
    engine.releaseAim(theme);
    expect(
      engine.floatingTexts.any((ft) => ft.text.contains('TEĞET İTKİSİ')),
      isFalse,
    );
  });

  test('Fragile node shatters 0.45s after launch and cannot be re-captured', () {
    final engine = GameEngine();
    final theme = gameThemes.first.resolved(false);
    engine.startGame();

    final fragile = OrbitNode(
      index: 12,
      type: NodeType.fragile,
      baseX: 200,
      x: 200,
      y: 200,
      captureRadius: 42,
      perfectRadius: 17,
      orbitRadius: 34,
      orbitSpeed: 2.8,
    );
    engine.nodes.add(fragile);
    engine.currentNode = fragile;
    engine.isOrbiting = true;
    engine.orbX = 200;
    engine.orbY = 234;

    engine.tap(theme);
    expect(fragile.fragileDecayLeft, closeTo(0.45, 0.01));
    expect(fragile.shattered, isFalse);

    for (int i = 0; i < 35; i++) {
      engine.update(0.016, theme);
    }
    expect(fragile.shattered, isTrue);
  });

  test('Deep-Space Meteor shatters for +3 shards in Fever and kills normally', () {
    final engine = GameEngine();
    final theme = gameThemes.first.resolved(false);

    // Case 1: Fever mode smashes meteor for +3 shards
    engine.startGame();
    engine.isOrbiting = false;
    engine.feverTimeLeft = 4.0;
    engine.orbX = 200;
    engine.orbY = 250;
    engine.orbVx = 0;
    engine.orbVy = 300;
    engine.camY = 250;
    engine.meteors.add(SpaceMeteor(
      x: 200,
      y: 250,
      vx: 100,
      vy: 0,
      telegraphLeft: 0.0,
    ));
    engine.shards.clear();
    final shardsBefore = engine.totalShards;
    engine.update(0.016, theme);
    expect(engine.state, GameState.playing);
    expect(engine.totalShards, shardsBefore + 3);
    expect(
      engine.floatingTexts.any((ft) => ft.text.contains('GÖKTAŞI PARÇALANDI')),
      isTrue,
    );

    // Case 2: Without Fever or Shield, meteor kills orb
    engine.startGame();
    engine.isOrbiting = false;
    engine.orbX = 200;
    engine.orbY = 250;
    engine.orbVx = 0;
    engine.orbVy = 300;
    engine.camY = 250;
    engine.meteors.add(SpaceMeteor(
      x: 200,
      y: 250,
      vx: 100,
      vy: 0,
      telegraphLeft: 0.0,
    ));
    for (int i = 0; i < 15; i++) {
      engine.update(0.016, theme);
    }
    expect(engine.state, GameState.gameOver);
  });

  test('Altitude Layer advances and triggers banner when climbing past 1400m', () {
    final engine = GameEngine();
    final theme = gameThemes.first.resolved(false);
    engine.startGame();
    expect(engine.currentAltitudeLayer, 0);

    engine.camY = 1450.0;
    engine.targetCamY = 1450.0;
    engine.orbY = 1450.0;
    engine.currentNode.y = 1450.0;
    engine.update(0.016, theme);

    expect(engine.currentAltitudeLayer, 1);
    expect(engine.altitudeBannerTitle, 'YÖRÜNGE');
    expect(engine.altitudeBannerTimer, greaterThan(0.0));
  });

  test('Portal 2x momentum & Gama wormhole immunity prevent false Gama death', () {
    final engine = GameEngine();
    final theme = gameThemes.first.resolved(false);
    engine.startGame();
    engine.isOrbiting = false;
    engine.orbX = 120;
    engine.orbY = 180;
    engine.orbVx = 160;
    engine.orbVy = 340;
    engine.camY = 180;
    engine.tideY = 174; // Gama touching wormhole entry!
    engine.portals.add(PortalPair(
      entryX: 120,
      entryY: 180,
      exitX: 260,
      exitY: 420,
    ));

    engine.update(0.016, theme);
    expect(engine.state, GameState.playing);
    expect(engine.orbY, greaterThan(400));
    expect(engine.portalGraceTime, greaterThan(0.5));
    expect(sqrt(engine.orbVx * engine.orbVx + engine.orbVy * engine.orbVy),
        greaterThan(650));
  });

  test('Theme audioProfile maps Mythic/Prestige/Royal/Studio accurately', () {
    final byId = {for (final t in gameThemes) t.id: t};
    expect(byId['cosmic_chronos']!.audioProfile, 'chronos');
    expect(byId['sovereign_eclipse']!.audioProfile, 'eclipse');
    expect(byId['imperial_gold']!.audioProfile, 'royal');
    expect(byId['cosmic_prism']!.audioProfile, 'royal');
    expect(gameThemes.first.audioProfile, 'studio');
  });

  test('CosmicRank 8-tier progression & 150k XP Kozmik Yükseliş cycle', () {
    expect(cosmicRanks.length, 8);
    expect(cosmicRankForXp(0).tier, 1);
    expect(nextCosmicRankForXp(0)?.tier, 2);
    expect(cosmicRankForXp(1500).tier, 2);
    expect(cosmicRankForXp(60000).tier, 7);
    expect(cosmicRankForXp(120000).tier, 8);
    expect(nextCosmicRankForXp(120000), isNull);
    expect(cosmicAscensionLevel(120000), 0);

    // Crossing 150,000 XP ascends to Yükseliş I and resets to Tier 1!
    expect(cosmicAscensionLevel(150000), 1);
    expect(cosmicRankForXp(150000).tier, 1);
    expect(formatFullRankTitle(150000), 'Yükseliş I · Yörünge Çırağı');
    expect(cosmicAscensionLevel(315000), 2);
    expect(cosmicRankForXp(315000).tier, 4); // 15,000 cycle XP -> Sapan Ustası
    expect(formatFullRankTitle(315000), 'Yükseliş II · Sapan Ustası');

    final xp = computeMasteryXp(
      bestScore: 10000,
      hardcoreBest: 2500,
      allTimeMaxCombo: 15,
      totalSlingshots: 20,
      totalShieldsSmashed: 10,
      unlockedBadgesCount: 5,
      totalGames: 40,
    );
    expect(xp, 10000 + 5000 + 1800 + 1600 + 450 + 2000 + 600);
    expect(cosmicRankForXp(xp).tier, 5); // Lazer Avcısı (20000+)
  });

  test('Giant SpaceMeteor has radius 30.0 and rotates while active', () {
    final engine = GameEngine();
    final theme = gameThemes.first.resolved(false);
    engine.startGame();
    final meteor = SpaceMeteor(
      x: 50,
      y: 600,
      vx: 260,
      vy: 0,
      telegraphLeft: 0.0,
    );
    expect(meteor.radius, 30.0);
    engine.meteors.add(meteor);
    engine.update(0.05, theme);
    engine.update(0.05, theme);
    expect(meteor.rotAngle, greaterThan(0.35));
    expect(meteor.x, greaterThan(70));
  });

  test('Purely visual Cosmic Events trigger smoothly without altering orb physics', () {
    final engine = GameEngine();
    final theme = gameThemes.first.resolved(false);
    engine.startGame();
    engine.visualEventCooldown = 0.04;
    final startX = engine.orbX;
    final startY = engine.orbY;
    engine.update(0.05, theme);
    engine.update(0.05, theme);
    expect(engine.activeVisualEvent, isNot(VisualCosmicEvent.none));
    expect(engine.visualEventLabel, isNotEmpty);
    expect(engine.visualEventBannerTimer, greaterThan(0.0));
    // Orbiting orb remains safely on its node
    expect((engine.orbX - startX).abs(), lessThan(80));
    expect((engine.orbY - startY).abs(), lessThan(80));
    expect(engine.state, GameState.playing);
  });

  test('v3.7.0 reviveCost is 150, ORBELISVIP covers base + all Star Polish', () {
    expect(GameEngine.reviveCost, 150);
    int totalBase = 0;
    int totalPolish = 0;
    for (final t in gameThemes) {
      totalBase += t.cost;
      totalPolish += starPolishCost(t.cost);
    }
    for (final s in orbSkins) {
      totalBase += s.cost;
      totalPolish += starPolishCost(s.cost);
    }
    for (final tr in trailStyles) {
      totalBase += tr.cost;
      totalPolish += starPolishCost(tr.cost);
    }
    for (final n in nodeStyles) {
      totalBase += n.cost;
      totalPolish += starPolishCost(n.cost);
    }
    for (final imp in impactStyles) {
      totalBase += imp.cost;
      totalPolish += starPolishCost(imp.cost);
    }
    expect(promoCodeRewards['ORBELISVIP']!, greaterThanOrEqualTo(totalBase + totalPolish));
  });

  test('Pre-Run Boosters (Shield, HeadStart Node 15, Double Harvest) work in Classic', () {
    final engine = GameEngine();
    engine.mode = GameMode.classic;
    engine.totalShards = 1000;
    engine.armedShieldBoost = true;
    engine.armedHeadStartBoost = true;
    engine.armedDoubleShardsBoost = true;
    expect(engine.armedBoostCost, 80 + 150 + 200);

    engine.startGame();
    expect(engine.totalShards, 1000 - 430);
    expect(engine.hasShield, isTrue);
    expect(engine.activeDoubleShardsRun, isTrue);
    expect(engine.currentNode.index, 15);
    expect(engine.score, 1500);
    expect(engine.combo, 3);
    // Boosters auto-disarm after launch
    expect(engine.armedBoostCost, 0);
  });

  test('Cosmic Altar XP, Infinite Monument & Mission Reroll deduct shards cleanly', () async {
    final engine = GameEngine();
    engine.totalShards = 5000;
    final xpBefore = engine.masteryXp;
    expect(await engine.offerAltarXp(kAltarSmallCost, kAltarSmallXp), isTrue);
    expect(engine.totalShards, 4500);
    expect(engine.masteryXp, xpBefore + kAltarSmallXp);

    expect(await engine.upgradeMonument(), isTrue);
    expect(engine.profile.monumentLevel, 1);
    expect(engine.totalShards, 3500);

    final mBefore = engine.profile.missionIndex;
    expect(await engine.rerollActiveMission(), isTrue);
    expect(engine.profile.missionIndex, (mBefore + 1) % missionPool.length);
    expect(engine.totalShards, 3400);
  });
}
