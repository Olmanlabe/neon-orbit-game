import 'native_bridge.dart';

enum OrbSkinType {
  classic,
  star,
  diamond,
  nova,
  saturn,
  hexagon,
  atomic,
  solarCrown,
  blackHole,
  chronosCore,
}

enum TrailStyleType {
  classic,
  lightning,
  pixel,
  rainbow,
  stardust,
  flame,
  helix,
  prismRibbon,
  supernova,
  quantumAurora,
}

enum NodeStyleType {
  watchwork,
  compass,
  hexSeal,
  clockGear,
  mandala,
  astrolabe,
  celestialSeal,
  grandChronograph,
}

enum ImpactStyleType {
  classicRing,
  hexPulse,
  starburst,
  doubleResonance,
  supernovaRays,
  eclipseBurst,
  galacticNova,
}

class OrbSkin {
  final OrbSkinType type;
  final String name;
  final String desc;
  final int cost;
  final String? prestigeQuest;
  final bool isMythic;

  const OrbSkin({
    required this.type,
    required this.name,
    required this.desc,
    required this.cost,
    this.prestigeQuest,
    this.isMythic = false,
  });
}

class TrailStyle {
  final TrailStyleType type;
  final String name;
  final String desc;
  final int cost;
  final String? prestigeQuest;
  final bool isMythic;

  const TrailStyle({
    required this.type,
    required this.name,
    required this.desc,
    required this.cost,
    this.prestigeQuest,
    this.isMythic = false,
  });
}

class NodeStyle {
  final NodeStyleType type;
  final String name;
  final String desc;
  final int cost;
  final String? prestigeQuest;
  final bool isMythic;

  const NodeStyle({
    required this.type,
    required this.name,
    required this.desc,
    required this.cost,
    this.prestigeQuest,
    this.isMythic = false,
  });
}

class ImpactStyle {
  final ImpactStyleType type;
  final String name;
  final String desc;
  final int cost;
  final String? prestigeQuest;
  final bool isMythic;

  const ImpactStyle({
    required this.type,
    required this.name,
    required this.desc,
    required this.cost,
    this.prestigeQuest,
    this.isMythic = false,
  });
}

const List<OrbSkin> orbSkins = [
  OrbSkin(type: OrbSkinType.classic, name: 'Klasik Küre', desc: 'Parlak cam küre', cost: 0),
  OrbSkin(type: OrbSkinType.star, name: 'Yıldız Çekirdek', desc: 'Dönen 8 köşeli yıldız', cost: 350),
  OrbSkin(type: OrbSkinType.diamond, name: 'Kristal Prizma', desc: 'Keskin elmas form', cost: 700),
  OrbSkin(type: OrbSkinType.nova, name: 'Süper Nova', desc: 'Obsidyen çerçeveli çekirdek', cost: 1100),
  OrbSkin(type: OrbSkinType.saturn, name: 'Halkalı Satürn', desc: 'Eğik altın yörünge halkalı', cost: 1650),
  OrbSkin(type: OrbSkinType.hexagon, name: 'Altıgen Çekirdek', desc: 'Dönen geometrik mühür', cost: 2300),
  OrbSkin(type: OrbSkinType.atomic, name: 'Atomik Çekirdek', desc: 'Çift elektron yörüngeli', cost: 3200),
  OrbSkin(type: OrbSkinType.solarCrown, name: 'Güneş Tacı', desc: '12 ışınlı kraliyet çekirdeği', cost: 4600),
  OrbSkin(
    type: OrbSkinType.blackHole,
    name: 'Karadelik',
    desc: 'Olay ufku & altın yığılma diski',
    cost: 0,
    prestigeQuest: '15 Yerçekimi Sapanı',
  ),
  OrbSkin(
    type: OrbSkinType.chronosCore,
    name: 'Zaman Çekirdeği',
    desc: 'Çift jiroskop halka & 4 uydu',
    cost: 18000,
    isMythic: true,
  ),
];

