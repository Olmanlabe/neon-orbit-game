import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'game_engine.dart';
import 'game_painter.dart';
import 'native_bridge.dart';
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
    with SingleTickerProviderStateMixin {
  late final GameEngine _engine;
  late final Ticker _ticker;
  Duration? _lastElapsed;
  int _selectedThemeIdx = 0;
  bool _muted = false;

  GameTheme get _theme => gameThemes[_selectedThemeIdx];

  @override
  void initState() {
    super.initState();
    _engine = GameEngine();
    _engine.onStateChanged = () {
      if (mounted) setState(() {});
    };
    _loadPrefs();
    _ticker = createTicker(_onTick)..start();
  }

  Future<void> _loadPrefs() async {
    final best = await NativeBridge.getInt('best_score');
    final shards = await NativeBridge.getInt('total_shards');
    final themeIdx = await NativeBridge.getInt('theme_idx');
    final muted = await NativeBridge.getBool('muted');
    if (!mounted) return;
    setState(() {
      _engine.bestScore = best;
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
      if (!_muted) NativeBridge.playSound('shard');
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

  Widget _buildTopHud() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Best & Shards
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
          // Score + Fever bar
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
          // Mute button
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        children: [
          const SizedBox(height: 24),
          Text(
            'NEON ORBIT',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 42,
              fontWeight: FontWeight.w900,
              letterSpacing: 3.0,
              shadows: [
                Shadow(color: _theme.primary, blurRadius: 24),
                Shadow(color: _theme.secondary, blurRadius: 40),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'TEK DOKUNUŞLA YÜKSEL',
            style: TextStyle(
              color: _theme.primary,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              letterSpacing: 3.2,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _theme.primary.withValues(alpha: 0.3)),
            ),
            child: Text(
              'Doğru anda dokun ve bir sonraki yörüngeye fırlat!\nMerkeze inerek Kombo & Aşırı Yük biriktir.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: 22),
          // Play button
          GestureDetector(
            onTap: () => _engine.startGame(),
            child: Container(
              width: 210,
              height: 58,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [_theme.primary, _theme.secondary],
                ),
                borderRadius: BorderRadius.circular(30),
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
          const SizedBox(height: 26),
          Text(
            'TEMALAR',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 2.0,
            ),
          ),
          const SizedBox(height: 10),
          _buildThemeSelector(),
          const SizedBox(height: 16),
        ],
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
                  width: 38,
                  height: 38,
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
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withValues(alpha: 0.68),
                    ),
                    child: const Icon(
                      Icons.lock_rounded,
                      color: Colors.white70,
                      size: 16,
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
        margin: const EdgeInsets.symmetric(horizontal: 28),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: _theme.bgBottom.withValues(alpha: 0.92),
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
                fontSize: 28,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.0,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _statCol('SKOR', '${_engine.score}', _theme.primary),
                _statCol('EN İYİ', '${_engine.bestScore}', _theme.gold),
                _statCol('MAKS KOMBO', 'x${_engine.maxCombo}', _theme.secondary),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              '+${_engine.runShards} Kristal Toplandı',
              style: TextStyle(
                color: _theme.gold.withValues(alpha: 0.9),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 22),
            GestureDetector(
              onTap: () {
                if (_engine.gameOverCooldown <= 0) {
                  _engine.startGame();
                }
              },
              child: Container(
                width: double.infinity,
                height: 52,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_theme.primary, _theme.secondary],
                  ),
                  borderRadius: BorderRadius.circular(26),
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
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () {
                setState(() {
                  _engine.resetWorld(toMenu: true);
                });
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 14),
                child: Text(
                  'ANA MENÜ & TEMALAR',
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
}
