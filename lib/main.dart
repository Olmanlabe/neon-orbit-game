import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'game_engine.dart';
import 'game_painter.dart';
import 'native_bridge.dart';
import 'skins_missions.dart';
import 'themes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  await NativeBridge.init();
  runApp(const NeonOrbitApp());
}

class NeonOrbitApp extends StatelessWidget {
  const NeonOrbitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Neon Orbit',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF060914),
      ),
      home: const GameScreen(),
    );
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final GameEngine _engine;
  late final Ticker _ticker;
  Duration? _lastElapsed;
  int _selectedThemeIdx = 0;
  bool _muted = false;

  GameTheme get _theme => gameThemes[_selectedThemeIdx];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _engine = GameEngine();
    _engine.onStateChanged = () {
      if (mounted) setState(() {});
    };
    _loadPrefs();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      NativeBridge.stopMusic();
    } else if (_engine.state == GameState.playing && !_muted) {
      NativeBridge.startMusic();
    }
  }

  Future<void> _loadPrefs() async {
    final best = await NativeBridge.getInt('best_score');
    final bestH = await NativeBridge.getInt('best_height');
    final shards = await NativeBridge.getInt('total_shards');
    final themeIdx = await NativeBridge.getInt('theme_idx');
    final muted = await NativeBridge.getBool('muted');
    await _engine.profile.load();
    if (!mounted) return;
    setState(() {
      _engine.bestScore = best;
      _engine.bestHeight = bestH.toDouble();
      _engine.totalShards = shards;
      _selectedThemeIdx = themeIdx.clamp(0, gameThemes.length - 1);
      _muted = muted;
      NativeBridge.muted = muted;
    });
  }

  void _onTick(Duration elapsed) {
    final prev = _lastElapsed;
    _lastElapsed = elapsed;
    if (prev == null) return;
    final dt = (elapsed - prev).inMicroseconds / 1000000.0;
    _engine.update(dt, _theme);
    if (mounted) {
      setState(() {});
    }
  }

  void _toggleMute() {
    setState(() {
      _muted = !_muted;
      NativeBridge.muted = _muted;
      NativeBridge.setBool('muted', _muted);
      if (_muted) {
        NativeBridge.stopMusic();
      } else {
        NativeBridge.playSound('shard');
        if (_engine.state == GameState.playing) {
          NativeBridge.startMusic();
        }
      }
    });
  }

  void _selectTheme(int idx) {
    final t = gameThemes[idx];
    if (!t.isUnlocked(_engine.bestScore, _engine.totalShards)) {
      NativeBridge.hapticLight();
      return;
    }
    setState(() {
      _selectedThemeIdx = idx;
      NativeBridge.setInt('theme_idx', idx);
      NativeBridge.playSound('unlock');
      NativeBridge.hapticLight();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    NativeBridge.stopMusic();
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _engine.tap(_theme),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: GamePainter(engine: _engine, theme: _theme),
              size: Size.infinite,
            ),
            SafeArea(
              child: Column(
                children: [
                  _buildTopHud(),
                  if (_engine.state == GameState.playing) _buildActivePowerUps(),
                  Expanded(
                    child: _engine.state == GameState.menu
                        ? _buildMenuOverlay()
                        : (_engine.state == GameState.gameOver
                            ? _buildGameOverOverlay()
                            : const SizedBox.shrink()),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivePowerUps() {
    final badges = <Widget>[];
    if (_engine.hasShield) {
      badges.add(_powerBadge('KALKAN', _theme.primary));
    }
    if (_engine.magnetTimeLeft > 0) {
      badges.add(_powerBadge(
          'MIKNATIS ${_engine.magnetTimeLeft.ceil()}s', _theme.gold));
    }
    if (_engine.slowMoTimeLeft > 0) {
      badges.add(_powerBadge(
          'AĞIR ÇEKİM ${_engine.slowMoTimeLeft.ceil()}s', _theme.secondary));
    }
    if (badges.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 8,
        alignment: WrapAlignment.center,
        children: badges,
      ),
    );
  }

  Widget _powerBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.7)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildTopHud() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'EN İYİ: ${_engine.bestScore}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.diamond, color: _theme.gold, size: 15),
                    const SizedBox(width: 4),
                    Text(
                      '${_engine.totalShards}',
                      style: TextStyle(
                        color: _theme.gold,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_engine.state != GameState.menu)
            Column(
              children: [
                Text(
                  '${_engine.score}',
                  style: TextStyle(
                    color: _engine.isFever ? _theme.gold : Colors.white,
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    height: 1.0,
                    shadows: [
                      Shadow(
                        color: (_engine.isFever ? _theme.gold : _theme.primary)
                            .withValues(alpha: 0.75),
                        blurRadius: 16,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: 112,
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: _engine.isFever
                              ? (_engine.feverTimeLeft / 5.5).clamp(0.0, 1.0)
                              : _engine.feverMeter,
                          minHeight: 6,
                          backgroundColor: Colors.white.withValues(alpha: 0.14),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _engine.isFever ? _theme.gold : _theme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _engine.isFever
                            ? 'AŞIRI YÜK 2x'
                            : (_engine.combo > 1
                                ? 'KOMBO x${_engine.combo}'
                                : 'ENERJİ'),
                        style: TextStyle(
                          color: _engine.isFever
                              ? _theme.gold
                              : Colors.white.withValues(alpha: 0.65),
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            )
          else
            const Spacer(),
          Expanded(
            child: Align(
              alignment: Alignment.topRight,
              child: GestureDetector(
                onTap: _toggleMute,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Icon(
                    _muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                    color: Colors.white.withValues(alpha: 0.85),
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuOverlay() {
    final m = _engine.profile.currentMission;
    final prog = _engine.profile.missionProgress.clamp(0, m.target);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
      child: Column(
        children: [
          const SizedBox(height: 14),
          Text(
            'NEON ORBIT',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 40,
              fontWeight: FontWeight.w900,
              letterSpacing: 3.0,
              shadows: [
                Shadow(color: _theme.primary, blurRadius: 24),
                Shadow(color: _theme.secondary, blurRadius: 40),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'TEK DOKUNUŞLA YÜKSEL',
            style: TextStyle(
              color: _theme.primary,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 3.2,
            ),
          ),
          const SizedBox(height: 14),
          // Active Mission Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.48),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _theme.gold.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                Icon(Icons.bolt_rounded, color: _theme.gold, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'GÖREV: ${m.title}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (prog / m.target).clamp(0.0, 1.0),
                          minHeight: 4,
                          backgroundColor: Colors.white12,
                          valueColor: AlwaysStoppedAnimation(_theme.gold),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '$prog/${m.target}\n+${m.rewardShards}♦',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: _theme.gold,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          // Play button
          GestureDetector(
            onTap: () => _engine.startGame(),
            child: Container(
              width: 210,
              height: 56,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [_theme.primary, _theme.secondary],
                ),
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: _theme.primary.withValues(alpha: 0.55),
                    blurRadius: 20,
                    spreadRadius: 1,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: const Text(
                'OYNA',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Shop & Stats buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _menuPillButton(
                Icons.auto_awesome_rounded,
                'MAĞAZA',
                _theme.primary,
                _openShopSheet,
              ),
              const SizedBox(width: 12),
              _menuPillButton(
                Icons.leaderboard_rounded,
                'İSTATİSTİK',
                _theme.gold,
                _openStatsSheet,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'TEMALAR',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 2.0,
            ),
          ),
          const SizedBox(height: 8),
          _buildThemeSelector(),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget _menuPillButton(
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.55)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeSelector() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(gameThemes.length, (i) {
        final t = gameThemes[i];
        final unlocked = t.isUnlocked(_engine.bestScore, _engine.totalShards);
        final selected = i == _selectedThemeIdx;
        return GestureDetector(
          onTap: () => _selectTheme(i),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 7),
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.18),
                width: selected ? 2.5 : 1.0,
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [t.primary, t.secondary],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
                if (!unlocked)
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withValues(alpha: 0.68),
                    ),
                    child: const Icon(
                      Icons.lock_rounded,
                      color: Colors.white70,
                      size: 15,
                    ),
                  ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildGameOverOverlay() {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 26),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: _theme.bgBottom.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: (_engine.isNewBest ? _theme.gold : _theme.danger)
                .withValues(alpha: 0.65),
            width: 1.8,
          ),
          boxShadow: [
            BoxShadow(
              color: (_engine.isNewBest ? _theme.gold : _theme.danger)
                  .withValues(alpha: 0.25),
              blurRadius: 28,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_engine.isNewBest)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: _theme.gold.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _theme.gold),
                ),
                child: Text(
                  'YENİ REKOR!',
                  style: TextStyle(
                    color: _theme.gold,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            const Text(
              'OYUN BİTTİ',
              style: TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.0,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _statCol('SKOR', '${_engine.score}', _theme.primary),
                _statCol('EN İYİ', '${_engine.bestScore}', _theme.gold),
                _statCol('MAKS KOMBO', 'x${_engine.maxCombo}', _theme.secondary),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '+${_engine.runShards} Kristal Toplandı',
              style: TextStyle(
                color: _theme.gold.withValues(alpha: 0.9),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 18),
            if (_engine.canRevive()) ...[
              GestureDetector(
                onTap: () => _engine.revive(_theme),
                child: Container(
                  width: double.infinity,
                  height: 46,
                  decoration: BoxDecoration(
                    color: _theme.gold.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(23),
                    border: Border.all(color: _theme.gold, width: 1.5),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '10 ♦ İLE DEVAM ET',
                    style: TextStyle(
                      color: _theme.gold,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            GestureDetector(
              onTap: () {
                if (_engine.gameOverCooldown <= 0) {
                  _engine.startGame();
                }
              },
              child: Container(
                width: double.infinity,
                height: 50,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_theme.primary, _theme.secondary],
                  ),
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: _theme.primary.withValues(alpha: 0.45),
                      blurRadius: 16,
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const Text(
                  'TEKRAR OYNA',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.8,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () {
                setState(() {
                  _engine.resetWorld(toMenu: true);
                });
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 14),
                child: Text(
                  'ANA MENÜ & MAĞAZA',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.68),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.3,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCol(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.55),
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  void _openShopSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: _theme.bgBottom,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final p = _engine.profile;
            return Padding(
              padding: const EdgeInsets.all(20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'MAĞAZA & GÖRÜNÜM',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.4,
                          ),
                        ),
                        Row(
                          children: [
                            Icon(Icons.diamond, color: _theme.gold, size: 18),
                            const SizedBox(width: 4),
                            Text(
                              '${_engine.totalShards}',
                              style: TextStyle(
                                color: _theme.gold,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'KÜRE ŞEKİLLERİ',
                      style: TextStyle(
                        color: _theme.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...List.generate(orbSkins.length, (i) {
                      final s = orbSkins[i];
                      final unlocked = p.unlockedSkins.contains(i);
                      final selected = p.selectedSkinIdx == i;
                      return _shopTile(
                        title: s.name,
                        cost: s.cost,
                        unlocked: unlocked,
                        selected: selected,
                        onTap: () async {
                          if (unlocked) {
                            p.selectedSkinIdx = i;
                            await NativeBridge.setInt('selected_skin', i);
                            NativeBridge.playSound('shard');
                          } else if (_engine.totalShards >= s.cost) {
                            _engine.totalShards -= s.cost;
                            await NativeBridge.setInt(
                                'total_shards', _engine.totalShards);
                            await p.saveUnlockSkin(i);
                            p.selectedSkinIdx = i;
                            await NativeBridge.setInt('selected_skin', i);
                            NativeBridge.playSound('unlock');
                          }
                          setSheetState(() {});
                          if (mounted) setState(() {});
                        },
                      );
                    }),
                    const SizedBox(height: 14),
                    Text(
                      'KUYRUK EFEKTLERİ',
                      style: TextStyle(
                        color: _theme.secondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...List.generate(trailStyles.length, (i) {
                      final t = trailStyles[i];
                      final unlocked = p.unlockedTrails.contains(i);
                      final selected = p.selectedTrailIdx == i;
                      return _shopTile(
                        title: t.name,
                        cost: t.cost,
                        unlocked: unlocked,
                        selected: selected,
                        onTap: () async {
                          if (unlocked) {
                            p.selectedTrailIdx = i;
                            await NativeBridge.setInt('selected_trail', i);
                            NativeBridge.playSound('shard');
                          } else if (_engine.totalShards >= t.cost) {
                            _engine.totalShards -= t.cost;
                            await NativeBridge.setInt(
                                'total_shards', _engine.totalShards);
                            await p.saveUnlockTrail(i);
                            p.selectedTrailIdx = i;
                            await NativeBridge.setInt('selected_trail', i);
                            NativeBridge.playSound('unlock');
                          }
                          setSheetState(() {});
                          if (mounted) setState(() {});
                        },
                      );
                    }),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _shopTile({
    required String title,
    required int cost,
    required bool unlocked,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final canAfford = _engine.totalShards >= cost;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: selected
              ? _theme.primary.withValues(alpha: 0.16)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? _theme.primary
                : Colors.white.withValues(alpha: 0.12),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (selected)
              Text(
                'SEÇİLİ',
                style: TextStyle(
                  color: _theme.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              )
            else if (unlocked)
              const Text(
                'KULLAN',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              )
            else
              Text(
                '$cost ♦',
                style: TextStyle(
                  color: canAfford ? _theme.gold : Colors.white38,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openStatsSheet() {
    final p = _engine.profile;
    showModalBottomSheet(
      context: context,
      backgroundColor: _theme.bgBottom,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'İSTATİSTİKLER & EN İYİ 5',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                _statRow('Toplam Oyun', '${p.totalGames}'),
                _statRow('Toplam Fırlatma', '${p.totalLaunches}'),
                _statRow('En Uzun Kombo', 'x${p.allTimeMaxCombo}'),
                _statRow('Kırılan Lazer Kalkanı', '${p.totalShieldsSmashed}'),
                _statRow('Kıl Payı / Son Anda', '${p.totalCloseCalls}'),
                const SizedBox(height: 14),
                Text(
                  'EN YÜKSEK 5 SKOR',
                  style: TextStyle(
                    color: _theme.gold,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                if (p.topScores.isEmpty)
                  const Text(
                    'Henüz kayıtlı tur yok.',
                    style: TextStyle(color: Colors.white54, fontSize: 13),
                  )
                else
                  ...List.generate(p.topScores.length, (i) {
                    return _statRow('#${i + 1}', '${p.topScores[i]} Puan');
                  }),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _statRow(String label, String val) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          Text(
            val,
            style: TextStyle(
              color: _theme.primary,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
