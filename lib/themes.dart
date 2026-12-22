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
    id: 'obsidian_noir',
    name: 'Gece Obsidyen',
    isLight: false,
    bgTop: Color(0xFF121418),
    bgBottom: Color(0xFF1C1F26),
    ink: Color(0xFFF2EFE9),
    surface: Color(0xFF22262E),
    nodeBody: Color(0xFF0E1014),
    accent: Color(0xFFD8B273),
    primary: Color(0xFFFF6242),
    secondary: Color(0xFFE09F5A),
    danger: Color(0xFFFF3B4E),
    gold: Color(0xFFEBC066),
    unlockScore: 2000,
    unlockShards: 100,
  ),
];
