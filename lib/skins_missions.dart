import 'native_bridge.dart';

enum OrbSkinType { classic, star, diamond, nova }

enum TrailStyleType { classic, lightning, pixel, rainbow }

class OrbSkin {
  final OrbSkinType type;
  final String name;
  final int cost;

  const OrbSkin({
    required this.type,
    required this.name,
    required this.cost,
  });
}

class TrailStyle {
  final TrailStyleType type;
  final String name;
  final int cost;

  const TrailStyle({
    required this.type,
    required this.name,
    required this.cost,
  });
}

const List<OrbSkin> orbSkins = [
  OrbSkin(type: OrbSkinType.classic, name: 'Klasik Küre', cost: 0),
  OrbSkin(type: OrbSkinType.star, name: 'Yıldız Çekirdek', cost: 85),
  OrbSkin(type: OrbSkinType.diamond, name: 'Kristal Prizma', cost: 200),
  OrbSkin(type: OrbSkinType.nova, name: 'Süper Nova', cost: 420),
];

const List<TrailStyle> trailStyles = [
  TrailStyle(type: TrailStyleType.classic, name: 'Neon İz', cost: 0),
  TrailStyle(type: TrailStyleType.lightning, name: 'Yıldırım', cost: 110),
  TrailStyle(type: TrailStyleType.pixel, name: 'Piksel Akışı', cost: 260),
  TrailStyle(type: TrailStyleType.rainbow, name: 'Gökkuşağı', cost: 480),
];

enum MissionKind {
  perfectStreak,
  wallBounceLand,
  smashShield,
  reachScore,
  collectShards,
  nearMiss,
}

class GameMission {
  final String id;
  final MissionKind kind;
  final String title;
  final int target;
  final int rewardShards;

  const GameMission({
    required this.id,
    required this.kind,
    required this.title,
    required this.target,
    required this.rewardShards,
  });
}

const List<GameMission> missionPool = [
  GameMission(
    id: 'm_combo_5',
    kind: MissionKind.perfectStreak,
    title: 'Tek turda 5x Kombo zinciri yap',
    target: 5,
    rewardShards: 18,
  ),
  GameMission(
    id: 'm_wall_4',
    kind: MissionKind.wallBounceLand,
    title: 'Duvar sekmesiyle 4 kez düğüme in',
    target: 4,
    rewardShards: 20,
  ),
  GameMission(
    id: 'm_shards_25',
    kind: MissionKind.collectShards,
    title: 'Toplam 25 Kristal topla',
    target: 25,
    rewardShards: 22,
  ),
  GameMission(
    id: 'm_score_1200',
    kind: MissionKind.reachScore,
    title: 'Tek turda 1200 puana ulaş',
    target: 1200,
    rewardShards: 30,
  ),
  GameMission(
    id: 'm_smash_4',
    kind: MissionKind.smashShield,
    title: 'Aşırı Yük ile 4 lazer kalkanı kır',
    target: 4,
    rewardShards: 32,
  ),
  GameMission(
    id: 'm_nearmiss_6',
    kind: MissionKind.nearMiss,
    title: '6 kez Kıl Payı / Son Anda bonusu al',
    target: 6,
    rewardShards: 28,
  ),
];

class PersistentProfile {
  Set<int> unlockedThemes = {0};
  Set<int> unlockedSkins = {0};
  Set<int> unlockedTrails = {0};
  int selectedSkinIdx = 0;
  int selectedTrailIdx = 0;

  int totalGames = 0;
  int totalLaunches = 0;
  int totalShieldsSmashed = 0;
  int totalCloseCalls = 0;
  int allTimeMaxCombo = 0;
  List<int> topScores = [];

  int missionIndex = 0;
  int missionProgress = 0;

  GameMission get currentMission => missionPool[missionIndex % missionPool.length];

  Future<void> load() async {
    selectedSkinIdx = await NativeBridge.getInt('selected_skin');
    selectedTrailIdx = await NativeBridge.getInt('selected_trail');
    totalGames = await NativeBridge.getInt('stat_games');
    totalLaunches = await NativeBridge.getInt('stat_launches');
    totalShieldsSmashed = await NativeBridge.getInt('stat_smashed');
    totalCloseCalls = await NativeBridge.getInt('stat_close');
    allTimeMaxCombo = await NativeBridge.getInt('stat_max_combo');
    missionIndex = await NativeBridge.getInt('mission_idx');
    missionProgress = await NativeBridge.getInt('mission_prog');

    final themesStr = await NativeBridge.getString('unlocked_themes', defaultValue: '0');
    unlockedThemes = themesStr
        .split(',')
        .where((e) => e.isNotEmpty)
        .map((e) => int.tryParse(e) ?? 0)
        .toSet()
      ..add(0);

    final skinsStr = await NativeBridge.getString('unlocked_skins', defaultValue: '0');
    unlockedSkins = skinsStr
        .split(',')
        .where((e) => e.isNotEmpty)
        .map((e) => int.tryParse(e) ?? 0)
        .toSet()
      ..add(0);

    final trailsStr = await NativeBridge.getString('unlocked_trails', defaultValue: '0');
    unlockedTrails = trailsStr
        .split(',')
        .where((e) => e.isNotEmpty)
        .map((e) => int.tryParse(e) ?? 0)
        .toSet()
      ..add(0);

    final topStr = await NativeBridge.getString('top_scores', defaultValue: '');
    topScores = topStr
        .split(',')
        .where((e) => e.isNotEmpty)
        .map((e) => int.tryParse(e) ?? 0)
        .toList();
  }

  Future<void> saveUnlockTheme(int idx) async {
    unlockedThemes.add(idx);
    await NativeBridge.setString('unlocked_themes', unlockedThemes.join(','));
  }

  Future<void> saveUnlockSkin(int idx) async {
    unlockedSkins.add(idx);
    await NativeBridge.setString('unlocked_skins', unlockedSkins.join(','));
  }

  Future<void> saveUnlockTrail(int idx) async {
    unlockedTrails.add(idx);
    await NativeBridge.setString('unlocked_trails', unlockedTrails.join(','));
  }

  Future<void> saveStats() async {
    await NativeBridge.setInt('stat_games', totalGames);
    await NativeBridge.setInt('stat_launches', totalLaunches);
    await NativeBridge.setInt('stat_smashed', totalShieldsSmashed);
    await NativeBridge.setInt('stat_close', totalCloseCalls);
    await NativeBridge.setInt('stat_max_combo', allTimeMaxCombo);
    await NativeBridge.setString('top_scores', topScores.join(','));
  }

  Future<void> saveMission() async {
    await NativeBridge.setInt('mission_idx', missionIndex);
    await NativeBridge.setInt('mission_prog', missionProgress);
  }

  void recordScore(int score) {
    if (score <= 0) return;
    topScores.add(score);
    topScores.sort((a, b) => b.compareTo(a));
    if (topScores.length > 5) {
      topScores = topScores.sublist(0, 5);
    }
  }
}
