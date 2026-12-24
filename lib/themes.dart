import 'package:flutter/material.dart';

enum ThemeAtmosphere { studio, petals, grid, aurora, royalGold, prism, chronos }

class GameTheme {
  final String id;
  final String name;
  final String subtitle;
  final bool isLight;
  final Color bgTop;
  final Color bgBottom;
  final Color ink;
  final Color surface;
  final Color nodeBody;
  final Color accent;
  final Color primary;
  final Color secondary;
  final Color danger;
  final Color gold;
  final int cost;
  final ThemeAtmosphere atmosphere;
  final String? prestigeQuest;
  final bool isMythic;

  const GameTheme({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.isLight,
    required this.bgTop,
    required this.bgBottom,
    required this.ink,
    required this.surface,
    required this.nodeBody,
    required this.accent,
    required this.primary,
    required this.secondary,
    required this.danger,
    required this.gold,
    required this.cost,
    this.atmosphere = ThemeAtmosphere.studio,
    this.prestigeQuest,
    this.isMythic = false,
  });

  /// Theme-specific audio & music profile (only theme changes audio, never other cosmetics).
  String get audioProfile {
    if (id == 'cosmic_chronos') return 'chronos';
    if (id == 'sovereign_eclipse') return 'eclipse';
    if (id == 'imperial_gold' || id == 'cosmic_prism') return 'royal';
    return 'studio';
  }

