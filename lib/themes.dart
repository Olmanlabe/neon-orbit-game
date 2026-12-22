import 'package:flutter/material.dart';

class GameTheme {
  final String id;
  final String name;
  final bool isLight;
  final Color bgTop;
  final Color bgBottom;
  final Color ink;
  final Color surface;
  final Color nodeBody;
  final Color accent; // Brushed bronze / gold / copper
  final Color primary; // Active orb / energy
  final Color secondary; // Secondary accent
  final Color danger; // Laser hazard & wave
  final Color gold; // Shards & highlights
  final int unlockScore;
  final int unlockShards;

  const GameTheme({
    required this.id,
    required this.name,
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
    required this.unlockScore,
    required this.unlockShards,
  });

  bool isUnlocked(int bestScore, int totalShards) {
    return bestScore >= unlockScore || totalShards >= unlockShards;
  }

  /// Returns either the light or dark tactile edition of this palette for free.
  GameTheme resolved(bool darkMode) {
    if (!darkMode) return this;
    switch (id) {
      case 'porcelain':
        return GameTheme(
          id: id,
          name: name,
          isLight: false,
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
          unlockScore: unlockScore,
          unlockShards: unlockShards,
        );
      case 'jade_marble':
        return GameTheme(
          id: id,
          name: name,
          isLight: false,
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
          unlockScore: unlockScore,
          unlockShards: unlockShards,
        );
      case 'terracotta':
        return GameTheme(
          id: id,
          name: name,
          isLight: false,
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
          unlockScore: unlockScore,
          unlockShards: unlockShards,
        );
      default:
        return GameTheme(
          id: id,
          name: name,
          isLight: false,
          bgTop: const Color(0xFF0F1320),
          bgBottom: const Color(0xFF192036),
          ink: const Color(0xFFEEF2FA),
          surface: const Color(0xFF202942),
          nodeBody: const Color(0xFF0A0D16),
          accent: const Color(0xFFD6B57A),
          primary: const Color(0xFF4F8CFF),
          secondary: const Color(0xFF7FA8FF),
          danger: const Color(0xFFFF4757),
          gold: const Color(0xFFEBC367),
          unlockScore: unlockScore,
          unlockShards: unlockShards,
        );
    }
  }
}

const List<GameTheme> gameThemes = [
  GameTheme(
    id: 'porcelain',
    name: 'Porselen & Obsidyen',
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
    unlockScore: 0,
    unlockShards: 0,
  ),
  GameTheme(
    id: 'jade_marble',
    name: 'Yeşim & Mermer',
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
    unlockScore: 400,
    unlockShards: 20,
  ),
  GameTheme(
    id: 'terracotta',
    name: 'Terrakota & Kum',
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
    unlockScore: 1000,
    unlockShards: 50,
  ),
  GameTheme(
    id: 'sapphire_ivory',
    name: 'Safir & Fildişi',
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
    unlockScore: 2000,
    unlockShards: 100,
  ),
];