const List<TrailStyle> trailStyles = [
  TrailStyle(type: TrailStyleType.classic, name: 'İpek Şerit', desc: 'Yumuşak mürekkep-altın iz', cost: 0),
  TrailStyle(type: TrailStyleType.lightning, name: 'Yıldırım', desc: 'Kırıklı elektrik arkı', cost: 400),
  TrailStyle(type: TrailStyleType.pixel, name: 'Piksel Akışı', desc: 'Retro geometrik kareler', cost: 800),
  TrailStyle(type: TrailStyleType.rainbow, name: 'Gökkuşağı', desc: 'Akışkan spektrum şeridi', cost: 1300),
  TrailStyle(type: TrailStyleType.stardust, name: 'Yıldız Tozu', desc: 'Parıltılı ışıltı kristalleri', cost: 1950),
  TrailStyle(type: TrailStyleType.flame, name: 'Plazma Alevi', desc: 'Titreşen kor alevi izi', cost: 2750),
  TrailStyle(type: TrailStyleType.helix, name: 'Çift Sarmal', desc: 'Birbirine dolanan DNA izi', cost: 3700),
  TrailStyle(type: TrailStyleType.prismRibbon, name: 'Prizma Şeridi', desc: 'Çok katmanlı efsanevi iz', cost: 5000),
  TrailStyle(
    type: TrailStyleType.supernova,
    name: 'Süpernova',
    desc: 'Yıldız patlaması & kozmik şok',
    cost: 0,
    prestigeQuest: 'x18 Kombo Yap',
  ),
  TrailStyle(
    type: TrailStyleType.quantumAurora,
    name: 'Zaman Yarığı',
    desc: 'Kronometre cetveli & gök halkaları',
    cost: 18000,
    isMythic: true,
  ),
];

const List<NodeStyle> nodeStyles = [
  NodeStyle(type: NodeStyleType.watchwork, name: 'Saat Kadranı', desc: 'Klasik kronometre çizgileri', cost: 0),
  NodeStyle(type: NodeStyleType.compass, name: 'Pusula Yıldızı', desc: '4 yönlü pirinç pusula', cost: 650),
  NodeStyle(type: NodeStyleType.hexSeal, name: 'Altıgen Mühür', desc: 'Geometrik obsidyen disk', cost: 1300),
  NodeStyle(type: NodeStyleType.clockGear, name: 'Çark Mekanizması', desc: 'Dönen metalik dişli çark', cost: 2250),
  NodeStyle(type: NodeStyleType.mandala, name: 'Lotus Mandalası', desc: 'İnce geometrik yaprak halkası', cost: 3400),
  NodeStyle(type: NodeStyleType.astrolabe, name: 'Kozmik Usturlab', desc: 'Ters dönen çift usturlab', cost: 5000),
  NodeStyle(
    type: NodeStyleType.celestialSeal,
    name: 'Göksel Mühür',
    desc: 'Ters dönen kutsal sekizgen mühür',
    cost: 0,
    prestigeQuest: '40 Lazer Kalkanı Parçala',
  ),
  NodeStyle(
    type: NodeStyleType.grandChronograph,
    name: 'Ebedi Saat Kulesi',
    desc: 'Canlı akrep-yelkovan & gök kadranı',
    cost: 17000,
    isMythic: true,
  ),
];