  /// Returns either the light or dark tactile edition of this palette for free.
  GameTheme resolved(bool darkMode) {
    if (!darkMode) return this;
    switch (id) {
      case 'porcelain':
        return _dark(
          bgTop: const Color(0xFF13151A),
          bgBottom: const Color(0xFF1E2129),
          ink: const Color(0xFFF3F0EA),
          surface: const Color(0xFF232731),
          nodeBody: const Color(0xFF0E1014),
          accent: const Color(0xFFD9B476),
          primary: const Color(0xFFFF6442),
          secondary: const Color(0xFFE3935B),
          danger: const Color(0xFFFF463B),
          gold: const Color(0xFFEBC066),
        );
      case 'jade_marble':
        return _dark(
          bgTop: const Color(0xFF0E1715),
          bgBottom: const Color(0xFF162521),
          ink: const Color(0xFFEDF5F1),
          surface: const Color(0xFF1C2E29),
          nodeBody: const Color(0xFF0A110F),
          accent: const Color(0xFFD4B97E),
          primary: const Color(0xFF18C991),
          secondary: const Color(0xFF43B3AE),
          danger: const Color(0xFFFF4D5E),
          gold: const Color(0xFFE8C060),
        );
      case 'terracotta':
        return _dark(
          bgTop: const Color(0xFF1A120E),
          bgBottom: const Color(0xFF281B15),
          ink: const Color(0xFFF7ECE3),
          surface: const Color(0xFF30221B),
          nodeBody: const Color(0xFF130D0A),
          accent: const Color(0xFFE59A5E),
          primary: const Color(0xFFFF6D3B),
          secondary: const Color(0xFFDB7456),
          danger: const Color(0xFFFF384C),
          gold: const Color(0xFFF0B74A),
        );
      case 'sapphire_ivory':
        return _dark(
          bgTop: const Color(0xFF0E1424),
          bgBottom: const Color(0xFF19233D),
          ink: const Color(0xFFEEF3FC),
          surface: const Color(0xFF202C4A),
          nodeBody: const Color(0xFF090D18),
          accent: const Color(0xFFD9B87C),
          primary: const Color(0xFF4F8CFF),
          secondary: const Color(0xFF7FA8FF),
          danger: const Color(0xFFFF4757),
          gold: const Color(0xFFEBC367),
        );
      case 'sakura_pearl':
        return _dark(
          bgTop: const Color(0xFF1C1219),
          bgBottom: const Color(0xFF2B1B26),
          ink: const Color(0xFFFDF0F5),
          surface: const Color(0xFF34212E),
          nodeBody: const Color(0xFF140C12),
          accent: const Color(0xFFE8A9B8),
          primary: const Color(0xFFFF6B9E),
          secondary: const Color(0xFFF5A3C7),
          danger: const Color(0xFFFF3B6B),
          gold: const Color(0xFFF2C680),
        );
      case 'amethyst_quartz':
        return _dark(
          bgTop: const Color(0xFF141022),
          bgBottom: const Color(0xFF221A38),
          ink: const Color(0xFFF3EEFF),
          surface: const Color(0xFF2A2145),
          nodeBody: const Color(0xFF0E0B1A),
          accent: const Color(0xFFCBB2FF),
          primary: const Color(0xFFA86BFF),
          secondary: const Color(0xFFD09CFF),
          danger: const Color(0xFFFF477E),
          gold: const Color(0xFFF3CB72),
        );
      case 'crimson_samurai':
        return _dark(
          bgTop: const Color(0xFF160E10),
          bgBottom: const Color(0xFF241418),
          ink: const Color(0xFFF9F1E8),
          surface: const Color(0xFF2D191E),
          nodeBody: const Color(0xFF0D0809),
          accent: const Color(0xFFE5B869),
          primary: const Color(0xFFE63946),
          secondary: const Color(0xFFFF6B57),
          danger: const Color(0xFFFF2442),
          gold: const Color(0xFFF6C667),
        );
      case 'aurora_borealis':
        return _dark(
          bgTop: const Color(0xFF07161B),
          bgBottom: const Color(0xFF0F2733),
          ink: const Color(0xFFE8FCFA),
          surface: const Color(0xFF143240),
          nodeBody: const Color(0xFF050F14),
          accent: const Color(0xFF7BE8D0),
          primary: const Color(0xFF00E5C8),
          secondary: const Color(0xFF64B5F6),
          danger: const Color(0xFFFF4D6D),
          gold: const Color(0xFFFFD875),
        );
      case 'imperial_gold':
        return _dark(
          bgTop: const Color(0xFF14110B),
          bgBottom: const Color(0xFF241D11),
          ink: const Color(0xFFFFF8E6),
          surface: const Color(0xFF2C2416),
          nodeBody: const Color(0xFF0D0B07),
          accent: const Color(0xFFF5C96B),
          primary: const Color(0xFFFFB703),
          secondary: const Color(0xFFFFD670),
          danger: const Color(0xFFFF4444),
          gold: const Color(0xFFFFDC73),
        );
      case 'sovereign_eclipse':
        return _dark(
          bgTop: const Color(0xFF0A0814),
          bgBottom: const Color(0xFF1A122C),
          ink: const Color(0xFFFBF6EA),
          surface: const Color(0xFF19132B),
          nodeBody: const Color(0xFF07050E),
          accent: const Color(0xFFEBC86D),
          primary: const Color(0xFFFFC145),
          secondary: const Color(0xFFC084FC),
          danger: const Color(0xFFFF3B5C),
          gold: const Color(0xFFFFDA6B),
        );
      case 'cosmic_chronos':
        return _dark(
          bgTop: const Color(0xFF050712),
          bgBottom: const Color(0xFF0E1630),
          ink: const Color(0xFFFDFBF4),
          surface: const Color(0xFF111936),
          nodeBody: const Color(0xFF060916),
          accent: const Color(0xFF38BDF8),
          primary: const Color(0xFF00F0FF),
          secondary: const Color(0xFFA855F7),
          danger: const Color(0xFFFF3366),
          gold: const Color(0xFFFFD75E),
        );
      default: // cosmic_prism
        return _dark(
          bgTop: const Color(0xFF0D1021),
          bgBottom: const Color(0xFF1A1533),
          ink: const Color(0xFFF8F9FF),
          surface: const Color(0xFF221D42),
          nodeBody: const Color(0xFF0A0C18),
          accent: const Color(0xFF72EFDD),
          primary: const Color(0xFFFF5EBF),
          secondary: const Color(0xFF64DFDF),
          danger: const Color(0xFFFF3864),
          gold: const Color(0xFFFFE066),
        );
    }
  }

  GameTheme _dark({
    required Color bgTop,
    required Color bgBottom,
    required Color ink,
    required Color surface,
    required Color nodeBody,
    required Color accent,
    required Color primary,
    required Color secondary,
    required Color danger,
    required Color gold,
  }) {
    return GameTheme(
      id: id,
      name: name,
      subtitle: subtitle,
      isLight: false,
      bgTop: bgTop,
      bgBottom: bgBottom,
      ink: ink,
      surface: surface,
      nodeBody: nodeBody,
      accent: accent,
      primary: primary,
      secondary: secondary,
      danger: danger,
      gold: gold,
      cost: cost,
      atmosphere: atmosphere,
      prestigeQuest: prestigeQuest,
      isMythic: isMythic,
    );
  }
}

