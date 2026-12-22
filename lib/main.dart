import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'game_engine.dart';
import 'game_painter.dart';
import 'intro_overlay.dart';
import 'native_bridge.dart';
import 'shop_previews.dart';
import 'skins_missions.dart';
import 'themes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  await NativeBridge.init();
  runApp(const OrbelisApp());
}

class OrbelisApp extends StatelessWidget {
  const OrbelisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Orbelis',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light().copyWith(
        scaffoldBackgroundColor: const Color(0xFFF7F5F0),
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
  bool _isDarkMode = false;
  bool _muted = false;
  bool _settingsOpen = false;
  bool _showIntro = true;

  GameTheme get _theme => gameThemes[_selectedThemeIdx].resolved(_isDarkMode);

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
    } else if (_engine.state == GameState.playing && !_muted && !_settingsOpen) {
      NativeBridge.startMusic();
    }
  }

  Future<void> _loadPrefs() async {
    final best = await NativeBridge.getInt('best_score');
    final dailyBest =
        await NativeBridge.getInt('daily_best_${GameEngine.todayDateKey}');
    final sprintBest = await NativeBridge.getInt('sprint_best');
    final bestH = await NativeBridge.getInt('best_height');
    final shards = await NativeBridge.getInt('total_shards');
    final themeIdx = await NativeBridge.getInt('theme_idx');
    final darkMode = await NativeBridge.getBool('dark_mode');
    final muted = await NativeBridge.getBool('muted');
    await _engine.profile.load();
    if (!mounted) return;
    setState(() {
      _engine.bestScore = best;
      _engine.dailyBest = dailyBest;
      _engine.sprintBest = sprintBest;
      _engine.bestHeight = bestH.toDouble();
      _engine.totalShards = shards;
      _selectedThemeIdx = themeIdx.clamp(0, gameThemes.length - 1);
      _isDarkMode = darkMode;
      _muted = muted;
      NativeBridge.muted = muted;
    });
  }

  void _onTick(Duration elapsed) {
    final prev = _lastElapsed;
    _lastElapsed = elapsed;
    if (prev == null || _settingsOpen) return;
    final dt = (elapsed - prev).inMicroseconds / 1000000.0;
    _engine.update(dt, _theme);
    if (mounted) {
      setState(() {});
    }
  }

  void _toggleDarkMode() {
    setState(() {
      _isDarkMode = !_isDarkMode;
      NativeBridge.setBool('dark_mode', _isDarkMode);
      NativeBridge.playSound('shard');
      NativeBridge.hapticLight();
    });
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
        if (_engine.state == GameState.playing && !_settingsOpen) {
          NativeBridge.startMusic();
        }
      }
    });
  }

  Future<void> _selectTheme(int idx) async {
    final t = gameThemes[idx];
    final unlocked = _engine.profile.unlockedThemes.contains(idx);
    if (!unlocked) {
      if (_engine.totalShards < t.cost) {
        NativeBridge.hapticLight();
        return;
      }
      _engine.totalShards -= t.cost;
      await NativeBridge.setInt('total_shards', _engine.totalShards);
      await _engine.profile.saveUnlockTheme(idx);
    }
    if (!mounted) return;
    setState(() {
      _selectedThemeIdx = idx;
      NativeBridge.setInt('theme_idx', idx);
      NativeBridge.playSound(unlocked ? 'shard' : 'unlock');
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
      backgroundColor: _theme.bgTop,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Gameplay canvas: slingshot drag-to-aim while actively playing
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: _engine.state == GameState.playing && !_settingsOpen
                ? (d) => _engine.startAim(
                    d.localPosition.dx, d.localPosition.dy)
                : null,
            onPanUpdate: _engine.state == GameState.playing && !_settingsOpen
                ? (d) => _engine.updateAim(
                    d.localPosition.dx, d.localPosition.dy)
                : null,
            onPanEnd: _engine.state == GameState.playing && !_settingsOpen
                ? (_) => _engine.releaseAim(_theme)
                : null,
            onPanCancel: () => _engine.cancelAim(),
            child: CustomPaint(
              painter: GamePainter(engine: _engine, theme: _theme),
              size: Size.infinite,
            ),
          ),
          // Minimal HUD & Overlays (fade in smoothly as launch intro finishes)
          AnimatedOpacity(
            opacity: _showIntro ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOut,
            child: IgnorePointer(
              ignoring: _showIntro,
              child: SafeArea(
                child: Column(
                  children: [
                    _buildTopHud(),
                    if (_engine.state == GameState.playing) _buildComboBanner(),
                    if (_engine.state == GameState.playing)
                      _buildActivePowerUps(),
                    Expanded(
                      child: _engine.state == GameState.menu
                          ? _buildMenuOverlay()
                          : (_engine.state == GameState.gameOver
                              ? _buildGameOverOverlay()
                              : const IgnorePointer(child: SizedBox.expand())),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Cinematic Launch Intro
          if (_showIntro)
            LaunchIntroOverlay(
              theme: _theme,
              onFinished: () {
                if (mounted) {
                  setState(() => _showIntro = false);
                }
              },
            ),
        ],
      ),
    );
  }

  Widget _buildComboBanner() {
    if (_engine.combo <= 0 || _engine.comboTimeLeft <= 0) {
      return const SizedBox.shrink();
    }
    final frac = (_engine.comboTimeLeft / GameEngine.comboMaxTime).clamp(0.0, 1.0);
    final popScale = 1.0 + _engine.comboPopAnim * 0.28;
    final isHot = _engine.combo >= 4;
    final isWarm = _engine.combo >= 2;
    final accentColor = isHot
        ? _theme.gold
        : (isWarm ? _theme.primary : _theme.accent);

    return IgnorePointer(
      child: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Transform.scale(
          scale: popScale,
          child: Container(
            width: 146,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _theme.surface.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: accentColor.withValues(alpha: isWarm ? 0.9 : 0.55),
                width: isHot ? 1.8 : 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: accentColor.withValues(
                    alpha: isHot ? 0.38 : (isWarm ? 0.22 : 0.08),
                  ),
                  blurRadius: isHot ? 18 : 10,
                  spreadRadius: isHot ? 1 : 0,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (isWarm) ...[
                      Icon(
                        isHot
                            ? Icons.local_fire_department_rounded
                            : Icons.bolt_rounded,
                        color: accentColor,
                        size: 15,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      'KOMBO x${_engine.combo}',
                      style: TextStyle(
                        color: accentColor,
                        fontSize: isHot ? 13 : 11.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: frac,
                    minHeight: 4,
                    backgroundColor: _theme.ink.withValues(alpha: 0.1),
                    valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                  ),
                ),
              ],
            ),
          ),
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
      badges.add(
          _powerBadge('MIKNATIS ${_engine.magnetTimeLeft.ceil()}s', _theme.gold));
    }
    if (_engine.slowMoTimeLeft > 0) {
      badges.add(_powerBadge(
          'AĞIR ÇEKİM ${_engine.slowMoTimeLeft.ceil()}s', _theme.secondary));
    }
    if (badges.isEmpty) return const SizedBox.shrink();
    return IgnorePointer(
      child: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Wrap(
          spacing: 8,
          alignment: WrapAlignment.center,
          children: badges,
        ),
      ),
    );
  }

  Widget _powerBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _theme.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.75), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: _theme.isLight ? 0.08 : 0.28),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  Widget _buildTopHud() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left: Shards & Best
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4, left: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.diamond_rounded, color: _theme.gold, size: 17),
                      const SizedBox(width: 5),
                      Text(
                        '${_engine.totalShards}',
                        style: TextStyle(
                          color: _theme.ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _engine.mode == GameMode.zen
                        ? 'ZEN MODU'
                        : 'EN İYİ ${_engine.activeModeBest}',
                    style: TextStyle(
                      color: _theme.ink.withValues(alpha: 0.55),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Center: Score, Sprint Timer & Overdrive Bar
          if (_engine.state != GameState.menu)
            IgnorePointer(
              child: Column(
                children: [
                  Text(
                    '${_engine.score}',
                    style: TextStyle(
                      color: _engine.isFever ? _theme.primary : _theme.ink,
                      fontSize: 44,
                      fontWeight: FontWeight.w400,
                      height: 0.95,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _engine.mode == GameMode.sprint
                        ? 'SÜRE ${_engine.sprintTimeLeft.ceil()} sn'
                        : (_engine.isFever
                            ? 'AŞIRI YÜK 2x'
                            : (_engine.mode == GameMode.daily
                                ? 'GÜNLÜK PARKUR'
                                : (_engine.mode == GameMode.zen
                                    ? 'ZEN MODU'
                                    : 'ORBELIS'))),
                    style: TextStyle(
                      color: (_engine.mode == GameMode.sprint &&
                              _engine.sprintTimeLeft <= 10)
                          ? _theme.danger
                          : (_engine.isFever ? _theme.primary : _theme.accent),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2.2,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Container(
                    width: 124,
                    height: 6,
                    padding: const EdgeInsets.all(1),
                    decoration: BoxDecoration(
                      color: _theme.surface.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: _theme.accent.withValues(alpha: 0.65),
                        width: 0.9,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: _engine.mode == GameMode.sprint
                            ? (_engine.sprintTimeLeft / GameEngine.sprintDuration)
                                .clamp(0.0, 1.0)
                            : (_engine.isFever
                                ? (_engine.feverTimeLeft / 5.5).clamp(0.0, 1.0)
                                : _engine.feverMeter),
                        backgroundColor: Colors.transparent,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          _engine.mode == GameMode.sprint &&
                                  _engine.sprintTimeLeft <= 10
                              ? _theme.danger
                              : (_engine.isFever ? _theme.gold : _theme.primary),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            const Spacer(),
          // Right: Single clean Settings button
          Expanded(
            child: Align(
              alignment: Alignment.topRight,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _openSettingsSheet,
                child: SizedBox(
                  width: 46,
                  height: 46,
                  child: Center(
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _theme.surface.withValues(alpha: 0.85),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _theme.ink.withValues(alpha: 0.16),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                                alpha: _theme.isLight ? 0.06 : 0.25),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.settings_outlined,
                        color: _theme.ink.withValues(alpha: 0.85),
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Ultra-clean gallery-grade main menu: title, live orbiting canvas, compact mode selector, and OYNA.
  Widget _buildMenuOverlay() {
    const modeLabels = [
      (GameMode.classic, 'KLASİK'),
      (GameMode.daily, 'GÜNLÜK'),
      (GameMode.sprint, '60sn'),
      (GameMode.zen, 'ZEN'),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        children: [
          const SizedBox(height: 22),
          Text(
            'ORBELIS',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _theme.ink,
              fontSize: 38,
              fontWeight: FontWeight.w300,
              letterSpacing: 6.5,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: 44,
            height: 2,
            color: _theme.accent,
          ),
          const SizedBox(height: 10),
          Text(
            'K İ N E T İ K   Y Ö R Ü N G E',
            style: TextStyle(
              color: _theme.accent,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 2.4,
            ),
          ),
          const Spacer(),
          // Compact 4-mode selector pill
          Container(
            height: 40,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: _theme.surface.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _theme.ink.withValues(alpha: 0.14)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black
                      .withValues(alpha: _theme.isLight ? 0.06 : 0.28),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: modeLabels.map((entry) {
                final m = entry.$1;
                final lbl = entry.$2;
                final active = _engine.mode == m;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    setState(() {
                      _engine.mode = m;
                      _engine.resetWorld(toMenu: true);
                      NativeBridge.playSound('shard');
                      NativeBridge.hapticLight();
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: active ? _theme.nodeBody : Colors.transparent,
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: Text(
                      lbl,
                      style: TextStyle(
                        color: active
                            ? const Color(0xFFF7F5F0)
                            : _theme.ink.withValues(alpha: 0.62),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          // Single primary Play Button
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _engine.startGame(),
            child: Container(
              width: 224,
              height: 54,
              decoration: BoxDecoration(
                color: _theme.nodeBody,
                borderRadius: BorderRadius.circular(27),
                border: Border.all(color: _theme.accent, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black
                        .withValues(alpha: _theme.isLight ? 0.2 : 0.45),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.play_arrow_rounded, color: _theme.primary, size: 24),
                  const SizedBox(width: 6),
                  const Text(
                    'OYNA',
                    style: TextStyle(
                      color: Color(0xFFF7F5F0),
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 3.0,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildGameOverOverlay() {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 28),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: _theme.surface.withValues(alpha: 0.97),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: (_engine.isNewBest ? _theme.gold : _theme.accent)
                .withValues(alpha: 0.65),
            width: 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black
                  .withValues(alpha: _theme.isLight ? 0.14 : 0.45),
              blurRadius: 30,
              offset: const Offset(0, 12),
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
                  color: _theme.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _theme.gold),
                ),
                child: Text(
                  'YENİ REKOR',
                  style: TextStyle(
                    color: _theme.gold,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.8,
                  ),
                ),
              ),
            Text(
              'TUR BİTTİ',
              style: TextStyle(
                color: _theme.ink,
                fontSize: 24,
                fontWeight: FontWeight.w400,
                letterSpacing: 3.5,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _statCol('SKOR', '${_engine.score}', _theme.primary),
                _statCol('EN İYİ', '${_engine.activeModeBest}', _theme.ink),
                _statCol('KOMBO', 'x${_engine.maxCombo}', _theme.accent),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '+${_engine.runShards} Kristal',
              style: TextStyle(
                color: _theme.gold,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 20),
            if (_engine.canRevive()) ...[
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _engine.revive(_theme),
                child: Container(
                  width: double.infinity,
                  height: 46,
                  decoration: BoxDecoration(
                    color: _theme.gold.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(23),
                    border: Border.all(color: _theme.gold, width: 1.3),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${GameEngine.reviveCost} ♦ İLE DEVAM ET',
                    style: TextStyle(
                      color: _theme.gold,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (_engine.gameOverCooldown <= 0) {
                  _engine.startGame();
                }
              },
              child: Container(
                width: double.infinity,
                height: 50,
                decoration: BoxDecoration(
                  color: _theme.nodeBody,
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(color: _theme.accent, width: 1.3),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'TEKRAR OYNA',
                  style: TextStyle(
                    color: Color(0xFFF7F5F0),
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2.2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                NativeBridge.playSound('shard');
                NativeBridge.hapticLight();
                setState(() {
                  _engine.resetWorld(toMenu: true);
                });
              },
              child: Container(
                width: double.infinity,
                height: 46,
                decoration: BoxDecoration(
                  color: _theme.ink.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(23),
                  border: Border.all(
                    color: _theme.ink.withValues(alpha: 0.16),
                    width: 1.1,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  'ANA EKRANA DÖN',
                  style: TextStyle(
                    color: _theme.ink.withValues(alpha: 0.85),
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.6,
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
            color: _theme.ink.withValues(alpha: 0.48),
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  /// Unified Settings sheet with 3 tabs: AYARLAR, MAĞAZA, İSTATİSTİK
  Future<void> _openSettingsSheet() async {
    setState(() => _settingsOpen = true);
    if (_engine.state == GameState.playing) {
      NativeBridge.stopMusic();
    }

    int activeTab = 0;
    int shopCategory = 0; // 0: Temalar, 1: Küre, 2: Kuyruk, 3: Düğüm, 4: Şok

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final t = _theme;
            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.80,
              ),
              decoration: BoxDecoration(
                color: t.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(26)),
                border: Border(
                  top: BorderSide(
                    color: t.accent.withValues(alpha: 0.4),
                    width: 1.2,
                  ),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(20, 14, 16, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        'AYARLAR',
                        style: TextStyle(
                          color: t.ink,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2.2,
                        ),
                      ),
                      const Spacer(),
                      Icon(Icons.diamond_rounded, color: t.gold, size: 17),
                      const SizedBox(width: 4),
                      Text(
                        '${_engine.totalShards}',
                        style: TextStyle(
                          color: t.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.of(ctx).pop(),
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Icon(
                            Icons.close_rounded,
                            color: t.ink.withValues(alpha: 0.75),
                            size: 22,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 42,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: t.ink.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(21),
                    ),
                    child: Row(
                      children: [
                        _sheetTab('GENEL', 0, activeTab, t, () {
                          setSheetState(() => activeTab = 0);
                        }),
                        _sheetTab('MAĞAZA', 1, activeTab, t, () {
                          setSheetState(() => activeTab = 1);
                        }),
                        _sheetTab('İSTATİSTİK', 2, activeTab, t, () {
                          setSheetState(() => activeTab = 2);
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Flexible(
                    child: SingleChildScrollView(
                      child: activeTab == 0
                          ? _buildGeneralTab(t, setSheetState, () {
                              setSheetState(() {
                                activeTab = 1;
                                shopCategory = 0;
                              });
                            })
                          : (activeTab == 1
                              ? _buildShopTab(
                                  t,
                                  shopCategory,
                                  (cat) =>
                                      setSheetState(() => shopCategory = cat),
                                  setSheetState,
                                )
                              : _buildStatsTab(t)),
                    ),
                  ),
                  if (_engine.state == GameState.playing) ...[
                    const SizedBox(height: 12),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        Navigator.of(ctx).pop();
                        NativeBridge.stopMusic();
                        setState(() {
                          _engine.resetWorld(toMenu: true);
                        });
                      },
                      child: Container(
                        width: double.infinity,
                        height: 44,
                        decoration: BoxDecoration(
                          color: t.ink.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: t.ink.withValues(alpha: 0.16),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'ANA EKRANA DÖN',
                          style: TextStyle(
                            color: t.ink.withValues(alpha: 0.85),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );

    if (!mounted) return;
    setState(() {
      _settingsOpen = false;
      _lastElapsed = null;
    });
    if (_engine.state == GameState.playing && !_muted) {
      NativeBridge.startMusic();
    }
  }

  Widget _sheetTab(
    String label,
    int index,
    int activeTab,
    GameTheme t,
    VoidCallback onTap,
  ) {
    final active = index == activeTab;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? t.nodeBody : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active
                  ? const Color(0xFFF7F5F0)
                  : t.ink.withValues(alpha: 0.6),
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGeneralTab(
    GameTheme t,
    StateSetter setSheetState,
    VoidCallback onOpenThemes,
  ) {
    final m = _engine.profile.currentMission;
    final prog = _engine.profile.missionProgress.clamp(0, m.target);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _settingsToggleRow(
          t: t,
          icon: _isDarkMode
              ? Icons.dark_mode_outlined
              : Icons.light_mode_outlined,
          title: 'Görünüm Modu',
          subtitle: _isDarkMode ? 'Karanlık Tema' : 'Aydınlık Tema',
          value: _isDarkMode,
          onChanged: () {
            _toggleDarkMode();
            setSheetState(() {});
          },
        ),
        const SizedBox(height: 10),
        _settingsToggleRow(
          t: t,
          icon: _muted ? Icons.volume_off_outlined : Icons.volume_up_outlined,
          title: 'Ses ve Müzik',
          subtitle: _muted ? 'Kapalı' : 'Açık',
          value: !_muted,
          onChanged: () {
            _toggleMute();
            setSheetState(() {});
          },
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'TEMA — ${t.name.toUpperCase()}',
              style: TextStyle(
                color: t.accent,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.3,
              ),
            ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onOpenThemes,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  'TÜMÜ (${gameThemes.length}) ›',
                  style: TextStyle(
                    color: t.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 70,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: gameThemes.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (_, i) {
              final pal = gameThemes[i].resolved(_isDarkMode);
              final unlocked = _engine.profile.unlockedThemes.contains(i);
              final canAfford = _engine.totalShards >= pal.cost;
              final selected = i == _selectedThemeIdx;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () async {
                  await _selectTheme(i);
                  setSheetState(() {});
                },
                child: SizedBox(
                  width: 62,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? t.primary
                                : t.ink.withValues(alpha: 0.22),
                            width: selected ? 2.4 : 1.0,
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
                                  colors: [pal.bgTop, pal.nodeBody, pal.primary],
                                  stops: const [0.0, 0.55, 1.0],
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
                                  color: Colors.black.withValues(alpha: 0.58),
                                ),
                                child: const Icon(
                                  Icons.lock_rounded,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        unlocked
                            ? (selected ? 'SEÇİLİ' : 'AÇIK')
                            : '${pal.cost} ♦',
                        style: TextStyle(
                          color: unlocked
                              ? (selected
                                  ? t.primary
                                  : t.ink.withValues(alpha: 0.55))
                              : (canAfford
                                  ? t.gold
                                  : t.ink.withValues(alpha: 0.4)),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'AKTİF GÖREV',
          style: TextStyle(
            color: t.accent,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: t.ink.withValues(alpha: 0.045),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: t.ink.withValues(alpha: 0.1)),
          ),
          child: Row(
            children: [
              Icon(Icons.track_changes_rounded, color: t.primary, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.title,
                      style: TextStyle(
                        color: t.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: (prog / m.target).clamp(0.0, 1.0),
                        minHeight: 4,
                        backgroundColor: t.ink.withValues(alpha: 0.1),
                        valueColor: AlwaysStoppedAnimation(t.primary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$prog/${m.target}\n+${m.rewardShards}♦',
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: t.gold,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _settingsToggleRow({
    required GameTheme t,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required VoidCallback onChanged,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onChanged,
      child: Container(
        constraints: const BoxConstraints(minHeight: 54),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: t.ink.withValues(alpha: 0.045),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: t.ink.withValues(alpha: 0.1)),
        ),
        child: Row(
          children: [
            Icon(icon, color: t.accent, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: t.ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: t.ink.withValues(alpha: 0.55),
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 46,
              height: 26,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: value ? t.primary : t.ink.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(13),
              ),
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 20,
                height: 20,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShopTab(
    GameTheme t,
    int category,
    void Function(int) onCategoryChanged,
    StateSetter setSheetState,
  ) {
    final p = _engine.profile;
    const cats = ['TEMALAR', 'KÜRE', 'KUYRUK', 'DÜĞÜM', 'ŞOK'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: cats.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, idx) {
              final active = idx == category;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onCategoryChanged(idx),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active ? t.primary : t.ink.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    cats[idx],
                    style: TextStyle(
                      color: active ? Colors.white : t.ink.withValues(alpha: 0.7),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        if (category == 0)
          ...List.generate(gameThemes.length, (i) {
            final pal = gameThemes[i].resolved(_isDarkMode);
            final unlocked = p.unlockedThemes.contains(i);
            final selected = _selectedThemeIdx == i;
            return _shopTile(
              t: t,
              title: pal.name,
              subtitle: pal.subtitle,
              cost: pal.cost,
              unlocked: unlocked,
              selected: selected,
              leading: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [pal.bgTop, pal.nodeBody, pal.primary],
                    stops: const [0.0, 0.5, 1.0],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: pal.accent.withValues(alpha: 0.8),
                    width: 1.5,
                  ),
                ),
              ),
              onTap: () async {
                await _selectTheme(i);
                setSheetState(() {});
              },
            );
          })
        else if (category == 1)
          ...List.generate(orbSkins.length, (i) {
            final s = orbSkins[i];
            final unlocked = p.unlockedSkins.contains(i);
            final selected = p.selectedSkinIdx == i;
            return _shopTile(
              t: t,
              title: s.name,
              subtitle: s.desc,
              cost: s.cost,
              unlocked: unlocked,
              selected: selected,
              leading: CosmeticPreviewBox(theme: t, orb: s.type),
              onTap: () async {
                if (unlocked) {
                  p.selectedSkinIdx = i;
                  await NativeBridge.setInt('selected_skin', i);
                  NativeBridge.playSound('shard');
                } else if (_engine.totalShards >= s.cost) {
                  _engine.totalShards -= s.cost;
                  await NativeBridge.setInt('total_shards', _engine.totalShards);
                  await p.saveUnlockSkin(i);
                  p.selectedSkinIdx = i;
                  await NativeBridge.setInt('selected_skin', i);
                  NativeBridge.playSound('unlock');
                }
                setSheetState(() {});
                if (mounted) setState(() {});
              },
            );
          })
        else if (category == 2)
          ...List.generate(trailStyles.length, (i) {
            final tr = trailStyles[i];
            final unlocked = p.unlockedTrails.contains(i);
            final selected = p.selectedTrailIdx == i;
            return _shopTile(
              t: t,
              title: tr.name,
              subtitle: tr.desc,
              cost: tr.cost,
              unlocked: unlocked,
              selected: selected,
              leading: CosmeticPreviewBox(theme: t, trail: tr.type),
              onTap: () async {
                if (unlocked) {
                  p.selectedTrailIdx = i;
                  await NativeBridge.setInt('selected_trail', i);
                  NativeBridge.playSound('shard');
                } else if (_engine.totalShards >= tr.cost) {
                  _engine.totalShards -= tr.cost;
                  await NativeBridge.setInt('total_shards', _engine.totalShards);
                  await p.saveUnlockTrail(i);
                  p.selectedTrailIdx = i;
                  await NativeBridge.setInt('selected_trail', i);
                  NativeBridge.playSound('unlock');
                }
                setSheetState(() {});
                if (mounted) setState(() {});
              },
            );
          })
        else if (category == 3)
          ...List.generate(nodeStyles.length, (i) {
            final ns = nodeStyles[i];
            final unlocked = p.unlockedNodes.contains(i);
            final selected = p.selectedNodeIdx == i;
            return _shopTile(
              t: t,
              title: ns.name,
              subtitle: ns.desc,
              cost: ns.cost,
              unlocked: unlocked,
              selected: selected,
              leading: CosmeticPreviewBox(theme: t, node: ns.type),
              onTap: () async {
                if (unlocked) {
                  p.selectedNodeIdx = i;
                  await NativeBridge.setInt('selected_node', i);
                  NativeBridge.playSound('shard');
                } else if (_engine.totalShards >= ns.cost) {
                  _engine.totalShards -= ns.cost;
                  await NativeBridge.setInt('total_shards', _engine.totalShards);
                  await p.saveUnlockNode(i);
                  p.selectedNodeIdx = i;
                  await NativeBridge.setInt('selected_node', i);
                  NativeBridge.playSound('unlock');
                }
                setSheetState(() {});
                if (mounted) setState(() {});
              },
            );
          })
        else
          ...List.generate(impactStyles.length, (i) {
            final imp = impactStyles[i];
            final unlocked = p.unlockedImpacts.contains(i);
            final selected = p.selectedImpactIdx == i;
            return _shopTile(
              t: t,
              title: imp.name,
              subtitle: imp.desc,
              cost: imp.cost,
              unlocked: unlocked,
              selected: selected,
              leading: CosmeticPreviewBox(theme: t, impact: imp.type),
              onTap: () async {
                if (unlocked) {
                  p.selectedImpactIdx = i;
                  await NativeBridge.setInt('selected_impact', i);
                  NativeBridge.playSound('shard');
                } else if (_engine.totalShards >= imp.cost) {
                  _engine.totalShards -= imp.cost;
                  await NativeBridge.setInt('total_shards', _engine.totalShards);
                  await p.saveUnlockImpact(i);
                  p.selectedImpactIdx = i;
                  await NativeBridge.setInt('selected_impact', i);
                  NativeBridge.playSound('unlock');
                }
                setSheetState(() {});
                if (mounted) setState(() {});
              },
            );
          }),
      ],
    );
  }

  Widget _shopTile({
    required GameTheme t,
    required String title,
    required String subtitle,
    required int cost,
    required bool unlocked,
    required bool selected,
    Widget? leading,
    required VoidCallback onTap,
  }) {
    final canAfford = _engine.totalShards >= cost;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 54),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? t.primary.withValues(alpha: 0.10)
              : t.ink.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: selected ? t.primary : t.ink.withValues(alpha: 0.1),
          ),
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              leading,
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: t.ink,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: t.ink.withValues(alpha: 0.55),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (selected)
              Text(
                'SEÇİLİ',
                style: TextStyle(
                  color: t.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              )
            else if (unlocked)
              Text(
                'KULLAN',
                style: TextStyle(
                  color: t.ink.withValues(alpha: 0.65),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              )
            else
              Text(
                '$cost ♦',
                style: TextStyle(
                  color: canAfford ? t.gold : t.ink.withValues(alpha: 0.35),
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsTab(GameTheme t) {
    final p = _engine.profile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _statRow(t, 'Toplam Oyun', '${p.totalGames}'),
        _statRow(t, 'Toplam Fırlatma', '${p.totalLaunches}'),
        _statRow(t, 'En Uzun Kombo', 'x${p.allTimeMaxCombo}'),
        _statRow(t, 'Kırılan Lazer Kalkanı', '${p.totalShieldsSmashed}'),
        _statRow(t, 'Kıl Payı / Son Anda', '${p.totalCloseCalls}'),
        const SizedBox(height: 16),
        Text(
          'EN YÜKSEK 5 SKOR',
          style: TextStyle(
            color: t.accent,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        if (p.topScores.isEmpty)
          Text(
            'Henüz kayıtlı tur yok.',
            style: TextStyle(
              color: t.ink.withValues(alpha: 0.5),
              fontSize: 13,
            ),
          )
        else
          ...List.generate(p.topScores.length, (i) {
            return _statRow(t, '#${i + 1}', '${p.topScores[i]} Puan');
          }),
      ],
    );
  }

  Widget _statRow(GameTheme t, String label, String val) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: t.ink.withValues(alpha: 0.7),
              fontSize: 13.5,
            ),
          ),
          Text(
            val,
            style: TextStyle(
              color: t.ink,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
