import 'package:flutter/material.dart';
import 'game_engine.dart';
import 'skins_missions.dart';
import 'themes.dart';

class StatsScreen extends StatelessWidget {
  final GameEngine engine;
  final GameTheme theme;

  const StatsScreen({
    super.key,
    required this.engine,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final t = theme;
    final p = engine.profile;
    final m = p.currentMission;
    final prog = p.missionProgress.clamp(0, m.target);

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
                      // Active Mission section
                      Text(
                        'Aktif Görev',
                        style: TextStyle(
                          color: t.ink.withValues(alpha: 0.5),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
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
                          _metricTile(t, '${engine.sprintBest}', '60sn Rekor'),
                          _metricTile(t, 'x${p.allTimeMaxCombo}', 'En Uzun Kombo'),
                          _metricTile(t, '${p.totalGames}', 'Toplam Oyun'),
                          _metricTile(t, '${p.totalLaunches}', 'Toplam Atış'),
                          _metricTile(t, '${p.totalShieldsSmashed}', 'Kırılan Kalkan'),
                        ],
                      ),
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
