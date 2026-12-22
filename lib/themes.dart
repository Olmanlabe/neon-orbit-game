import 'package:flutter/material.dart';

class GameTheme {
  final String id;
  final String name;
  final Color bgTop;
  final Color bgBottom;
  final Color primary;
  final Color secondary;
  final Color danger;
  final Color gold;
  final int unlockScore;
  final int unlockShards;

  const GameTheme({
    required this.id,
    required this.name,
    required this.bgTop,
    required this.bgBottom,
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
    id: 'cyber',
    name: 'Siber Mavi',
    bgTop: Color(0xFF060914),
    bgBottom: Color(0xFF0D1326),
    primary: Color(0xFF00F5FF),
    secondary: Color(0xFFFF2A85),
    danger: Color(0xFFFF3355),
    gold: Color(0xFFFFD166),
    unlockScore: 0,
    unlockShards: 0,
  ),
  GameTheme(
    id: 'solar',
    name: 'Güneş Patlaması',
    bgTop: Color(0xFF120706),
    bgBottom: Color(0xFF210E0A),
    primary: Color(0xFFFFB703),
    secondary: Color(0xFFFB5607),
    danger: Color(0xFFFF0054),
    gold: Color(0xFFFFF3B0),
    unlockScore: 400,
    unlockShards: 20,
  ),
  GameTheme(
    id: 'synth',
    name: 'Synthwave Mor',
    bgTop: Color(0xFF0C0518),
    bgBottom: Color(0xFF190A2E),
    primary: Color(0xFFE040FB),
    secondary: Color(0xFF38BDF8),
    danger: Color(0xFFFF2A6D),
    gold: Color(0xFFFDE047),
    unlockScore: 1000,
    unlockShards: 50,
  ),
  GameTheme(
    id: 'matrix',
    name: 'Zümrüt Akış',
    bgTop: Color(0xFF04100A),
    bgBottom: Color(0xFF092115),
    primary: Color(0xFF10B981),
    secondary: Color(0xFFA3E635),
    danger: Color(0xFFFF3B30),
    gold: Color(0xFFFACC15),
    unlockScore: 2000,
    unlockShards: 100,
  ),
];