const List<GameTheme> gameThemes = [
  GameTheme(
    id: 'porcelain',
    name: 'Porselen & Obsidyen',
    subtitle: 'Klasik stüdyo',
    isLight: true,
    bgTop: Color(0xFFF7F5F0),
    bgBottom: Color(0xFFE5E2DA),
    ink: Color(0xFF1D1E22),
    surface: Color(0xFFFDFBF7),
    nodeBody: Color(0xFF1F2126),
    accent: Color(0xFFC59B5F),
    primary: Color(0xFFFF5A36),
    secondary: Color(0xFFD97B48),
    danger: Color(0xFFFF4633),
    gold: Color(0xFFD49B38),
    cost: 0,
    atmosphere: ThemeAtmosphere.studio,
  ),
  GameTheme(
    id: 'jade_marble',
    name: 'Yeşim & Mermer',
    subtitle: 'Zümrüt denge',
    isLight: true,
    bgTop: Color(0xFFF1F5F2),
    bgBottom: Color(0xFFDCE5DF),
    ink: Color(0xFF162420),
    surface: Color(0xFFF8FBF9),
    nodeBody: Color(0xFF1A2C27),
    accent: Color(0xFFC4A76B),
    primary: Color(0xFF0E9F74),
    secondary: Color(0xFF2B7A78),
    danger: Color(0xFFE84855),
    gold: Color(0xFFCFA03F),
    cost: 450,
    atmosphere: ThemeAtmosphere.studio,
  ),
  GameTheme(
    id: 'terracotta',
    name: 'Terrakota & Kum',
    subtitle: 'Çöl güneşi',
    isLight: true,
    bgTop: Color(0xFFF8F0E7),
    bgBottom: Color(0xFFE9D8C5),
    ink: Color(0xFF2B1D16),
    surface: Color(0xFFFCF7F1),
    nodeBody: Color(0xFF2E2019),
    accent: Color(0xFFD68649),
    primary: Color(0xFFE85D2A),
    secondary: Color(0xFFC2593F),
    danger: Color(0xFFD92B3A),
    gold: Color(0xFFD99B26),
    cost: 850,
    atmosphere: ThemeAtmosphere.studio,
  ),
  GameTheme(
    id: 'sapphire_ivory',
    name: 'Safir & Fildişi',
    subtitle: 'Kraliyet mavisi',
    isLight: true,
    bgTop: Color(0xFFF0F3F9),
    bgBottom: Color(0xFFDCE3F0),
    ink: Color(0xFF161D2E),
    surface: Color(0xFFF8FAFE),
    nodeBody: Color(0xFF192238),
    accent: Color(0xFFC8A66B),
    primary: Color(0xFF2D6AE0),
    secondary: Color(0xFF5686E8),
    danger: Color(0xFFE63946),
    gold: Color(0xFFD4A039),
    cost: 1350,
    atmosphere: ThemeAtmosphere.grid,
  ),
  GameTheme(
    id: 'sakura_pearl',
    name: 'Sakura & İnci',
    subtitle: 'Bahar yaprakları',
    isLight: true,
    bgTop: Color(0xFFFBF2F5),
    bgBottom: Color(0xFFF0DDE4),
    ink: Color(0xFF2B1A23),
    surface: Color(0xFFFFF8FA),
    nodeBody: Color(0xFF2E1B26),
    accent: Color(0xFFD4899E),
    primary: Color(0xFFE54D82),
    secondary: Color(0xFFF08CAE),
    danger: Color(0xFFD92652),
    gold: Color(0xFFD9A14A),
    cost: 1950,
    atmosphere: ThemeAtmosphere.petals,
  ),
  GameTheme(
    id: 'amethyst_quartz',
    name: 'Ametist & Kuvars',
    subtitle: 'Kristal mor',
    isLight: true,
    bgTop: Color(0xFFF4F0FA),
    bgBottom: Color(0xFFE3DAF0),
    ink: Color(0xFF1E1630),
    surface: Color(0xFFFAF7FF),
    nodeBody: Color(0xFF221938),
    accent: Color(0xFFA782E8),
    primary: Color(0xFF7B3FE4),
    secondary: Color(0xFFB388FF),
    danger: Color(0xFFE6376A),
    gold: Color(0xFFD6A43E),
    cost: 2700,
    atmosphere: ThemeAtmosphere.grid,
  ),
  GameTheme(
    id: 'crimson_samurai',
    name: 'Kızıl Samuray',
    subtitle: 'Lake & katana altını',
    isLight: true,
    bgTop: Color(0xFFF6EFE6),
    bgBottom: Color(0xFFE4D6C5),
    ink: Color(0xFF1C1314),
    surface: Color(0xFFFDF8F2),
    nodeBody: Color(0xFF1A1113),
    accent: Color(0xFFD4A24E),
    primary: Color(0xFFC92A37),
    secondary: Color(0xFFE05246),
    danger: Color(0xFFD91E36),
    gold: Color(0xFFDBA43B),
    cost: 3600,
    atmosphere: ThemeAtmosphere.petals,
  ),
  GameTheme(
    id: 'aurora_borealis',
    name: 'Kutup Işıkları',
    subtitle: 'Aurora parıltısı',
    isLight: true,
    bgTop: Color(0xFFECF8F7),
    bgBottom: Color(0xFFD0EAEB),
    ink: Color(0xFF0E242B),
    surface: Color(0xFFF5FDFC),
    nodeBody: Color(0xFF0F262E),
    accent: Color(0xFF2EBFA5),
    primary: Color(0xFF00A896),
    secondary: Color(0xFF2E86DE),
    danger: Color(0xFFE8415E),
    gold: Color(0xFFD9A638),
    cost: 4800,
    atmosphere: ThemeAtmosphere.aurora,
  ),
  GameTheme(
    id: 'imperial_gold',
    name: 'İmparatorluk Altını',
    subtitle: '24K altın tozu',
    isLight: true,
    bgTop: Color(0xFFFAF5E8),
    bgBottom: Color(0xFFECE0C3),
    ink: Color(0xFF221B0D),
    surface: Color(0xFFFFFBF0),
    nodeBody: Color(0xFF1B160C),
    accent: Color(0xFFD49E2A),
    primary: Color(0xFFC88A04),
    secondary: Color(0xFFE5B54F),
    danger: Color(0xFFD63232),
    gold: Color(0xFFE0A81E),
    cost: 6400,
    atmosphere: ThemeAtmosphere.royalGold,
  ),
  GameTheme(
    id: 'cosmic_prism',
    name: 'Kozmik Prizma',
    subtitle: 'Efsanevi spektrum',
    isLight: true,
    bgTop: Color(0xFFF3F2FA),
    bgBottom: Color(0xFFE0DDF4),
    ink: Color(0xFF17162B),
    surface: Color(0xFFFAF9FF),
    nodeBody: Color(0xFF161529),
    accent: Color(0xFF00B4D8),
    primary: Color(0xFFE03E9E),
    secondary: Color(0xFF6930C3),
    danger: Color(0xFFFF2E63),
    gold: Color(0xFFE5AE2B),
    cost: 8500,
    atmosphere: ThemeAtmosphere.prism,
  ),
  GameTheme(
    id: 'sovereign_eclipse',
    name: 'Yıldız İmparatoru',
    subtitle: 'Prestij · Altın & ametist',
    isLight: true,
    bgTop: Color(0xFFFAF6EE),
    bgBottom: Color(0xFFE7DFEE),
    ink: Color(0xFF1A1328),
    surface: Color(0xFFFFFCF6),
    nodeBody: Color(0xFF130D20),
    accent: Color(0xFFD9A436),
    primary: Color(0xFF8B3DFF),
    secondary: Color(0xFFD9A436),
    danger: Color(0xFFE62E52),
    gold: Color(0xFFE5AE24),
    cost: 0,
    atmosphere: ThemeAtmosphere.royalGold,
    prestigeQuest: '20.000 Puan',
  ),
  GameTheme(
    id: 'cosmic_chronos',
    name: 'Kozmik Kronos',
    subtitle: 'Mitik · Dönen gök haritası',
    isLight: true,
    bgTop: Color(0xFFF5F8FF),
    bgBottom: Color(0xFFDFE8FA),
    ink: Color(0xFF0D142B),
    surface: Color(0xFFFBFCFF),
    nodeBody: Color(0xFF0B1124),
    accent: Color(0xFF0EA5E9),
    primary: Color(0xFF0284C7),
    secondary: Color(0xFF7C3AED),
    danger: Color(0xFFE11D48),
    gold: Color(0xFFD99B16),
    cost: 20000,
    atmosphere: ThemeAtmosphere.chronos,
    isMythic: true,
  ),
];
