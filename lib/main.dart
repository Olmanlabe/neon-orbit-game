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
    } else if (_engine.state == GameState.playing && !_muted) {
      NativeBridge.startMusic();
    }
  }

  Future<void> _loadPrefs() async {
    final best = await NativeBridge.getInt('best_score');
    final bestH = await NativeBridge.getInt('best_height');
    final shards = await NativeBridge.getInt('total_shards');
    final themeIdx = await NativeBridge.getInt('theme_idx');
    final darkMode = await NativeBridge.getBool('dark_mode');
    final muted = await NativeBridge.getBool('muted');
    await _engine.profile.load();
    if (!mounted) return;
    setState(() {
      _engine.bestScore = best;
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
    if (prev == null) return;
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
      backgroundColor: _theme.bgTop,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Gameplay canvas: only reacts to taps while actively playing
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: _engine.state == GameState.playing
                ? (_) => _engine.tap(_theme)
                : null,
            child: CustomPaint(
              painter: GamePainter(engine: _engine, theme: _theme),
              size: Size.infinite,
            ),
          ),
          // HUD & Overlays (isolated from canvas tap detector)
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
                    'EN İYİ ${_engine.bestScore}',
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
          // Center: Score & Precision Overdrive Bar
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
                    _engine.isFever
                        ? 'AŞIRI YÜK 2x'
                        : (_engine.combo > 1
                            ? 'KOMBO x${_engine.combo}'
                            : 'NEON ORBIT'),
                    style: TextStyle(
                      color: _engine.isFever ? _theme.primary : _theme.accent,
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
                        value: _engine.isFever
                            ? (_engine.feverTimeLeft / 5.5).clamp(0.0, 1.0)
                            : _engine.feverMeter,
                        backgroundColor: Colors.transparent,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          _engine.isFever ? _theme.gold : _theme.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            const Spacer(),
          // Right: Free Light/Dark Switch + Mute button (comfortable 44x44 targets)
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _iconCircleButton(
                  icon: _isDarkMode
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                  onTap: _toggleDarkMode,
                  tooltip: _isDarkMode ? 'Aydınlık Tema' : 'Karanlık Tema',
                ),
                const SizedBox(width: 6),
                _iconCircleButton(
                  icon: _muted
                      ? Icons.volume_off_outlined
                      : Icons.volume_up_outlined,
                  onTap: _toggleMute,
                  tooltip: _muted ? 'Sesi Aç' : 'Sessiz',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconCircleButton({
    required IconData icon,
    required VoidCallback onTap,
    required String tooltip,
  }) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _theme.surface.withValues(alpha: 0.82),
                shape: BoxShape.circle,
                border: Border.all(
                  color: _theme.ink.withValues(alpha: 0.16),
                ),
              ),
              child: Icon(
                icon,
                color: _theme.ink.withValues(alpha: 0.85),
                size: 19,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMenuOverlay() {
    final m = _engine.profile.currentMission;
    final prog = _engine.profile.missionProgress.clamp(0, m.target);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Text(
            'NEON ORBIT',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _theme.ink,
              fontSize: 36,
              fontWeight: FontWeight.w300,
              letterSpacing: 6.0,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: 44,
            height: 2,
            color: _theme.accent,
          ),
          const SizedBox(height: 8),
          Text(
            'K İ N E T İ K   Y Ö R Ü N G E',
            style: TextStyle(
              color: _theme.accent,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 2.2,
            ),
          ),
          const SizedBox(height: 16),
          // Mission Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: _theme.surface.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _theme.accent.withValues(alpha: 0.4),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: _theme.isLight ? 0.06 : 0.25),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(Icons.track_changes_rounded, color: _theme.primary, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.title,
                        style: TextStyle(
                          color: _theme.ink,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: (prog / m.target).clamp(0.0, 1.0),
                          minHeight: 4,
                          backgroundColor: _theme.ink.withValues(alpha: 0.09),
                          valueColor: AlwaysStoppedAnimation(_theme.primary),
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
                    color: _theme.gold,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          // Primary Play Button (Only way to start from menu)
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
                    color: Colors.black.withValues(alpha: _theme.isLight ? 0.2 : 0.45),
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
          const SizedBox(height: 12),
          // Shop & Stats pills (44px tall touch targets)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _menuPillButton(
                Icons.auto_awesome_outlined,
                'MAĞAZA',
                _openShopSheet,
              ),
              const SizedBox(width: 12),
              _menuPillButton(
                Icons.bar_chart_rounded,
                'İSTATİSTİK',
                _openStatsSheet,
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Free Light / Dark Mode Switch
          _buildLightDarkSwitch(),
          const SizedBox(height: 12),
          Text(
            _theme.name.toUpperCase(),
            style: TextStyle(
              color: _theme.ink.withValues(alpha: 0.55),
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 2.0,
            ),
          ),
          const SizedBox(height: 4),
          _buildThemeSelector(),
          const SizedBox(height: 6),
        ],
      ),
    );
  }

  Widget _buildLightDarkSwitch() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggleDarkMode,
      child: Container(
        height: 40,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: _theme.surface.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _theme.ink.withValues(alpha: 0.14)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _modeSegment(
              label: 'Aydınlık',
              icon: Icons.light_mode_outlined,
              active: !_isDarkMode,
            ),
            _modeSegment(
              label: 'Karanlık',
              icon: Icons.dark_mode_outlined,
              active: _isDarkMode,
            ),
          ],
        ),
      ),
    );
  }

  Widget _modeSegment({
    required String label,
    required IconData icon,
    required bool active,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: active ? _theme.nodeBody : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: active
                ? _theme.accent
                : _theme.ink.withValues(alpha: 0.55),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: active
                  ? const Color(0xFFF7F5F0)
                  : _theme.ink.withValues(alpha: 0.6),
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuPillButton(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: _theme.surface.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: _theme.ink.withValues(alpha: 0.15)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: _theme.isLight ? 0.05 : 0.25),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: _theme.accent, size: 16),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: _theme.ink,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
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
        final t = gameThemes[i].resolved(_isDarkMode);
        final unlocked = t.isUnlocked(_engine.bestScore, _engine.totalShards);
        final selected = i == _selectedThemeIdx;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _selectTheme(i),
          child: SizedBox(
            width: 50,
            height: 48,
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? _theme.primary
                        : _theme.ink.withValues(alpha: 0.22),
                    width: selected ? 2.2 : 1.0,
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [t.bgTop, t.nodeBody, t.primary],
                          stops: const [0.0, 0.55, 1.0],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                    if (!unlocked)
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.black.withValues(alpha: 0.58),
                        ),
                        child: const Icon(
                          Icons.lock_rounded,
                          color: Colors.white,
                          size: 13,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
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
              color: Colors.black.withValues(alpha: _theme.isLight ? 0.14 : 0.45),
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
                _statCol('EN İYİ', '${_engine.bestScore}', _theme.ink),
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
                    '10 ♦ İLE DEVAM ET',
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
            // Primary Restart button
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
            // Clear, easy-to-tap Return to Main Menu button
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

  void _openShopSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: _theme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final p = _engine.profile;
            return Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 16, 22),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'MAĞAZA',
                          style: TextStyle(
                            color: _theme.ink,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2.2,
                          ),
                        ),
                        const Spacer(),
                        Icon(Icons.diamond_rounded,
                            color: _theme.gold, size: 18),
                        const SizedBox(width: 4),
                        Text(
                          '${_engine.totalShards}',
                          style: TextStyle(
                            color: _theme.ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => Navigator.of(ctx).pop(),
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: Icon(Icons.close_rounded,
                                color: _theme.ink.withValues(alpha: 0.7),
                                size: 22),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'KÜRE ŞEKİLLERİ',
                      style: TextStyle(
                        color: _theme.accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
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
                        color: _theme.accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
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
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 50),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? _theme.primary.withValues(alpha: 0.10)
              : _theme.ink.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? _theme.primary
                : _theme.ink.withValues(alpha: 0.1),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: TextStyle(
                color: _theme.ink,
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
              Text(
                'KULLAN',
                style: TextStyle(
                  color: _theme.ink.withValues(alpha: 0.65),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              )
            else
              Text(
                '$cost ♦',
                style: TextStyle(
                  color: canAfford
                      ? _theme.gold
                      : _theme.ink.withValues(alpha: 0.35),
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
      backgroundColor: _theme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(22, 16, 16, 22),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'İSTATİSTİKLER',
                      style: TextStyle(
                        color: _theme.ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2.2,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.of(ctx).pop(),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(Icons.close_rounded,
                            color: _theme.ink.withValues(alpha: 0.7), size: 22),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _statRow('Toplam Oyun', '${p.totalGames}'),
                _statRow('Toplam Fırlatma', '${p.totalLaunches}'),
                _statRow('En Uzun Kombo', 'x${p.allTimeMaxCombo}'),
                _statRow('Kırılan Lazer Kalkanı', '${p.totalShieldsSmashed}'),
                _statRow('Kıl Payı / Son Anda', '${p.totalCloseCalls}'),
                const SizedBox(height: 16),
                Text(
                  'EN YÜKSEK 5 SKOR',
                  style: TextStyle(
                    color: _theme.accent,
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
                      color: _theme.ink.withValues(alpha: 0.5),
                      fontSize: 13,
                    ),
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
            style: TextStyle(
              color: _theme.ink.withValues(alpha: 0.7),
              fontSize: 13,
            ),
          ),
          Text(
            val,
            style: TextStyle(
              color: _theme.ink,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
