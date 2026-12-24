import 'dart:math';
import 'package:flutter/material.dart';
import 'game_engine.dart';
import 'skins_missions.dart';
import 'themes.dart';

class StatsScreen extends StatefulWidget {
  final GameEngine engine;
  final GameTheme theme;

  const StatsScreen({
    super.key,
    required this.engine,
    required this.theme,
  });

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  GameEngine get engine => widget.engine;
  GameTheme get theme => widget.theme;

  @override
  Widget build(BuildContext context) {
    final t = theme;
    final p = engine.profile;
    final m = p.currentMission;
    final prog = p.missionProgress.clamp(0, m.target);
    final totalXp = engine.masteryXp;
    final cycleXp = engine.cycleMasteryXp;
    final ascLevel = engine.ascensionLevel;
    final nextAscRoman = romanNumeral(ascLevel + 1);
    final currentRank = engine.currentCosmicRank;
    final nextRank = engine.nextCosmicRank;
    final int nextTargetXp = nextRank?.minXp ?? kAscensionCycleXp;
    final double rankProgress = ((cycleXp - currentRank.minXp) /
            (nextTargetXp - currentRank.minXp))
        .clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: t.bgTop,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [t.bgTop, t.bgBottom],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 20, 8),
                child: Row(
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.of(context).pop(),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: t.ink,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'İstatistikler',
                      style: TextStyle(
                        color: t.ink,
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 5),
                      decoration: BoxDecoration(
                        color: t.surface.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: t.gold.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        '${engine.totalShards} ♦',
                        style: TextStyle(
                          color: t.gold,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(
                height: 1,
                thickness: 1,
                color: t.ink.withValues(alpha: 0.08),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Cosmic Rank & Ascension Hero Card
                      Row(
                        children: [
                          Text(
                            'Kozmik Rütbe',
                            style: TextStyle(
                              color: t.ink.withValues(alpha: 0.5),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (ascLevel > 0) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: t.gold.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: t.gold.withValues(alpha: 0.50),
                                  width: 0.9,
                                ),
                              ),
                              child: Text(
                                '✦ YÜKSELİŞ ${romanNumeral(ascLevel)}',
                                style: TextStyle(
                                  color: t.gold,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: t.surface.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Color(currentRank.accentHex)
                                .withValues(alpha: 0.42),
                            width: 1.2,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Color(currentRank.accentHex)
                                        .withValues(alpha: 0.16),
                                    border: Border.all(
                                      color: Color(currentRank.accentHex)
                                          .withValues(alpha: 0.70),
                                      width: 1.5,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    '${currentRank.tier}',
                                    style: TextStyle(
                                      color: Color(currentRank.accentHex),
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        currentRank.title,
                                        style: TextStyle(
                                          color: t.ink,
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        currentRank.subtitle,
                                        style: TextStyle(
                                          color: t.ink.withValues(alpha: 0.58),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: Color(currentRank.accentHex)
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '$totalXp XP',
                                    style: TextStyle(
                                      color: Color(currentRank.accentHex),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: rankProgress,
                                minHeight: 6,
                                backgroundColor: t.ink.withValues(alpha: 0.08),
                                valueColor: AlwaysStoppedAnimation(
                                  nextRank == null
                                      ? t.gold
                                      : Color(currentRank.accentHex),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Text(
                                  nextRank == null
                                      ? 'Sonraki: ✦ Yükseliş $nextAscRoman'
                                      : 'Sonraki: ${nextRank.title}',
                                  style: TextStyle(
                                    color: t.ink.withValues(alpha: 0.62),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '${nextTargetXp - cycleXp} XP kaldı',
                                  style: TextStyle(
                                    color: nextRank == null
                                        ? t.gold
                                        : Color(currentRank.accentHex),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      // All 8 Cosmic Ranks Ladder + Ascension Cycle Milestone
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: t.surface.withValues(alpha: 0.62),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: t.ink.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  Text(
                                    'Tüm Rütbeler (${cosmicRanks.length} Kademe)',
                                    style: TextStyle(
                                      color: t.ink.withValues(alpha: 0.55),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    'Skor · Kombo · Sapan · Rozet XP',
                                    style: TextStyle(
                                      color: t.ink.withValues(alpha: 0.38),
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            for (int i = 0; i < cosmicRanks.length; i++) ...[
                              Builder(builder: (_) {
                                final r = cosmicRanks[i];
                                final isCurrent = r.tier == currentRank.tier;
                                final isUnlocked = cycleXp >= r.minXp;
                                final rc = Color(r.accentHex);
                                return Container(
                                  margin: const EdgeInsets.symmetric(vertical: 3),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 7),
                                  decoration: BoxDecoration(
                                    color: isCurrent
                                        ? rc.withValues(alpha: 0.13)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                    border: isCurrent
                                        ? Border.all(
                                            color: rc.withValues(alpha: 0.45),
                                            width: 1.0,
                                          )
                                        : null,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 24,
                                        height: 24,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: isUnlocked
                                              ? rc.withValues(alpha: 0.22)
                                              : t.ink.withValues(alpha: 0.06),
                                          border: Border.all(
                                            color: isUnlocked
                                                ? rc.withValues(alpha: 0.72)
                                                : t.ink.withValues(alpha: 0.16),
                                          ),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          '${r.tier}',
                                          style: TextStyle(
                                            color: isUnlocked
                                                ? rc
                                                : t.ink.withValues(alpha: 0.36),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          r.title,
                                          style: TextStyle(
                                            color: isUnlocked
                                                ? t.ink
                                                : t.ink.withValues(alpha: 0.42),
                                            fontSize: 13,
                                            fontWeight: isCurrent
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                      if (isCurrent)
                                        Container(
                                          margin:
                                              const EdgeInsets.only(right: 8),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: rc.withValues(alpha: 0.20),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            'SEN',
                                            style: TextStyle(
                                              color: rc,
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.8,
                                            ),
                                          ),
                                        ),
                                      Text(
                                        '${r.minXp} XP',
                                        style: TextStyle(
                                          color: isUnlocked
                                              ? t.ink.withValues(alpha: 0.65)
                                              : t.ink.withValues(alpha: 0.34),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: t.gold.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: t.gold.withValues(alpha: 0.28),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.auto_awesome_rounded,
                                    size: 16,
                                    color: t.gold,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Yükseliş $nextAscRoman — 150.000 XP tamamlanınca kademe sıfırlanır ve Yükseliş artar',
                                      style: TextStyle(
                                        color: t.ink.withValues(alpha: 0.72),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      // Cosmic Altar (♦ -> Yükseliş XP)
                      Text(
                        'Kozmik Sunak (Yükseliş XP)',
                        style: TextStyle(
                          color: t.ink.withValues(alpha: 0.5),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: t.surface.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: t.ink.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Artan ♦ birikimini kalıcı Yükseliş XP’sine dönüştür.',
                              style: TextStyle(
                                color: t.ink.withValues(alpha: 0.62),
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _altarButton(
                                    t: t,
                                    cost: kAltarSmallCost,
                                    xpGain: kAltarSmallXp,
                                    onTap: () async {
                                      final ok = await engine.offerAltarXp(
                                          kAltarSmallCost, kAltarSmallXp);
                                      if (ok && mounted) setState(() {});
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _altarButton(
                                    t: t,
                                    cost: kAltarLargeCost,
                                    xpGain: kAltarLargeXp,
                                    highlight: true,
                                    onTap: () async {
                                      final ok = await engine.offerAltarXp(
                                          kAltarLargeCost, kAltarLargeXp);
                                      if (ok && mounted) setState(() {});
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      // Infinite Prestige Orbelis Monument
                      Text(
                        'Orbelis Anıtı (Sonsuz Prestij)',
                        style: TextStyle(
                          color: t.ink.withValues(alpha: 0.5),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Builder(builder: (_) {
                        final lvl = p.monumentLevel;
                        final nextCost = monumentUpgradeCost(lvl);
                        final canUp =
                            engine.devMode || engine.totalShards >= nextCost;
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: t.surface.withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: t.gold.withValues(
                                  alpha: lvl > 0 ? 0.42 : 0.16),
                            ),
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 64,
                                height: 64,
                                child: CustomPaint(
                                  painter: _MonumentEmblemPainter(
                                    level: lvl,
                                    theme: t,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      lvl == 0
                                          ? 'Anıt İnşa Edilmedi'
                                          : '◈ Orbelis Anıtı · Sv. $lvl',
                                      style: TextStyle(
                                        color: t.ink,
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'Her seviyede anıtın halkaları büyür ve Skor Kartında görünür.',
                                      style: TextStyle(
                                        color: t.ink.withValues(alpha: 0.54),
                                        fontSize: 11.2,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () async {
                                        final ok =
                                            await engine.upgradeMonument();
                                        if (ok && mounted) setState(() {});
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 7),
                                        decoration: BoxDecoration(
                                          color: canUp
                                              ? t.gold.withValues(alpha: 0.18)
                                              : t.ink.withValues(alpha: 0.06),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                            color: canUp
                                                ? t.gold.withValues(alpha: 0.65)
                                                : t.ink.withValues(alpha: 0.14),
                                          ),
                                        ),
                                        child: Text(
                                          lvl == 0
                                              ? 'İnşa Et · $nextCost ♦'
                                              : 'Sv. ${lvl + 1} Yükselt · $nextCost ♦',
                                          style: TextStyle(
                                            color: canUp
                                                ? t.gold
                                                : t.ink.withValues(alpha: 0.36),
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 24),
                      // Active Mission section with 100-shard Reroll button
                      Row(
                        children: [
                          Text(
                            'Aktif Görev',
                            style: TextStyle(
                              color: t.ink.withValues(alpha: 0.5),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () async {
                              final ok = await engine.rerollActiveMission();
                              if (ok && mounted) setState(() {});
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 3.5),
                              decoration: BoxDecoration(
                                color: (engine.devMode ||
                                        engine.totalShards >=
                                            kMissionRerollCost)
                                    ? t.surface.withValues(alpha: 0.85)
                                    : t.ink.withValues(alpha: 0.04),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: (engine.devMode ||
                                          engine.totalShards >=
                                              kMissionRerollCost)
                                      ? t.gold.withValues(alpha: 0.45)
                                      : t.ink.withValues(alpha: 0.10),
                                ),
                              ),
                              child: Text(
                                '↻ Yenile ($kMissionRerollCost ♦)',
                                style: TextStyle(
                                  color: (engine.devMode ||
                                          engine.totalShards >=
                                              kMissionRerollCost)
                                      ? t.gold
                                      : t.ink.withValues(alpha: 0.34),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: t.surface.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: t.ink.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    m.title,
                                    style: TextStyle(
                                      color: t.ink,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  '+${m.rewardShards} ♦',
                                  style: TextStyle(
                                    color: t.gold,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(3),
                                    child: LinearProgressIndicator(
                                      value: (prog / m.target).clamp(0.0, 1.0),
                                      minHeight: 5,
                                      backgroundColor:
                                          t.ink.withValues(alpha: 0.08),
                                      valueColor:
                                          AlwaysStoppedAnimation(t.primary),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '$prog / ${m.target}',
                                  style: TextStyle(
                                    color: t.ink.withValues(alpha: 0.6),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      // 2x3 Editorial Metric Grid
                      Text(
                        'Kariyer Özeti',
                        style: TextStyle(
                          color: t.ink.withValues(alpha: 0.5),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.9,
                        children: [
                          _metricTile(t, '${engine.bestScore}', 'Klasik Rekor'),
                          _metricTile(t, '${engine.hardcoreBest}', 'Usta Rekor'),
                          _metricTile(t, '${engine.sprintBest}', '60sn Rekor'),
                          _metricTile(t, 'x${p.allTimeMaxCombo}', 'En Uzun Kombo'),
                          _metricTile(t, '${p.totalGames}', 'Toplam Oyun'),
                          _metricTile(t, '${p.totalSlingshots}', 'Yerçekimi Sapanı'),
                          _metricTile(t, '${p.totalLaunches}', 'Toplam Atış'),
                          _metricTile(t, '${p.totalShieldsSmashed}', 'Kırılan Kalkan'),
                        ],
                      ),
                      if (p.recentScores.length >= 2) ...[
                        const SizedBox(height: 26),
                        Row(
                          children: [
                            Text(
                              'Son ${p.recentScores.length} Oyun',
                              style: TextStyle(
                                color: t.ink.withValues(alpha: 0.5),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              'Ort. ${(p.recentScores.reduce((a, b) => a + b) / p.recentScores.length).round()}',
                              style: TextStyle(
                                color: t.gold,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          height: 132,
                          padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
                          decoration: BoxDecoration(
                            color: t.surface.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: t.ink.withValues(alpha: 0.08),
                            ),
                          ),
                          child: CustomPaint(
                            painter: _RecentScoresSparklinePainter(
                              scores: p.recentScores,
                              theme: t,
                            ),
                            size: Size.infinite,
                          ),
                        ),
                      ],
                      const SizedBox(height: 26),
                      Text(
                        'En Yüksek 5 Skor',
                        style: TextStyle(
                          color: t.ink.withValues(alpha: 0.5),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        decoration: BoxDecoration(
                          color: t.surface.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: t.ink.withValues(alpha: 0.08),
                          ),
                        ),
                        child: p.topScores.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(20),
                                child: Text(
                                  'Henüz kayıtlı tur yok.',
                                  style: TextStyle(
                                    color: t.ink.withValues(alpha: 0.5),
                                    fontSize: 13.5,
                                  ),
                                ),
                              )
                            : Column(
                                children: List.generate(p.topScores.length, (i) {
                                  return Column(
                                    children: [
                                      if (i > 0)
                                        Divider(
                                          height: 1,
                                          indent: 16,
                                          endIndent: 16,
                                          color: t.ink.withValues(alpha: 0.07),
                                        ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 13,
                                        ),
                                        child: Row(
                                          children: [
                                            SizedBox(
                                              width: 28,
                                              child: Text(
                                                '${i + 1}',
                                                style: TextStyle(
                                                  color: i == 0
                                                      ? t.gold
                                                      : t.ink.withValues(
                                                          alpha: 0.45),
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '${p.topScores[i]}',
                                              style: TextStyle(
                                                color: t.ink,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              'puan',
                                              style: TextStyle(
                                                color: t.ink
                                                    .withValues(alpha: 0.45),
                                                fontSize: 12.5,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  );
                                }),
                              ),
                      ),
                      const SizedBox(height: 26),
                      Row(
                        children: [
                          Text(
                            'Ustalık Rozetleri',
                            style: TextStyle(
                              color: t.ink.withValues(alpha: 0.5),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${p.unlockedBadges.length} / ${masteryBadges.length}',
                            style: TextStyle(
                              color: t.gold,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.48,
                        ),
                        itemCount: masteryBadges.length,
                        itemBuilder: (_, idx) {
                          final b = masteryBadges[idx];
                          final unlocked = p.unlockedBadges.contains(b.id);
                          return _badgeTile(t, b, unlocked);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badgeTile(GameTheme t, MasteryBadge b, bool unlocked) {
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 12, 13, 11),
      decoration: BoxDecoration(
        color: t.surface.withValues(alpha: unlocked ? 0.96 : 0.62),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: unlocked
              ? t.gold.withValues(alpha: 0.55)
              : t.ink.withValues(alpha: 0.07),
          width: unlocked ? 1.2 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                unlocked
                    ? Icons.workspace_premium_rounded
                    : Icons.lock_outline_rounded,
                size: 17,
                color: unlocked
                    ? t.gold
                    : t.ink.withValues(alpha: 0.32),
              ),
              const Spacer(),
              Text(
                unlocked ? 'Açıldı' : '+${b.rewardShards} ♦',
                style: TextStyle(
                  color: unlocked
                      ? t.gold
                      : t.ink.withValues(alpha: 0.42),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                b.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: unlocked ? t.ink : t.ink.withValues(alpha: 0.65),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                b.desc,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: t.ink.withValues(alpha: 0.46),
                  fontSize: 10.5,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _altarButton({
    required GameTheme t,
    required int cost,
    required int xpGain,
    required VoidCallback onTap,
    bool highlight = false,
  }) {
    final canAfford = engine.devMode || engine.totalShards >= cost;
    final accent = highlight ? t.gold : t.primary;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: canAfford
              ? accent.withValues(alpha: highlight ? 0.16 : 0.12)
              : t.ink.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: canAfford
                ? accent.withValues(alpha: 0.55)
                : t.ink.withValues(alpha: 0.10),
          ),
        ),
        child: Column(
          children: [
            Text(
              '+$xpGain XP',
              style: TextStyle(
                color: canAfford ? t.ink : t.ink.withValues(alpha: 0.36),
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '$cost ♦',
              style: TextStyle(
                color: canAfford ? accent : t.ink.withValues(alpha: 0.32),
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricTile(GameTheme t, String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: t.surface.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: t.ink.withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: TextStyle(
              color: t.ink,
              fontSize: 22,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: t.ink.withValues(alpha: 0.5),
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentScoresSparklinePainter extends CustomPainter {
  final List<int> scores;
  final GameTheme theme;

  _RecentScoresSparklinePainter({
    required this.scores,
    required this.theme,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (scores.length < 2) return;
    final maxVal = scores.reduce((a, b) => a > b ? a : b);
    final minVal = scores.reduce((a, b) => a < b ? a : b);
    final range = (maxVal - minVal) > 0 ? (maxVal - minVal).toDouble() : 1.0;

    const topPad = 14.0;
    const bottomPad = 14.0;
    final chartH = (size.height - topPad - bottomPad).clamp(20.0, size.height);
    final stepX = size.width / (scores.length - 1);

    // Subtle horizontal baseline & midline guides
    final guidePaint = Paint()
      ..color = theme.ink.withValues(alpha: 0.08)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(0, topPad + chartH),
      Offset(size.width, topPad + chartH),
      guidePaint,
    );
    canvas.drawLine(
      Offset(0, topPad + chartH * 0.5),
      Offset(size.width, topPad + chartH * 0.5),
      guidePaint,
    );

    final pts = <Offset>[];
    int peakIdx = 0;
    for (int i = 0; i < scores.length; i++) {
      if (scores[i] >= scores[peakIdx]) peakIdx = i;
      final norm = (scores[i] - minVal) / range;
      final x = i * stepX;
      final y = topPad + chartH * (1.0 - norm);
      pts.add(Offset(x, y));
    }

    // Soft area fill under curve
    final fillPath = Path()..moveTo(pts.first.dx, topPad + chartH);
    for (final pt in pts) {
      fillPath.lineTo(pt.dx, pt.dy);
    }
    fillPath
      ..lineTo(pts.last.dx, topPad + chartH)
      ..close();
    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            theme.primary.withValues(alpha: 0.24),
            theme.primary.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, topPad, size.width, chartH)),
    );

    // Crisp sparkline stroke
    final linePath = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (int i = 1; i < pts.length; i++) {
      linePath.lineTo(pts[i].dx, pts[i].dy);
    }
    canvas.drawPath(
      linePath,
      Paint()
        ..color = theme.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Data point dots with peak highlighted in gold
    for (int i = 0; i < pts.length; i++) {
      final isPeak = i == peakIdx;
      if (isPeak) {
        canvas.drawCircle(
          pts[i],
          7.0,
          Paint()..color = theme.gold.withValues(alpha: 0.24),
        );
      }
      canvas.drawCircle(
        pts[i],
        isPeak ? 4.0 : 2.8,
        Paint()..color = isPeak ? theme.gold : theme.ink,
      );
    }

    // Peak score label near the highest point
    final tp = TextPainter(
      text: TextSpan(
        text: '$maxVal',
        style: TextStyle(
          color: theme.gold,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final lx = (pts[peakIdx].dx - tp.width / 2).clamp(0.0, size.width - tp.width);
    tp.paint(canvas, Offset(lx, (pts[peakIdx].dy - 17).clamp(0.0, size.height)));
  }

  @override
  bool shouldRepaint(covariant _RecentScoresSparklinePainter oldDelegate) =>
      oldDelegate.scores != scores || oldDelegate.theme != theme;
}

class _MonumentEmblemPainter extends CustomPainter {
  final int level;
  final GameTheme theme;

  _MonumentEmblemPainter({required this.level, required this.theme});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final maxR = min(size.width, size.height) * 0.46;

    // Subtle radial backdrop aura
    canvas.drawCircle(
      c,
      maxR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            theme.gold.withValues(alpha: level > 0 ? 0.24 : 0.08),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: c, radius: maxR)),
    );

    // Base architectural ring
    canvas.drawCircle(
      c,
      maxR * 0.88,
      Paint()
        ..color = (level > 0 ? theme.gold : theme.ink)
            .withValues(alpha: level > 0 ? 0.42 : 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    if (level <= 0) {
      // Unbuilt blueprint diamond
      final path = Path()
        ..moveTo(c.dx, c.dy - maxR * 0.42)
        ..lineTo(c.dx + maxR * 0.42, c.dy)
        ..lineTo(c.dx, c.dy + maxR * 0.42)
        ..lineTo(c.dx - maxR * 0.42, c.dy)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..color = theme.ink.withValues(alpha: 0.26)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      return;
    }

    // Evolving concentric orbital rings (1 to 4 rings based on level)
    final ringCount = min(4, 1 + (level ~/ 2));
    for (int i = 0; i < ringCount; i++) {
      final r = maxR * (0.34 + i * 0.16);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = (i.isEven ? theme.gold : theme.primary)
              .withValues(alpha: 0.52 - i * 0.06)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.25,
      );
    }

    // Evolving celestial star/polygon rays (4 -> 6 -> 8 -> 12 points)
    final points = level >= 10 ? 12 : (level >= 6 ? 8 : (level >= 3 ? 6 : 4));
    final starPath = Path();
    for (int i = 0; i < points * 2; i++) {
      final rad = i.isEven ? maxR * 0.72 : maxR * 0.28;
      final a = -pi / 2 + i * (pi / points);
      final px = c.dx + cos(a) * rad;
      final py = c.dy + sin(a) * rad;
      if (i == 0) {
        starPath.moveTo(px, py);
      } else {
        starPath.lineTo(px, py);
      }
    }
    starPath.close();
    canvas.drawPath(
      starPath,
      Paint()..color = theme.gold.withValues(alpha: 0.28),
    );
    canvas.drawPath(
      starPath,
      Paint()
        ..color = theme.gold.withValues(alpha: 0.88)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );

    // Radiant core jewel
    canvas.drawCircle(
      c,
      maxR * 0.17,
      Paint()..color = const Color(0xFFFFF3B0),
    );
  }

  @override
  bool shouldRepaint(covariant _MonumentEmblemPainter oldDelegate) =>
      oldDelegate.level != level || oldDelegate.theme != theme;
}