const List<ImpactStyle> impactStyles = [
  ImpactStyle(type: ImpactStyleType.classicRing, name: 'Klasik Halka', desc: 'Yumuşak dairesel dalga', cost: 0),
  ImpactStyle(type: ImpactStyleType.hexPulse, name: 'Altıgen Dalga', desc: 'Genişleyen altıgen şok', cost: 750),
  ImpactStyle(type: ImpactStyleType.starburst, name: 'Yıldız Patlaması', desc: '8 köşeli yıldız şoku', cost: 1550),
  ImpactStyle(type: ImpactStyleType.doubleResonance, name: 'Çift Rezonans', desc: 'İç içe metalik şok halkaları', cost: 2750),
  ImpactStyle(type: ImpactStyleType.supernovaRays, name: 'Süpernova Halesi', desc: 'Işınlı üçlü kraliyet şoku', cost: 4250),
  ImpactStyle(
    type: ImpactStyleType.eclipseBurst,
    name: 'Kıyamet Halkası',
    desc: 'Çift tutulma halkası & 12 mızrak',
    cost: 0,
    prestigeQuest: 'Usta Modda 5.000 Puan',
  ),
  ImpactStyle(
    type: ImpactStyleType.galacticNova,
    name: 'Kronos Mührü',
    desc: 'Dönen usturlab yayları & 4 pusula oku',
    cost: 17000,
    isMythic: true,
  ),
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

class MasteryBadge {
  final String id;
  final String title;
  final String desc;
  final int rewardShards;

  const MasteryBadge({
    required this.id,
    required this.title,
    required this.desc,
    required this.rewardShards,
  });
}

const List<MasteryBadge> masteryBadges = [
  MasteryBadge(
    id: 'first_climb',
    title: 'İlk Yükseliş',
    desc: 'Tek turda 500 puana ulaş',
    rewardShards: 25,
  ),
  MasteryBadge(
    id: 'combo_master',
    title: 'Akış Ustası',
    desc: '8x kombo zinciri yakala',
    rewardShards: 40,
  ),
  MasteryBadge(
    id: 'sky_walker',
    title: 'Gökyüzü Gezgini',
    desc: 'Tek turda 2000 puana ulaş',
    rewardShards: 60,
  ),
  MasteryBadge(
    id: 'wall_artist',
    title: 'Hassas Nişancı',
    desc: '15 kez kıl payı iniş yap',
    rewardShards: 35,
  ),
  MasteryBadge(
    id: 'shield_breaker',
    title: 'Kalkan Kıran',
    desc: '10 lazer kalkanı parçala',
    rewardShards: 45,
  ),
  MasteryBadge(
    id: 'veteran',
    title: 'Yörünge Kıdemlisi',
    desc: 'Toplam 25 tur tamamla',
    rewardShards: 50,
  ),
];

class CosmicRank {
  final int tier;
  final String title;
  final String subtitle;
  final int minXp;
  final int accentHex;

  const CosmicRank({
    required this.tier,
    required this.title,
    required this.subtitle,
    required this.minXp,
    required this.accentHex,
  });
}

const List<CosmicRank> cosmicRanks = [
  CosmicRank(
    tier: 1,
    title: 'Yörünge Çırağı',
    subtitle: 'İlk fırlatış ve temel yörünge dengesi',
    minXp: 0,
    accentHex: 0xFF94A3B8,
  ),
  CosmicRank(
    tier: 2,
    title: 'Gök Gezgini',
    subtitle: 'Atmosferi aşan kararlı tırmanıcı',
    minXp: 1500,
    accentHex: 0xFF38BDF8,
  ),
  CosmicRank(
    tier: 3,
    title: 'Yörünge Pilotu',
    subtitle: 'Kombo zinciri ve temiz açı kontrolü',
    minXp: 4500,
    accentHex: 0xFF10B981,
  ),
  CosmicRank(
    tier: 4,
    title: 'Sapan Ustası',
    subtitle: 'Ters kare yerçekimi ve akrobasi uzmanı',
    minXp: 10000,
    accentHex: 0xFF8B5CF6,
  ),
  CosmicRank(
    tier: 5,
    title: 'Lazer Avcısı',
    subtitle: 'Aşırı Yük ile engelleri aşan seçkin pilot',
    minXp: 20000,
    accentHex: 0xFFF43F5E,
  ),
  CosmicRank(
    tier: 6,
    title: 'Yıldız Mimarı',
    subtitle: 'Derin uzay ve Usta modunun hakimi',
    minXp: 36000,
    accentHex: 0xFFF59E0B,
  ),
  CosmicRank(
    tier: 7,
    title: 'Kronos Lordu',
    subtitle: 'Zaman ve momentumun efsanevi efendisi',
    minXp: 60000,
    accentHex: 0xFF00D4FF,
  ),
  CosmicRank(
    tier: 8,
    title: 'Tekillik Hükümdarı',
    subtitle: 'Orbelis evreninin en yüksek mertebesi',
    minXp: 100000,
    accentHex: 0xFFFFD75E,
  ),
];

int computeMasteryXp({
  required int bestScore,
  required int hardcoreBest,
  required int allTimeMaxCombo,
  required int totalSlingshots,
  required int totalShieldsSmashed,
  required int unlockedBadgesCount,
  required int totalGames,
  int bonusMasteryXp = 0,
}) {
  return bestScore +
      (hardcoreBest * 2) +
      (allTimeMaxCombo * 120) +
      (totalSlingshots * 80) +
      (totalShieldsSmashed * 45) +
      (unlockedBadgesCount * 400) +
      (totalGames * 15) +
      bonusMasteryXp;
}

/// Endgame Shard Sinks constants & pricing helpers
const int kMissionRerollCost = 100;
const int kBoostShieldCost = 80;
const int kBoostHeadStartCost = 150;
const int kBoostDoubleShardsCost = 200;
const int kAltarSmallCost = 500;
const int kAltarSmallXp = 1500;
const int kAltarLargeCost = 2500;
const int kAltarLargeXp = 8000;

int starPolishCost(int baseCost) {
  if (baseCost <= 0) return 2500;
  final scaled = ((baseCost * 0.65).round() ~/ 100) * 100;
  return scaled < 2500 ? 2500 : scaled;
}

int monumentUpgradeCost(int currentLevel) {
  return 1000 * (currentLevel + 1) + (currentLevel * currentLevel * 350);
}

/// Completing Tier 8 at 150,000 XP ascends to Yükseliş I, II, III... and cycles the 8 ranks again.
const int kAscensionCycleXp = 150000;

int cosmicAscensionLevel(int totalXp) {
  if (totalXp < kAscensionCycleXp) return 0;
  return totalXp ~/ kAscensionCycleXp;
}

int cosmicCycleXp(int totalXp) {
  if (totalXp <= 0) return 0;
  return totalXp % kAscensionCycleXp;
}

String romanNumeral(int n) {
  if (n <= 0) return '';
  const values = [100, 90, 50, 40, 10, 9, 5, 4, 1];
  const symbols = ['C', 'XC', 'L', 'XL', 'X', 'IX', 'V', 'IV', 'I'];
  var rem = n;
  final buf = StringBuffer();
  for (int i = 0; i < values.length; i++) {
    while (rem >= values[i]) {
      buf.write(symbols[i]);
      rem -= values[i];
    }
  }
  return buf.toString();
}

CosmicRank cosmicRankForXp(int totalXp) {
  final cyc = cosmicCycleXp(totalXp);
  CosmicRank current = cosmicRanks.first;
  for (final r in cosmicRanks) {
    if (cyc >= r.minXp) {
      current = r;
    } else {
      break;
    }
  }
  return current;
}

CosmicRank? nextCosmicRankForXp(int totalXp) {
  final cyc = cosmicCycleXp(totalXp);
  for (final r in cosmicRanks) {
    if (cyc < r.minXp) return r;
  }
  return null;
}

String formatFullRankTitle(int totalXp) {
  final rank = cosmicRankForXp(totalXp);
  final asc = cosmicAscensionLevel(totalXp);
  if (asc <= 0) return rank.title;
  return 'Yükseliş ${romanNumeral(asc)} · ${rank.title}';
}

const Map<String, int> promoCodeRewards = {
  'ORBELISVIP': 350000,
  'ORBELIS50000': 35000,
  'ORBELIS15000': 12000,
  'ORBELIS5000': 4000,
  'ORBELIS2500': 2000,
  'ORBELIS1000': 900,
  'ORBELIS250': 450,
};

/// Secret one-time code that unlocks the entire 5-piece Prestige Mastery Set!
const String kPrestigePromoCode = 'ORBELISPRESTIGE';

class PersistentProfile {
  Set<int> unlockedThemes = {0};
  Set<int> unlockedSkins = {0};
  Set<int> unlockedTrails = {0};
  Set<int> unlockedNodes = {0};
  Set<int> unlockedImpacts = {0};
  Set<int> polishedThemes = {};
  Set<int> polishedSkins = {};
  Set<int> polishedTrails = {};
  Set<int> polishedNodes = {};
  Set<int> polishedImpacts = {};
  Set<String> unlockedBadges = {};
  Set<String> redeemedPromos = {};

  int selectedSkinIdx = 0;
  int selectedTrailIdx = 0;
  int selectedNodeIdx = 0;
  int selectedImpactIdx = 0;

  int totalGames = 0;
  int totalLaunches = 0;
  int totalShieldsSmashed = 0;
  int totalCloseCalls = 0;
  int totalSlingshots = 0;
  int allTimeMaxCombo = 0;
  int bonusMasteryXp = 0;
  int monumentLevel = 0;
  List<int> topScores = [];
  List<int> recentScores = [];

  int missionIndex = 0;
  int missionProgress = 0;

  GameMission get currentMission => missionPool[missionIndex % missionPool.length];

  Future<void> load() async {
    selectedSkinIdx = await NativeBridge.getInt('selected_skin');
    selectedTrailIdx = await NativeBridge.getInt('selected_trail');
    selectedNodeIdx = await NativeBridge.getInt('selected_node');
    selectedImpactIdx = await NativeBridge.getInt('selected_impact');
    totalGames = await NativeBridge.getInt('stat_games');
    totalLaunches = await NativeBridge.getInt('stat_launches');
    totalShieldsSmashed = await NativeBridge.getInt('stat_smashed');
    totalCloseCalls = await NativeBridge.getInt('stat_close');
    totalSlingshots = await NativeBridge.getInt('stat_slingshots');
    allTimeMaxCombo = await NativeBridge.getInt('stat_max_combo');
    bonusMasteryXp = await NativeBridge.getInt('bonus_mastery_xp');
    monumentLevel = await NativeBridge.getInt('monument_level');
    missionIndex = await NativeBridge.getInt('mission_idx');
    missionProgress = await NativeBridge.getInt('mission_prog');

    unlockedThemes = _parseSet(
        await NativeBridge.getString('unlocked_themes', defaultValue: '0'));
    unlockedSkins = _parseSet(
        await NativeBridge.getString('unlocked_skins', defaultValue: '0'));
    unlockedTrails = _parseSet(
        await NativeBridge.getString('unlocked_trails', defaultValue: '0'));
    unlockedNodes = _parseSet(
        await NativeBridge.getString('unlocked_nodes', defaultValue: '0'));
    unlockedImpacts = _parseSet(
        await NativeBridge.getString('unlocked_impacts', defaultValue: '0'));

    polishedThemes = _parseRawSet(
        await NativeBridge.getString('polished_themes', defaultValue: ''));
    polishedSkins = _parseRawSet(
        await NativeBridge.getString('polished_skins', defaultValue: ''));
    polishedTrails = _parseRawSet(
        await NativeBridge.getString('polished_trails', defaultValue: ''));
    polishedNodes = _parseRawSet(
        await NativeBridge.getString('polished_nodes', defaultValue: ''));
    polishedImpacts = _parseRawSet(
        await NativeBridge.getString('polished_impacts', defaultValue: ''));

    final badgesStr =
        await NativeBridge.getString('unlocked_badges', defaultValue: '');
    unlockedBadges =
        badgesStr.split(',').where((e) => e.isNotEmpty).toSet();

    final promosStr =
        await NativeBridge.getString('redeemed_promos', defaultValue: '');
    redeemedPromos =
        promosStr.split(',').where((e) => e.isNotEmpty).toSet();

    final topStr = await NativeBridge.getString('top_scores', defaultValue: '');
    topScores = topStr
        .split(',')
        .where((e) => e.isNotEmpty)
        .map((e) => int.tryParse(e) ?? 0)
        .toList();

    final recStr =
        await NativeBridge.getString('recent_scores', defaultValue: '');
    recentScores = recStr
        .split(',')
        .where((e) => e.isNotEmpty)
        .map((e) => int.tryParse(e) ?? 0)
        .toList();
  }

  Future<void> saveUnlockBadge(String id) async {
    unlockedBadges.add(id);
    await NativeBridge.setString('unlocked_badges', unlockedBadges.join(','));
  }

  Future<void> saveRedeemPromo(String code) async {
    redeemedPromos.add(code);
    await NativeBridge.setString('redeemed_promos', redeemedPromos.join(','));
  }

  Set<int> _parseSet(String raw) {
    return raw
        .split(',')
        .where((e) => e.isNotEmpty)
        .map((e) => int.tryParse(e) ?? 0)
        .toSet()
      ..add(0);
  }

  Set<int> _parseRawSet(String raw) {
    return raw
        .split(',')
        .where((e) => e.isNotEmpty)
        .map((e) => int.tryParse(e))
        .whereType<int>()
        .toSet();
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

  Future<void> saveUnlockNode(int idx) async {
    unlockedNodes.add(idx);
    await NativeBridge.setString('unlocked_nodes', unlockedNodes.join(','));
  }

  Future<void> saveUnlockImpact(int idx) async {
    unlockedImpacts.add(idx);
    await NativeBridge.setString('unlocked_impacts', unlockedImpacts.join(','));
  }

  Future<void> savePolishTheme(int idx) async {
    polishedThemes.add(idx);
    await NativeBridge.setString('polished_themes', polishedThemes.join(','));
  }

  Future<void> savePolishSkin(int idx) async {
    polishedSkins.add(idx);
    await NativeBridge.setString('polished_skins', polishedSkins.join(','));
  }

  Future<void> savePolishTrail(int idx) async {
    polishedTrails.add(idx);
    await NativeBridge.setString('polished_trails', polishedTrails.join(','));
  }

  Future<void> savePolishNode(int idx) async {
    polishedNodes.add(idx);
    await NativeBridge.setString('polished_nodes', polishedNodes.join(','));
  }

  Future<void> savePolishImpact(int idx) async {
    polishedImpacts.add(idx);
    await NativeBridge.setString('polished_impacts', polishedImpacts.join(','));
  }

  Future<void> saveBonusMasteryXp(int xp) async {
    bonusMasteryXp = xp;
    await NativeBridge.setInt('bonus_mastery_xp', bonusMasteryXp);
  }

  Future<void> saveMonumentLevel(int lvl) async {
    monumentLevel = lvl;
    await NativeBridge.setInt('monument_level', monumentLevel);
  }

  Future<void> rerollMission() async {
    missionIndex = (missionIndex + 1) % missionPool.length;
    missionProgress = 0;
    await saveMission();
  }

  Future<void> saveStats() async {
    await NativeBridge.setInt('stat_games', totalGames);
    await NativeBridge.setInt('stat_launches', totalLaunches);
    await NativeBridge.setInt('stat_smashed', totalShieldsSmashed);
    await NativeBridge.setInt('stat_close', totalCloseCalls);
    await NativeBridge.setInt('stat_slingshots', totalSlingshots);
    await NativeBridge.setInt('stat_max_combo', allTimeMaxCombo);
    await NativeBridge.setString('top_scores', topScores.join(','));
    await NativeBridge.setString('recent_scores', recentScores.join(','));
  }

  Future<void> saveMission() async {
    await NativeBridge.setInt('mission_idx', missionIndex);
    await NativeBridge.setInt('mission_prog', missionProgress);
  }

  void recordScore(int score) {
    if (score <= 0) return;
    recentScores.add(score);
    if (recentScores.length > 10) {
      recentScores = recentScores.sublist(recentScores.length - 10);
    }
    topScores.add(score);
    topScores.sort((a, b) => b.compareTo(a));
    if (topScores.length > 5) {
      topScores = topScores.sublist(0, 5);
    }
  }
}
