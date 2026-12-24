import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'game_engine.dart';
import 'game_painter.dart';
import 'intro_overlay.dart';
import 'native_bridge.dart';
import 'patch_notes.dart';
import 'score_card_share.dart';
import 'shop_screen.dart';
import 'skins_missions.dart';
import 'stats_screen.dart';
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
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final GameEngine _engine;
  late final Ticker _ticker;
  late final AnimationController _menuVeilCtrl;
  late final AnimationController _pausePopupCtrl;
  late final AnimationController _countdownCtrl;
  late final AnimationController _bannerCtrl;
  final ValueNotifier<int> _frameTick = ValueNotifier<int>(0);
  final ValueNotifier<int> _blurCanvasTick = ValueNotifier<int>(0);
  final ValueNotifier<int> _hudTick = ValueNotifier<int>(0);
  Duration? _lastElapsed;
  double _hudAccum = 0.0;
  double _menuAccum = 0.0;
  int _lastHudScore = -1;
  int _lastHudCombo = -1;
  int _lastHudShards = -1;
  bool _lastHudFever = false;
  bool _lastHudShield = false;
  int _selectedThemeIdx = 0;
  bool _isDarkMode = false;
  bool _sfxEnabled = true;
  bool _musicEnabled = true;
  bool _hapticsEnabled = true;
  bool _sensitiveAim = false;
  bool _pausedOverlay = false;
  bool _showPausePopup = false;
  int _countdownValue = 0;
  int _countdownToken = 0;
  final List<({String tag, String title, int reward})> _bannerQueue = [];
  ({String tag, String title, int reward})? _activeBanner;
  bool _bannerRunning = false;
  bool _showIntro = true;
  double _introReveal = 0.0;
  bool _tutorialDone = true;
  bool _showTutorialPrompt = false;
  bool _sharingCard = false;
  int _dailyStreak = 0;
  int _pendingStreakDay = 0;
  int _pendingStreakReward = 0;
  bool _showDailyReward = false;
  int? _pendingChallengeSeed;
  int? _pendingChallengeTarget;

  static String _isoDate(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  static int _rewardForDay(int day) {
    const rewards = [15, 20, 25, 30, 40, 50, 60];
    return rewards[(day - 1).clamp(0, rewards.length - 1)];
  }

  GameTheme get _theme => gameThemes[_selectedThemeIdx].resolved(_isDarkMode);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    try {
      final qp = Uri.base.queryParameters;
      final s = int.tryParse(qp['seed'] ?? '');
      final tgt = int.tryParse(qp['target'] ?? '');
      if (s != null && s > 0 && tgt != null && tgt > 0) {
        _pendingChallengeSeed = s;
        _pendingChallengeTarget = tgt;
      }
    } catch (_) {}
    _menuVeilCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      value: 1.0,
    );
    _pausePopupCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      reverseDuration: const Duration(milliseconds: 190),
    );
    _countdownCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _bannerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
      reverseDuration: const Duration(milliseconds: 220),
    );
    _engine = GameEngine();
    _engine.onHudChanged = () {
      _hudTick.value++;
    };
    _engine.onBannerNotification = _enqueueBanner;
    _engine.onStateChanged = () {
      if (!mounted) return;
      if (_engine.state == GameState.playing) {
        // Freeze the cached frosted veil texture and hardware-fade it out smoothly
        _menuVeilCtrl.reverse();
      } else {
        _blurCanvasTick.value++;
        _menuVeilCtrl.forward();
      }
      setState(() {});
      _hudTick.value++;
      _frameTick.value++;
    };
    _loadPrefs();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      NativeBridge.stopMusic();
      if (_engine.state == GameState.playing &&
          !_engine.isTutorial &&
          !_showPausePopup &&
          _countdownValue == 0) {
        _openPausePopup(silent: true);
      }
    } else if (_engine.state == GameState.playing &&
        _musicEnabled &&
        !_pausedOverlay) {
      NativeBridge.startMusic();
    }
  }

  Future<void> _loadPrefs() async {
    final best = await NativeBridge.getInt('best_score');
    final dailyBest =
        await NativeBridge.getInt('daily_best_${GameEngine.todayDateKey}');
    final sprintBest = await NativeBridge.getInt('sprint_best');
    final hardcoreBest = await NativeBridge.getInt('hardcore_best');
    final bestH = await NativeBridge.getInt('best_height');
    final shards = await NativeBridge.getInt('total_shards');
    final themeIdx = await NativeBridge.getInt('theme_idx');
    final darkMode = await NativeBridge.getBool('dark_mode');
    final sensitiveAim = await NativeBridge.getBool('sensitive_aim');
    final tutDone = await NativeBridge.getBool('tutorial_done');
    final savedStreak = await NativeBridge.getInt('daily_streak');
    final lastDate = await NativeBridge.getString('last_streak_date');
    final lastScore = await NativeBridge.getInt('last_run_score');
    final lastCombo = await NativeBridge.getInt('last_run_combo');
    final lastBest = await NativeBridge.getInt('last_run_best');
    final lastNewBest = await NativeBridge.getBool('last_run_new_best');
    final lastModeIdx = await NativeBridge.getInt('last_run_mode');
    final lastTitle = await NativeBridge.getString('last_run_title',
        defaultValue: 'Yörünge Kâşifi');
    await _engine.profile.load();

    final now = DateTime.now();
    final today = _isoDate(now);
    final yesterday = _isoDate(now.subtract(const Duration(days: 1)));
    int pendingDay = 0;
    int pendingReward = 0;
    if (lastDate != today) {
      pendingDay = (lastDate == yesterday) ? (savedStreak + 1) : 1;
      pendingReward = _rewardForDay(pendingDay);
    }

    if (!mounted) return;
    setState(() {
      _engine.bestScore = best;
      _engine.dailyBest = dailyBest;
      _engine.sprintBest = sprintBest;
      _engine.hardcoreBest = hardcoreBest;
      _engine.bestHeight = bestH.toDouble();
      _engine.totalShards = shards;
      _engine.lastRunScore = lastScore;
      _engine.lastRunMaxCombo = lastCombo;
      _engine.lastRunBest = lastBest;
      _engine.lastRunIsNewBest = lastNewBest;
      _engine.lastRunMode =
          GameMode.values[lastModeIdx.clamp(0, GameMode.values.length - 1)];
      _engine.lastRunTitle =
          lastTitle.isNotEmpty ? lastTitle : 'Yörünge Kâşifi';
      _engine.sensitiveAim = sensitiveAim;
      _selectedThemeIdx = themeIdx.clamp(0, gameThemes.length - 1);
      _engine.activeThemeIdx = _selectedThemeIdx;
      _isDarkMode = darkMode;
      _sensitiveAim = sensitiveAim;
      _sfxEnabled = NativeBridge.sfxEnabled;
      _musicEnabled = NativeBridge.musicEnabled;
      _hapticsEnabled = NativeBridge.hapticsEnabled;
      _tutorialDone = tutDone;
      _dailyStreak = savedStreak;
      _pendingStreakDay = pendingDay;
      _pendingStreakReward = pendingReward;
    });
    NativeBridge.setAudioProfile(_theme.audioProfile);
    _hudTick.value++;
    _frameTick.value++;
    _blurCanvasTick.value++;
  }

  void _onTick(Duration elapsed) {
    final prev = _lastElapsed;
    _lastElapsed = elapsed;
    if (prev == null || _pausedOverlay) return;
    final dt = (elapsed - prev).inMicroseconds / 1000000.0;
    _engine.update(dt, _theme);

    if (_engine.state == GameState.playing) {
      // Pure sharp canvas repaint at native 60/120fps (zero blur & zero widget rebuilds!)
      _frameTick.value++;
      _hudAccum += dt;
      final hudChanged = _engine.score != _lastHudScore ||
          _engine.combo != _lastHudCombo ||
          _engine.totalShards != _lastHudShards ||
          _engine.isFever != _lastHudFever ||
          _engine.hasShield != _lastHudShield;
      if (hudChanged || _hudAccum >= 0.05) {
        _hudAccum = 0.0;
        _lastHudScore = _engine.score;
        _lastHudCombo = _engine.combo;
        _lastHudShards = _engine.totalShards;
        _lastHudFever = _engine.isFever;
        _lastHudShield = _engine.hasShield;
        _hudTick.value++;
      }
    } else {
      // Smooth 30fps ambient background behind top/bottom frosted veil
      _menuAccum += dt;
      if (_menuAccum >= 1.0 / 30.0) {
        _menuAccum = 0.0;
        _frameTick.value++;
        _blurCanvasTick.value++;
      }
    }
  }

  void _toggleDarkMode() {
    setState(() {
      _isDarkMode = !_isDarkMode;
      NativeBridge.setBool('dark_mode', _isDarkMode);
      NativeBridge.playSound('shard');
      NativeBridge.hapticLight();
    });
    _frameTick.value++;
    _hudTick.value++;
    _blurCanvasTick.value++;
  }

  void _openPausePopup({bool silent = false}) {
    if (_engine.state != GameState.playing ||
        _showPausePopup ||
        _countdownValue > 0) {
      return;
    }
    _engine.isAiming = false;
    NativeBridge.stopMusic();
    if (!silent) {
      NativeBridge.playSound('shard');
      NativeBridge.hapticLight();
    }
    setState(() {
      _pausedOverlay = true;
      _showPausePopup = true;
    });
    _pausePopupCtrl.forward(from: 0.0);
  }

  Future<void> _startResumeCountdown() async {
    final token = ++_countdownToken;
    setState(() {
      _pausedOverlay = true;
    });

    for (final step in const [3, 2, 1]) {
      if (!mounted ||
          token != _countdownToken ||
          _engine.state != GameState.playing) {
        return;
      }
      setState(() => _countdownValue = step);
      NativeBridge.playSound('aim_tick');
      NativeBridge.hapticLight();
      await _countdownCtrl.forward(from: 0.0);
    }

    if (!mounted ||
        token != _countdownToken ||
        _engine.state != GameState.playing) {
      return;
    }
    NativeBridge.playSound('capture');
    NativeBridge.hapticMedium();
    setState(() {
      _countdownValue = 0;
      _pausedOverlay = false;
      _lastElapsed = null;
    });
    if (_musicEnabled) {
      NativeBridge.startMusic();
    }
  }

  Future<void> _resumeWithCountdown() async {
    if (!_showPausePopup) return;
    NativeBridge.playSound('shard');
    NativeBridge.hapticLight();
    await _pausePopupCtrl.reverse();
    if (!mounted || _engine.state != GameState.playing) return;
    setState(() {
      _showPausePopup = false;
      _pausedOverlay = true;
    });
    await _startResumeCountdown();
  }

  Future<void> _reviveWithCountdown() async {
    if (!_engine.canRevive()) return;
    _engine.revive(_theme);
    NativeBridge.stopMusic();
    _frameTick.value++;
    _hudTick.value++;
    await _startResumeCountdown();
  }

  Future<void> _quitToMenuFromPause() async {
    _countdownToken++;
    await _pausePopupCtrl.reverse();
    if (!mounted) return;
    setState(() {
      _showPausePopup = false;
      _countdownValue = 0;
      _pausedOverlay = false;
      _lastElapsed = null;
    });
    _engine.abandonRunToMenu();
  }

  Future<void> _restartFromPause() async {
    _countdownToken++;
    await _pausePopupCtrl.reverse();
    if (!mounted) return;
    setState(() {
      _showPausePopup = false;
      _countdownValue = 0;
      _pausedOverlay = false;
      _lastElapsed = null;
    });
    _engine.startGame();
  }

  void _toggleSfx() {
    setState(() {
      _sfxEnabled = !_sfxEnabled;
      NativeBridge.sfxEnabled = _sfxEnabled;
      NativeBridge.setBool('sfx_enabled', _sfxEnabled);
      if (_sfxEnabled) {
        NativeBridge.playSound('shard');
      }
      NativeBridge.hapticLight();
    });
  }

  void _toggleMusic() {
    setState(() {
      _musicEnabled = !_musicEnabled;
      NativeBridge.musicEnabled = _musicEnabled;
      NativeBridge.setBool('music_enabled', _musicEnabled);
      if (!_musicEnabled) {
        NativeBridge.stopMusic();
      } else if (_engine.state == GameState.playing && !_pausedOverlay) {
        NativeBridge.startMusic();
      }
      NativeBridge.hapticLight();
    });
  }

  void _toggleHaptics() {
    setState(() {
      _hapticsEnabled = !_hapticsEnabled;
      NativeBridge.hapticsEnabled = _hapticsEnabled;
      NativeBridge.setBool('haptics_enabled', _hapticsEnabled);
      if (_hapticsEnabled) {
        NativeBridge.hapticLight();
      }
    });
  }

  void _toggleQuickAudio() {
    final nextOn = !(_sfxEnabled || _musicEnabled);
    setState(() {
      _sfxEnabled = nextOn;
      _musicEnabled = nextOn;
      NativeBridge.sfxEnabled = nextOn;
      NativeBridge.musicEnabled = nextOn;
      NativeBridge.setBool('sfx_enabled', nextOn);
      NativeBridge.setBool('music_enabled', nextOn);
      if (!nextOn) {
        NativeBridge.stopMusic();
      } else {
        NativeBridge.playSound('shard');
      }
      NativeBridge.hapticLight();
    });
  }

  void _toggleSensitiveAim() {
    setState(() {
      _sensitiveAim = !_sensitiveAim;
      _engine.sensitiveAim = _sensitiveAim;
      NativeBridge.setBool('sensitive_aim', _sensitiveAim);
      NativeBridge.playSound('shard');
      NativeBridge.hapticLight();
    });
  }

  void _enqueueBanner(String tag, String title, int reward) {
    _bannerQueue.add((tag: tag, title: title, reward: reward));
    if (!_bannerRunning) {
      _processBannerQueue();
    }
  }

  Future<void> _processBannerQueue() async {
    _bannerRunning = true;
    while (_bannerQueue.isNotEmpty && mounted) {
      final next = _bannerQueue.removeAt(0);
      setState(() => _activeBanner = next);
      await _bannerCtrl.forward(from: 0.0);
      await Future.delayed(const Duration(milliseconds: 2200));
      if (!mounted) break;
      await _bannerCtrl.reverse();
    }
    if (mounted) {
      setState(() {
        _activeBanner = null;
        _bannerRunning = false;
      });
    } else {
      _bannerRunning = false;
    }
  }

  static const String _devPassword = 'ORB7492';
  int _snapThemeIdx = 0;
  int _snapSkinIdx = 0;
  int _snapTrailIdx = 0;
  int _snapNodeIdx = 0;
  int _snapImpactIdx = 0;

  void _enterDevMode() {
    final p = _engine.profile;
    _snapThemeIdx = _selectedThemeIdx;
    _snapSkinIdx = p.selectedSkinIdx;
    _snapTrailIdx = p.selectedTrailIdx;
    _snapNodeIdx = p.selectedNodeIdx;
    _snapImpactIdx = p.selectedImpactIdx;
    setState(() {
      _engine.devMode = true;
    });
    _hudTick.value++;
    _frameTick.value++;
    _blurCanvasTick.value++;
    NativeBridge.playSound('unlock');
    NativeBridge.hapticMedium();
  }

  void _exitDevMode() {
    final p = _engine.profile;
    setState(() {
      _engine.devMode = false;
      _selectedThemeIdx = _snapThemeIdx;
      _engine.activeThemeIdx = _selectedThemeIdx;
      p.selectedSkinIdx = _snapSkinIdx;
      p.selectedTrailIdx = _snapTrailIdx;
      p.selectedNodeIdx = _snapNodeIdx;
      p.selectedImpactIdx = _snapImpactIdx;
      if (_engine.state != GameState.menu) {
        NativeBridge.stopMusic();
        _engine.resetWorld(toMenu: true);
        _menuVeilCtrl.forward();
      }
    });
    NativeBridge.setAudioProfile(_theme.audioProfile);
    _hudTick.value++;
    _frameTick.value++;
    _blurCanvasTick.value++;
    NativeBridge.playSound('shard');
    NativeBridge.hapticLight();
  }

  Future<bool> _promptDevPassword(BuildContext parentCtx) async {
    final ctrl = TextEditingController();
    String? errorMsg;
    bool unlocked = false;

    await showGeneralDialog(
      context: parentCtx,
      barrierDismissible: true,
      barrierLabel: 'Geliştirici Şifresi',
      barrierColor: Colors.black.withValues(alpha: _theme.isLight ? 0.32 : 0.62),
      transitionDuration: const Duration(milliseconds: 210),
      pageBuilder: (_, _, _) => const SizedBox.shrink(),
      transitionBuilder: (ctx, anim, _, _) {
        final fade = CurvedAnimation(parent: anim, curve: Curves.easeOut);
        final scale = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );
        final t = _theme;
        return FadeTransition(
          opacity: fade,
          child: Center(
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1.0).animate(scale),
              child: StatefulBuilder(
                builder: (ctx, setDlgState) {
                  void verify() {
                    final entered = ctrl.text.trim().toUpperCase();
                    if (entered == _devPassword) {
                      unlocked = true;
                      Navigator.of(ctx).pop();
                    } else {
                      NativeBridge.hapticLight();
                      setDlgState(() {
                        errorMsg = 'Hatalı şifre.';
                      });
                    }
                  }

                  return Material(
                    color: Colors.transparent,
                    child: Container(
                      width: MediaQuery.of(ctx).size.width - 48,
                      constraints: const BoxConstraints(maxWidth: 340),
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                      decoration: BoxDecoration(
                        color: t.surface,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: t.ink.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Geliştirici Modu',
                                style: TextStyle(
                                  color: t.ink,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Spacer(),
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => Navigator.of(ctx).pop(),
                                child: SizedBox(
                                  width: 36,
                                  height: 36,
                                  child: Icon(
                                    Icons.close_rounded,
                                    color: t.ink.withValues(alpha: 0.6),
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Bu modda tüm içerikler açılır ve skor/başarımlar kaydedilmez.',
                            style: TextStyle(
                              color: t.ink.withValues(alpha: 0.55),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: ctrl,
                            autofocus: true,
                            obscureText: true,
                            textCapitalization: TextCapitalization.characters,
                            style: TextStyle(
                              color: t.ink,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2.0,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Şifre',
                              hintStyle: TextStyle(
                                color: t.ink.withValues(alpha: 0.35),
                                letterSpacing: 0.5,
                                fontWeight: FontWeight.w500,
                              ),
                              filled: true,
                              fillColor: t.ink.withValues(alpha: 0.05),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 13,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            onSubmitted: (_) => verify(),
                          ),
                          if (errorMsg != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              errorMsg!,
                              style: TextStyle(
                                color: t.danger,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: verify,
                            child: Container(
                              width: double.infinity,
                              height: 46,
                              decoration: BoxDecoration(
                                color: t.nodeBody,
                                borderRadius: BorderRadius.circular(23),
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                'GİRİŞ YAP',
                                style: TextStyle(
                                  color: Color(0xFFF7F5F0),
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.8,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
    ctrl.dispose();
    return unlocked;
  }

  Future<void> _applySelectiveReset({
    required bool resetCurrency,
    required bool resetCosmetics,
    required bool resetAchievements,
    required bool resetRecords,
    required bool resetPromos,
  }) async {
    final p = _engine.profile;

    if (resetCurrency) {
      _engine.totalShards = 0;
      await NativeBridge.setInt('total_shards', 0);
    }

    if (resetCosmetics) {
      p.unlockedThemes = {0};
      p.unlockedSkins = {0};
      p.unlockedTrails = {0};
      p.unlockedNodes = {0};
      p.unlockedImpacts = {0};
      p.polishedThemes = {};
      p.polishedSkins = {};
      p.polishedTrails = {};
      p.polishedNodes = {};
      p.polishedImpacts = {};
      p.selectedSkinIdx = 0;
      p.selectedTrailIdx = 0;
      p.selectedNodeIdx = 0;
      p.selectedImpactIdx = 0;
      _selectedThemeIdx = 0;
      _engine.activeThemeIdx = 0;
      _snapThemeIdx = 0;
      _snapSkinIdx = 0;
      _snapTrailIdx = 0;
      _snapNodeIdx = 0;
      _snapImpactIdx = 0;
      await NativeBridge.setString('unlocked_themes', '0');
      await NativeBridge.setString('unlocked_skins', '0');
      await NativeBridge.setString('unlocked_trails', '0');
      await NativeBridge.setString('unlocked_nodes', '0');
      await NativeBridge.setString('unlocked_impacts', '0');
      await NativeBridge.setString('polished_themes', '');
      await NativeBridge.setString('polished_skins', '');
      await NativeBridge.setString('polished_trails', '');
      await NativeBridge.setString('polished_nodes', '');
      await NativeBridge.setString('polished_impacts', '');
      await NativeBridge.setInt('theme_idx', 0);
      NativeBridge.setAudioProfile(_theme.audioProfile);
      await NativeBridge.setInt('selected_skin', 0);
      await NativeBridge.setInt('selected_trail', 0);
      await NativeBridge.setInt('selected_node', 0);
      await NativeBridge.setInt('selected_impact', 0);
    }

    if (resetAchievements) {
      p.unlockedBadges = {};
      p.missionIndex = 0;
      p.missionProgress = 0;
      await NativeBridge.setString('unlocked_badges', '');
      await NativeBridge.setInt('mission_idx', 0);
      await NativeBridge.setInt('mission_prog', 0);
    }

    if (resetRecords) {
      _engine.bestScore = 0;
      _engine.dailyBest = 0;
      _engine.sprintBest = 0;
      _engine.hardcoreBest = 0;
      _engine.bestHeight = 0.0;
      p.totalGames = 0;
      p.totalLaunches = 0;
      p.totalShieldsSmashed = 0;
      p.totalCloseCalls = 0;
      p.totalSlingshots = 0;
      p.allTimeMaxCombo = 0;
      p.topScores = [];
      p.recentScores = [];
      await NativeBridge.setInt('best_score', 0);
      await NativeBridge.setInt('daily_best_${GameEngine.todayDateKey}', 0);
      await NativeBridge.setInt('sprint_best', 0);
      await NativeBridge.setInt('hardcore_best', 0);
      await NativeBridge.setInt('best_height', 0);
      await p.saveStats();
    }

    if (resetPromos) {
      p.redeemedPromos = {};
      await NativeBridge.setString('redeemed_promos', '');
    }

    if (!mounted) return;
    setState(() {});
    _hudTick.value++;
    _frameTick.value++;
    _blurCanvasTick.value++;
    NativeBridge.playSound('shatter');
    NativeBridge.hapticMedium();
  }

  Future<void> _openResetProgressDialog(BuildContext parentCtx) async {
    NativeBridge.playSound('shard');
    NativeBridge.hapticLight();

    bool rCurrency = false;
    bool rCosmetics = false;
    bool rAchievements = false;
    bool rRecords = false;
    bool rPromos = false;
    String? doneMsg;

    await showGeneralDialog(
      context: parentCtx,
      barrierDismissible: true,
      barrierLabel: 'İlerlemeyi Sıfırla',
      barrierColor: Colors.black.withValues(alpha: _theme.isLight ? 0.34 : 0.64),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, _, _) => const SizedBox.shrink(),
      transitionBuilder: (ctx, anim, _, _) {
        final fade = CurvedAnimation(parent: anim, curve: Curves.easeOut);
        final scale = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );
        final t = _theme;
        return FadeTransition(
          opacity: fade,
          child: Center(
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1.0).animate(scale),
              child: StatefulBuilder(
                builder: (ctx, setDlgState) {
                  final allSelected = rCurrency &&
                      rCosmetics &&
                      rAchievements &&
                      rRecords &&
                      rPromos;
                  final anySelected = rCurrency ||
                      rCosmetics ||
                      rAchievements ||
                      rRecords ||
                      rPromos;

                  Widget optionRow({
                    required String title,
                    required String subtitle,
                    required bool value,
                    required VoidCallback onTap,
                    bool isAll = false,
                  }) {
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        NativeBridge.hapticLight();
                        setDlgState(() {
                          doneMsg = null;
                          onTap();
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        child: Row(
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: value
                                    ? (isAll ? t.danger : t.primary)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(
                                  color: value
                                      ? (isAll ? t.danger : t.primary)
                                      : t.ink.withValues(alpha: 0.28),
                                  width: 1.6,
                                ),
                              ),
                              child: value
                                  ? const Icon(
                                      Icons.check_rounded,
                                      size: 15,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: TextStyle(
                                      color: isAll ? t.danger : t.ink,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    subtitle,
                                    style: TextStyle(
                                      color: t.ink.withValues(alpha: 0.48),
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return Material(
                    color: Colors.transparent,
                    child: Container(
                      width: MediaQuery.of(ctx).size.width - 44,
                      constraints: const BoxConstraints(maxWidth: 365),
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                      decoration: BoxDecoration(
                        color: t.surface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: t.ink.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'İlerlemeyi Sıfırla',
                                style: TextStyle(
                                  color: t.ink,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Spacer(),
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => Navigator.of(ctx).pop(),
                                child: SizedBox(
                                  width: 36,
                                  height: 36,
                                  child: Icon(
                                    Icons.close_rounded,
                                    color: t.ink.withValues(alpha: 0.6),
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Ana oyunda sıfırlamak istediğin kayıtları seç.',
                            style: TextStyle(
                              color: t.ink.withValues(alpha: 0.52),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 10),
                          optionRow(
                            title: 'Sadece Para (Elmaslar)',
                            subtitle: 'Elmas bakiyesini 0 yapar',
                            value: rCurrency,
                            onTap: () => rCurrency = !rCurrency,
                          ),
                          optionRow(
                            title: 'Sadece Kozmetikler',
                            subtitle: 'Tema, küre, kuyruk, düğüm ve efektleri kilitler',
                            value: rCosmetics,
                            onTap: () => rCosmetics = !rCosmetics,
                          ),
                          optionRow(
                            title: 'Sadece Başarımlar',
                            subtitle: 'Ustalık rozetlerini ve görev ilerlemesini siler',
                            value: rAchievements,
                            onTap: () => rAchievements = !rAchievements,
                          ),
                          optionRow(
                            title: 'Sadece Rekorlar',
                            subtitle: 'En iyi skorları ve kariyer istatistiklerini sıfırlar',
                            value: rRecords,
                            onTap: () => rRecords = !rRecords,
                          ),
                          optionRow(
                            title: 'Promosyon Kodları',
                            subtitle: 'Kullanılmış kodları tekrar kullanılabilir yapar',
                            value: rPromos,
                            onTap: () => rPromos = !rPromos,
                          ),
                          Divider(
                            height: 14,
                            color: t.ink.withValues(alpha: 0.10),
                          ),
                          optionRow(
                            title: 'Bütün Oyunu Sıfırla',
                            subtitle: 'Yukarıdaki tüm kayıtları tek seferde sıfırlar',
                            value: allSelected,
                            isAll: true,
                            onTap: () {
                              final next = !allSelected;
                              rCurrency = next;
                              rCosmetics = next;
                              rAchievements = next;
                              rRecords = next;
                              rPromos = next;
                            },
                          ),
                          if (doneMsg != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              doneMsg!,
                              style: TextStyle(
                                color: t.gold,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: !anySelected
                                ? null
                                : () async {
                                    await _applySelectiveReset(
                                      resetCurrency: rCurrency,
                                      resetCosmetics: rCosmetics,
                                      resetAchievements: rAchievements,
                                      resetRecords: rRecords,
                                      resetPromos: rPromos,
                                    );
                                    setDlgState(() {
                                      rCurrency = false;
                                      rCosmetics = false;
                                      rAchievements = false;
                                      rRecords = false;
                                      rPromos = false;
                                      doneMsg = 'Seçilen kayıtlar sıfırlandı.';
                                    });
                                  },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              width: double.infinity,
                              height: 46,
                              decoration: BoxDecoration(
                                color: anySelected
                                    ? t.danger
                                    : t.ink.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(23),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'SEÇİLENLERİ SIFIRLA',
                                style: TextStyle(
                                  color: anySelected
                                      ? Colors.white
                                      : t.ink.withValues(alpha: 0.35),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _selectTheme(int idx) async {
    if (_engine.devMode) {
      if (!mounted) return;
      setState(() {
        _selectedThemeIdx = idx;
        _engine.activeThemeIdx = idx;
        NativeBridge.setAudioProfile(_theme.audioProfile);
        NativeBridge.playSound('shard');
        NativeBridge.hapticLight();
      });
      _frameTick.value++;
      _blurCanvasTick.value++;
      return;
    }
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
      _engine.activeThemeIdx = idx;
      NativeBridge.setInt('theme_idx', idx);
      NativeBridge.setAudioProfile(_theme.audioProfile);
      NativeBridge.playSound(unlocked ? 'shard' : 'unlock');
      NativeBridge.hapticLight();
    });
    _frameTick.value++;
    _blurCanvasTick.value++;
  }

  Future<void> _openShopScreen() async {
    setState(() => _pausedOverlay = true);
    await Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => ShopScreen(
          engine: _engine,
          selectedThemeIdx: _selectedThemeIdx,
          isDarkMode: _isDarkMode,
          onSelectTheme: _selectTheme,
          onProfileUpdated: () {
            if (mounted) setState(() {});
          },
        ),
        transitionsBuilder: (_, anim, _, child) {
          final curve =
              CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curve,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(curve),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 260),
      ),
    );
    if (!mounted) return;
    setState(() {
      _pausedOverlay = false;
      _lastElapsed = null;
    });
  }

  Future<void> _openStatsScreen() async {
    setState(() => _pausedOverlay = true);
    await Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => StatsScreen(
          engine: _engine,
          theme: _theme,
        ),
        transitionsBuilder: (_, anim, _, child) {
          final curve =
              CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curve,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(curve),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 260),
      ),
    );
    if (!mounted) return;
    setState(() {
      _pausedOverlay = false;
      _lastElapsed = null;
    });
  }

  IconData _modeIcon(GameMode m) {
    switch (m) {
      case GameMode.classic:
        return Icons.all_inclusive_rounded;
      case GameMode.daily:
        return Icons.calendar_today_rounded;
      case GameMode.sprint:
        return Icons.timer_outlined;
      case GameMode.zen:
        return Icons.spa_outlined;
      case GameMode.hardcore:
        return Icons.local_fire_department_rounded;
    }
  }

  String _modeName(GameMode m) {
    switch (m) {
      case GameMode.classic:
        return 'Klasik';
      case GameMode.daily:
        return 'Günlük';
      case GameMode.sprint:
        return '60 sn Sprint';
      case GameMode.zen:
        return 'Zen';
      case GameMode.hardcore:
        return 'Usta 2x';
    }
  }

  Future<void> _openModeDialog() async {
    NativeBridge.playSound('shard');
    NativeBridge.hapticLight();

    await showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Mod Seç',
      barrierColor: Colors.black.withValues(alpha: _theme.isLight ? 0.28 : 0.56),
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (ctx, _, _) => const SizedBox.shrink(),
      transitionBuilder: (ctx, anim, _, _) {
        final scale = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );
        final fade = CurvedAnimation(parent: anim, curve: Curves.easeOut);
        final t = _theme;
        final modes = [
          (
            GameMode.classic,
            'Klasik',
            'Sonsuz tırmanış, artan zorluk ve yüksek skor',
            'En İyi ${_engine.bestScore}',
          ),
          (
            GameMode.daily,
            'Günlük',
            '${GameEngine.dailyRuleTitle(GameEngine.todayDailyRule)} · ${GameEngine.dailyRuleSubtitle(GameEngine.todayDailyRule)}',
            'Bugün ${_engine.dailyBest}',
          ),
          (
            GameMode.sprint,
            '60 sn Sprint',
            'Bir dakikada olabildiğince hızlı tırman',
            'En İyi ${_engine.sprintBest}',
          ),
          (
            GameMode.hardcore,
            'Usta (Hardcore)',
            'Dar & hızlı yörüngeler, dirilme yok · 2x puan & ♦',
            'En İyi ${_engine.hardcoreBest}',
          ),
          (
            GameMode.zen,
            'Zen',
            'Lazersiz, sakin ve akış odaklı pratik',
            'Rahat Mod',
          ),
        ];

        return FadeTransition(
          opacity: fade,
          child: Center(
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1.0).animate(scale),
              child: Material(
                  color: Colors.transparent,
                  child: Container(
                    width: MediaQuery.of(ctx).size.width - 44,
                    constraints: const BoxConstraints(maxWidth: 370),
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                    decoration: BoxDecoration(
                      color: t.surface.withValues(alpha: 0.97),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: t.ink.withValues(alpha: 0.09),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: t.isLight ? 0.14 : 0.52),
                          blurRadius: 36,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Oyun Modu',
                              style: TextStyle(
                                color: t.ink,
                                fontSize: 19,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.2,
                              ),
                            ),
                            const Spacer(),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => Navigator.of(ctx).pop(),
                              child: SizedBox(
                                width: 40,
                                height: 40,
                                child: Icon(
                                  Icons.close_rounded,
                                  color: t.ink.withValues(alpha: 0.6),
                                  size: 20,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ...modes.map((entry) {
                          final m = entry.$1;
                          final title = entry.$2;
                          final desc = entry.$3;
                          final meta = entry.$4;
                          final active = _engine.mode == m;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _ScaleTap(
                              onTap: () {
                                setState(() {
                                  _engine.mode = m;
                                  _engine.resetWorld(toMenu: true);
                                  NativeBridge.playSound('shard');
                                  NativeBridge.hapticLight();
                                });
                                Navigator.of(ctx).pop();
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOutCubic,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: active
                                      ? t.ink.withValues(
                                          alpha: t.isLight ? 0.065 : 0.09)
                                      : t.ink.withValues(alpha: 0.03),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: active
                                        ? t.primary.withValues(alpha: 0.55)
                                        : t.ink.withValues(alpha: 0.07),
                                    width: active ? 1.3 : 1.0,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: active
                                            ? t.primary.withValues(alpha: 0.16)
                                            : t.ink.withValues(alpha: 0.06),
                                      ),
                                      child: Icon(
                                        _modeIcon(m),
                                        size: 19,
                                        color: active
                                            ? t.primary
                                            : t.ink.withValues(alpha: 0.68),
                                      ),
                                    ),
                                    const SizedBox(width: 13),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  title,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: t.ink,
                                                    fontSize: 14.5,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                meta,
                                                style: TextStyle(
                                                  color: active
                                                      ? t.primary
                                                      : t.ink.withValues(
                                                          alpha: 0.48),
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            desc,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color:
                                                  t.ink.withValues(alpha: 0.56),
                                              fontSize: 11.5,
                                              height: 1.28,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
      },
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    NativeBridge.stopMusic();
    _ticker.dispose();
    _menuVeilCtrl.dispose();
    _pausePopupCtrl.dispose();
    _countdownCtrl.dispose();
    _bannerCtrl.dispose();
    _frameTick.dispose();
    _blurCanvasTick.dispose();
    _hudTick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    final uiReveal = _showIntro ? _introReveal : 1.0;

    final liveCanvas = RepaintBoundary(
      child: CustomPaint(
        painter: GamePainter(
          engine: _engine,
          theme: _theme,
          repaint: _frameTick,
        ),
        size: Size.infinite,
      ),
    );

    // Cached constant-sigma top & bottom frosted veil (transparent crystal-clear center!).
    // Driven by _blurCanvasTick (freezes immediately when OYNA is tapped so FadeTransition
    // only blends a static GPU texture from 1.0 -> 0.0 with ZERO blur cost!).
    final cachedFrostedVeil = RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (bounds) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.0, 0.24, 0.39, 0.62, 0.77, 1.0],
              colors: [
                Colors.white,
                Colors.white,
                Colors.transparent,
                Colors.transparent,
                Colors.white,
                Colors.white,
              ],
            ).createShader(bounds),
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(
                sigmaX: 5.2,
                sigmaY: 5.2,
                tileMode: TileMode.clamp,
              ),
              child: CustomPaint(
                painter: GamePainter(
                  engine: _engine,
                  theme: _theme,
                  repaint: _blurCanvasTick,
                ),
                size: Size.infinite,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.26, 0.42, 0.60, 0.78, 1.0],
                colors: [
                  _theme.bgTop.withValues(alpha: _theme.isLight ? 0.56 : 0.48),
                  _theme.bgTop.withValues(alpha: _theme.isLight ? 0.26 : 0.22),
                  Colors.transparent,
                  Colors.transparent,
                  _theme.bgBottom
                      .withValues(alpha: _theme.isLight ? 0.34 : 0.28),
                  _theme.bgBottom
                      .withValues(alpha: _theme.isLight ? 0.72 : 0.62),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_showPausePopup) {
          _resumeWithCountdown();
          return;
        }
        if (_countdownValue > 0) return;
        if (_engine.state == GameState.playing) {
          if (_engine.isTutorial) {
            setState(() => _engine.resetWorld(toMenu: true));
            _engine.onStateChanged?.call();
          } else {
            _openPausePopup();
          }
          return;
        }
        if (_engine.state == GameState.gameOver) {
          NativeBridge.playSound('shard');
          NativeBridge.hapticLight();
          setState(() => _engine.resetWorld(toMenu: true));
          return;
        }
        if (_showTutorialPrompt) {
          setState(() => _showTutorialPrompt = false);
          return;
        }
        if (_showDailyReward) {
          setState(() => _showDailyReward = false);
          return;
        }
        SystemNavigator.pop();
      },
      child: Scaffold(
      backgroundColor: _theme.bgTop,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Always-sharp native 60/120fps gameplay canvas
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: _engine.state == GameState.playing && !_pausedOverlay
                ? (d) =>
                    _engine.startAim(d.localPosition.dx, d.localPosition.dy)
                : null,
            onPanUpdate: _engine.state == GameState.playing && !_pausedOverlay
                ? (d) =>
                    _engine.updateAim(d.localPosition.dx, d.localPosition.dy)
                : null,
            onPanEnd: _engine.state == GameState.playing && !_pausedOverlay
                ? (_) => _engine.releaseAim(_theme)
                : null,
            onPanCancel: () => _engine.cancelAim(),
            child: liveCanvas,
          ),

          // 2. Hardware-faded top & bottom frosted veil (unmounts cleanly at 0.0 during gameplay!)
          AnimatedBuilder(
            animation: _menuVeilCtrl,
            child: cachedFrostedVeil,
            builder: (_, child) {
              final v = Curves.easeOutCubic.transform(_menuVeilCtrl.value);
              if (v <= 0.005) return const SizedBox.shrink();
              return IgnorePointer(
                child: Opacity(
                  opacity: v,
                  child: child,
                ),
              );
            },
          ),

          // Exact-coordinate "ORBELIS" title in Menu state (hidden until intro finishes
          // so the intro's gliding title hands off pixel-for-pixel with zero jump!)
          Positioned(
            top: topPad + kOrbelisTitleTopOffset,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, -0.18),
                      end: Offset.zero,
                    ).animate(anim),
                    child: child,
                  ),
                ),
                child: (_engine.state == GameState.menu && !_showIntro)
                    ? Column(
                        key: const ValueKey('menu_title'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'ORBELIS',
                            textAlign: TextAlign.center,
                            style: orbelisTitleStyle(color: _theme.ink),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 11, vertical: 3.5),
                            decoration: BoxDecoration(
                              color: _theme.surface.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: Color(_engine.currentCosmicRank.accentHex)
                                    .withValues(alpha: 0.42),
                                width: 0.9,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Color(
                                        _engine.currentCosmicRank.accentHex),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _engine.fullCosmicRankTitle.toUpperCase(),
                                  style: TextStyle(
                                    color: _theme.ink.withValues(alpha: 0.72),
                                    fontSize: 9.8,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.6,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    : const SizedBox.shrink(key: ValueKey('no_title')),
              ),
            ),
          ),

          // Editorial HUD & Controls (HUD updates scoped to _hudTick, zero full-tree rebuilds)
          Opacity(
            opacity: uiReveal,
            child: IgnorePointer(
              ignoring: _showIntro && uiReveal < 0.85,
              child: SafeArea(
                child: Column(
                  children: [
                    ValueListenableBuilder<int>(
                      valueListenable: _hudTick,
                      builder: (_, _, _) {
                        if (_engine.isTutorial) {
                          return _buildTutorialHud();
                        }
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildTopHud(),
                            if (_engine.state == GameState.playing)
                              _buildComboBanner(),
                            if (_engine.state == GameState.playing)
                              _buildActivePowerUps(),
                          ],
                        );
                      },
                    ),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: ScaleTransition(
                            scale: Tween<double>(begin: 0.96, end: 1.0)
                                .animate(anim),
                            child: child,
                          ),
                        ),
                        child: _engine.isTutorial && _engine.tutorialCompleted
                            ? KeyedSubtree(
                                key: const ValueKey('tutorial_done'),
                                child: _buildTutorialDoneOverlay(),
                              )
                            : (_engine.state == GameState.menu
                                ? KeyedSubtree(
                                    key: const ValueKey('menu_overlay'),
                                    child: _buildMenuOverlay(),
                                  )
                                : (_engine.state == GameState.gameOver
                                    ? KeyedSubtree(
                                        key: const ValueKey('gameover_overlay'),
                                        child: _buildGameOverOverlay(),
                                      )
                                    : const IgnorePointer(
                                        key: ValueKey('playing_empty'),
                                        child: SizedBox.expand(),
                                      ))),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Centered animated Pause Popup (in-game only)
          if (_showPausePopup && _engine.state == GameState.playing)
            _buildPausePopupOverlay(),

          // Animated 3-2-1 Resume Countdown overlay
          if (_countdownValue > 0 && _engine.state == GameState.playing)
            _buildCountdownOverlay(),

          // Sleek top slide-down Achievement & Mission unlock toast banner
          if (_activeBanner != null) _buildAchievementToastOverlay(topPad),

          // First-launch interactive Tutorial prompt (with "Tekrar Gösterme" option)
          if (_showTutorialPrompt && !_showIntro && _engine.state == GameState.menu)
            _buildTutorialPromptOverlay(),

          // Minimalist Daily Streak Reward card (shown once per day when tutorial is already done)
          if (_showDailyReward &&
              !_showTutorialPrompt &&
              !_showIntro &&
              _pendingChallengeSeed == null &&
              _engine.state == GameState.menu)
            _buildDailyRewardOverlay(),

          // Incoming Friend Challenge invite card (from shared Web link)
          if (_pendingChallengeSeed != null &&
              _pendingChallengeTarget != null &&
              !_showIntro &&
              _engine.state == GameState.menu)
            _buildChallengeInviteOverlay(),

          // Cinematic Launch Intro
          if (_showIntro)
            LaunchIntroOverlay(
              theme: _theme,
              onRevealProgress: (p) {
                if (mounted) {
                  setState(() => _introReveal = p);
                }
              },
              onFinished: () {
                if (mounted) {
                  setState(() {
                    _introReveal = 1.0;
                    _showIntro = false;
                    if (!_tutorialDone) {
                      _showTutorialPrompt = true;
                    } else if (_pendingStreakDay > 0) {
                      _showDailyReward = true;
                    }
                  });
                }
              },
            ),
        ],
      ),
      ),
    );
  }

  Future<void> _claimDailyReward() async {
    final day = _pendingStreakDay;
    final reward = _pendingStreakReward;
    if (day <= 0 || reward <= 0) return;
    _dailyStreak = day;
    _pendingStreakDay = 0;
    _pendingStreakReward = 0;
    _engine.totalShards += reward;
    await NativeBridge.setInt('total_shards', _engine.totalShards);
    await NativeBridge.setInt('daily_streak', _dailyStreak);
    await NativeBridge.setString('last_streak_date', _isoDate(DateTime.now()));
    NativeBridge.playSound('treasure');
    NativeBridge.hapticMedium();
    if (!mounted) return;
    setState(() {
      _showDailyReward = false;
    });
    _hudTick.value++;
  }

  Widget _buildDailyRewardOverlay() {
    final t = _theme;
    final day = _pendingStreakDay;
    final reward = _pendingStreakReward;
    final capped = day.clamp(1, 7);

    return Container(
      color: Colors.black.withValues(alpha: t.isLight ? 0.28 : 0.56),
      alignment: Alignment.center,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 28),
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        decoration: BoxDecoration(
          color: t.surface.withValues(alpha: 0.97),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: t.gold.withValues(alpha: 0.35)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: t.isLight ? 0.14 : 0.48),
              blurRadius: 32,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.local_fire_department_rounded, color: t.gold, size: 34),
            const SizedBox(height: 8),
            Text(
              '$day. Gün Serisi',
              style: TextStyle(
                color: t.ink,
                fontSize: 21,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Her gün geri dön, ödülün büyüsün.',
              style: TextStyle(
                color: t.ink.withValues(alpha: 0.55),
                fontSize: 12.5,
              ),
            ),
            const SizedBox(height: 16),
            // 7-day subtle progress dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(7, (i) {
                final d = i + 1;
                final active = d <= capped;
                final isToday = d == capped;
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: isToday ? 28 : 22,
                  height: isToday ? 28 : 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isToday
                        ? t.gold
                        : (active
                            ? t.gold.withValues(alpha: 0.22)
                            : t.ink.withValues(alpha: 0.06)),
                  ),
                  child: Text(
                    '$d',
                    style: TextStyle(
                      color: isToday
                          ? Colors.white
                          : (active
                              ? t.gold
                              : t.ink.withValues(alpha: 0.35)),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.diamond_rounded, color: t.gold, size: 22),
                const SizedBox(width: 6),
                Text(
                  '+$reward',
                  style: TextStyle(
                    color: t.ink,
                    fontSize: 32,
                    fontWeight: FontWeight.w300,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _ScaleTap(
              onTap: _claimDailyReward,
              child: Container(
                width: double.infinity,
                height: 50,
                decoration: BoxDecoration(
                  color: t.ink,
                  borderRadius: BorderRadius.circular(25),
                ),
                alignment: Alignment.center,
                child: Text(
                  'ÖDÜLÜ AL',
                  style: TextStyle(
                    color: t.bgTop,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2.0,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _markTutorialDone() async {
    _tutorialDone = true;
    await NativeBridge.setBool('tutorial_done', true);
  }

  Future<void> _shareScoreCard() async {
    if (_sharingCard) return;
    setState(() => _sharingCard = true);
    NativeBridge.playSound('shard');
    NativeBridge.hapticLight();
    try {
      final png = await renderOrbelisScoreCard(
        theme: _theme,
        score: _engine.score,
        bestScore: _engine.activeModeBest,
        maxCombo: _engine.maxCombo,
        modeLabel: _modeName(_engine.mode),
        isNewBest: _engine.isNewBest,
        runTitle: _engine.currentRunTitle,
        rankTitle: _engine.fullCosmicRankTitle,
        monumentLevel: _engine.profile.monumentLevel,
      );
      if (png != null) {
        await NativeBridge.shareScoreCard(
          png,
          'Orbelis (${_modeName(_engine.mode)} · ${_engine.fullCosmicRankTitle}): ${_engine.score} puan yaptım! Sen kaç yapabilirsin?',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sharingCard = false);
      } else {
        _sharingCard = false;
      }
    }
  }

  Future<void> _shareLastRunScoreCard() async {
    if (_sharingCard || _engine.lastRunScore <= 0) return;
    setState(() => _sharingCard = true);
    NativeBridge.playSound('shard');
    NativeBridge.hapticLight();
    try {
      final modeLabel = _modeName(_engine.lastRunMode);
      final best = _engine.lastRunBest > 0
          ? _engine.lastRunBest
          : _engine.lastRunScore;
      final png = await renderOrbelisScoreCard(
        theme: _theme,
        score: _engine.lastRunScore,
        bestScore: best,
        maxCombo: _engine.lastRunMaxCombo,
        modeLabel: modeLabel,
        isNewBest: _engine.lastRunIsNewBest,
        runTitle: _engine.lastRunTitle,
        rankTitle: _engine.fullCosmicRankTitle,
        monumentLevel: _engine.profile.monumentLevel,
      );
      if (png != null) {
        await NativeBridge.shareScoreCard(
          png,
          'Orbelis ($modeLabel): ${_engine.lastRunScore} puan yaptım! Sen kaç yapabilirsin?',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sharingCard = false);
      } else {
        _sharingCard = false;
      }
    }
  }

  Widget _buildTutorialHud() {
    final t = _theme;
    const steps = [
      (
        'Sapanla Fırlat',
        'Parmağını geri çek, hedef al ve üstteki yörüngeye bırak.',
      ),
      (
        'Kombo Zinciri',
        'Süre dolmadan hızlıca fırlatıp kombo çarpanını yükselt.',
      ),
      (
        'Duvar Sekmesi',
        'Kenar duvarlardan sektirerek ekstra elmas ve kombo kazan.',
      ),
      (
        'Kırmızı Lazerler',
        'Lazerlere değmeden açık boşluktan geç ve yörüngeye otur.',
      ),
    ];
    final stepIdx = _engine.tutorialStep.clamp(0, steps.length - 1);
    final info = steps[stepIdx];

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 14, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // 4-step progress dots
              Row(
                children: List.generate(4, (i) {
                  final done = i < _engine.tutorialStep || _engine.tutorialCompleted;
                  final current = i == stepIdx && !_engine.tutorialCompleted;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.only(right: 6),
                    width: current ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: done
                          ? t.gold
                          : (current
                              ? t.primary
                              : t.ink.withValues(alpha: 0.16)),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
              const Spacer(),
              // Quiet "Tekrar Gösterme" skip button
              _ScaleTap(
                onTap: () async {
                  await _markTutorialDone();
                  NativeBridge.playSound('shard');
                  NativeBridge.hapticLight();
                  if (!mounted) return;
                  setState(() {
                    _engine.resetWorld(toMenu: true);
                    _blurCanvasTick.value++;
                    _menuVeilCtrl.forward();
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  decoration: BoxDecoration(
                    color: t.surface.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: t.ink.withValues(alpha: 0.08)),
                  ),
                  child: Text(
                    'Tekrar Gösterme',
                    style: TextStyle(
                      color: t.ink.withValues(alpha: 0.72),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (!_engine.tutorialCompleted) ...[
            const SizedBox(height: 10),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              child: Container(
                key: ValueKey(stepIdx),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: t.surface.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: t.ink.withValues(alpha: 0.08)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: t.isLight ? 0.08 : 0.35,
                      ),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${stepIdx + 1}/4  ·  ${info.$1}',
                      style: TextStyle(
                        color: t.primary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      info.$2,
                      style: TextStyle(
                        color: t.ink,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTutorialPromptOverlay() {
    final t = _theme;
    return Container(
      color: Colors.black.withValues(alpha: t.isLight ? 0.28 : 0.56),
      alignment: Alignment.center,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 28),
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        decoration: BoxDecoration(
          color: t.surface.withValues(alpha: 0.97),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: t.ink.withValues(alpha: 0.08)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: t.isLight ? 0.14 : 0.48),
              blurRadius: 32,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.explore_outlined, color: t.primary, size: 32),
            const SizedBox(height: 10),
            Text(
              'Orbelis\'e Hoş Geldin',
              style: TextStyle(
                color: t.ink,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '4 adımlı kısa etkileşimli eğitimle sapanı, komboyu ve lazerleri 20 saniyede keşfet.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: t.ink.withValues(alpha: 0.62),
                fontSize: 13,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 22),
            _ScaleTap(
              onTap: () {
                setState(() => _showTutorialPrompt = false);
                _engine.startTutorial();
              },
              child: Container(
                width: double.infinity,
                height: 50,
                decoration: BoxDecoration(
                  color: t.ink,
                  borderRadius: BorderRadius.circular(25),
                ),
                alignment: Alignment.center,
                child: Text(
                  'EĞİTİME BAŞLA',
                  style: TextStyle(
                    color: t.bgTop,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2.0,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            _ScaleTap(
              onTap: () async {
                await _markTutorialDone();
                NativeBridge.playSound('shard');
                NativeBridge.hapticLight();
                if (mounted) {
                  setState(() => _showTutorialPrompt = false);
                }
              },
              child: Container(
                width: double.infinity,
                height: 44,
                alignment: Alignment.center,
                child: Text(
                  'Tekrar Gösterme',
                  style: TextStyle(
                    color: t.ink.withValues(alpha: 0.62),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTutorialDoneOverlay() {
    final t = _theme;
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 28),
        padding: const EdgeInsets.fromLTRB(26, 26, 26, 20),
        decoration: BoxDecoration(
          color: t.surface.withValues(alpha: 0.97),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: t.gold.withValues(alpha: 0.35)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: t.isLight ? 0.14 : 0.48),
              blurRadius: 34,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.workspace_premium_rounded, color: t.gold, size: 36),
            const SizedBox(height: 10),
            Text(
              'Hazırsın!',
              style: TextStyle(
                color: t.ink,
                fontSize: 24,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tüm temel mekanikleri öğrendin. Artık gerçek tırmanış başlasın.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: t.ink.withValues(alpha: 0.62),
                fontSize: 13.5,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 22),
            _ScaleTap(
              onTap: () async {
                await _markTutorialDone();
                _engine.startGame();
              },
              child: Container(
                width: double.infinity,
                height: 50,
                decoration: BoxDecoration(
                  color: t.ink,
                  borderRadius: BorderRadius.circular(25),
                ),
                alignment: Alignment.center,
                child: Text(
                  'OYUNA BAŞLA',
                  style: TextStyle(
                    color: t.bgTop,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2.0,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            _ScaleTap(
              onTap: () async {
                await _markTutorialDone();
                NativeBridge.playSound('shard');
                NativeBridge.hapticLight();
                if (!mounted) return;
                setState(() {
                  _engine.resetWorld(toMenu: true);
                  _blurCanvasTick.value++;
                  _menuVeilCtrl.forward();
                });
              },
              child: Container(
                width: double.infinity,
                height: 44,
                alignment: Alignment.center,
                child: Text(
                  'Ana Ekrana Dön',
                  style: TextStyle(
                    color: t.ink.withValues(alpha: 0.62),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComboBanner() {
    if (_engine.combo <= 0 || _engine.comboTimeLeft <= 0) {
      return const SizedBox.shrink();
    }
    final frac =
        (_engine.comboTimeLeft / GameEngine.comboMaxTime).clamp(0.0, 1.0);
    final popScale = 1.0 + _engine.comboPopAnim * 0.25;
    final isHot = _engine.combo >= 4;
    final isWarm = _engine.combo >= 2;
    final accentColor =
        isHot ? _theme.gold : (isWarm ? _theme.primary : _theme.ink);

    return IgnorePointer(
      child: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Transform.scale(
          scale: popScale,
          child: SizedBox(
            width: 120,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'KOMBO x${_engine.combo}',
                  style: TextStyle(
                    color: accentColor,
                    fontSize: isHot ? 13 : 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: frac,
                    minHeight: 3,
                    backgroundColor: _theme.ink.withValues(alpha: 0.12),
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
    if (_engine.activeDoubleShardsRun) {
      badges.add(_powerBadge('2x ♦ Hasat', _theme.gold));
    }
    if (_engine.hasShield) {
      badges.add(_powerBadge('Kalkan', _theme.primary));
    }
    if (_engine.magnetTimeLeft > 0) {
      badges.add(_powerBadge(
          'Mıknatıs ${_engine.magnetTimeLeft.ceil()}s', _theme.gold));
    }
    if (_engine.slowMoTimeLeft > 0) {
      badges.add(_powerBadge(
          'Ağır Çekim ${_engine.slowMoTimeLeft.ceil()}s', _theme.secondary));
    }
    if (badges.isEmpty) return const SizedBox.shrink();
    return IgnorePointer(
      child: Padding(
        padding: const EdgeInsets.only(top: 8),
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
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildTopHud() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 12, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left: Quiet typographic Shard counter & Best score
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.diamond_rounded, color: _theme.gold, size: 15),
                      const SizedBox(width: 5),
                      Text(
                        '${_engine.totalShards}',
                        style: TextStyle(
                          color: _theme.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (_engine.devMode) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: _theme.primary.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            'DEV',
                            style: TextStyle(
                              color: _theme.primary,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _engine.mode == GameMode.zen
                        ? 'Zen Modu'
                        : 'En İyi ${_engine.activeModeBest}',
                    style: TextStyle(
                      color: _theme.ink.withValues(alpha: 0.5),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Center: Clean typographic Score & thin Overdrive/Sprint bar
          if (_engine.state != GameState.menu)
            IgnorePointer(
              child: Column(
                children: [
                  Text(
                    '${_engine.score}',
                    style: TextStyle(
                      color: _engine.isFever ? _theme.primary : _theme.ink,
                      fontSize: 44,
                      fontWeight: FontWeight.w300,
                      height: 0.95,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _engine.mode == GameMode.sprint
                        ? '${_engine.sprintTimeLeft.ceil()} sn'
                        : (_engine.isFever
                            ? 'Aşırı Yük 2x'
                            : (_engine.mode == GameMode.daily
                                ? GameEngine.dailyRuleTitle(
                                    GameEngine.todayDailyRule)
                                : (_engine.mode == GameMode.hardcore
                                    ? 'USTA 2x'
                                    : (_engine.mode == GameMode.zen
                                        ? 'Zen'
                                        : 'Orbelis')))),
                    style: TextStyle(
                      color: (_engine.mode == GameMode.sprint &&
                              _engine.sprintTimeLeft <= 10)
                          ? _theme.danger
                          : (_engine.mode == GameMode.daily ||
                                  _engine.mode == GameMode.hardcore
                              ? _theme.gold
                              : _theme.ink.withValues(alpha: 0.5)),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: 116,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: _engine.mode == GameMode.sprint
                            ? (_engine.sprintTimeLeft /
                                    GameEngine.sprintDuration)
                                .clamp(0.0, 1.0)
                            : (_engine.isFever
                                ? (_engine.feverTimeLeft / 5.5).clamp(0.0, 1.0)
                                : _engine.feverMeter),
                        minHeight: 3.5,
                        backgroundColor: _theme.ink.withValues(alpha: 0.1),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          _engine.mode == GameMode.sprint &&
                                  _engine.sprintTimeLeft <= 10
                              ? _theme.danger
                              : (_engine.isFever
                                  ? _theme.gold
                                  : _theme.primary),
                        ),
                      ),
                    ),
                  ),
                  if (_engine.isChallenge) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: (_engine.challengeBeaten
                                ? _theme.gold
                                : _theme.primary)
                            .withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: (_engine.challengeBeaten
                                  ? _theme.gold
                                  : _theme.primary)
                              .withValues(alpha: 0.36),
                        ),
                      ),
                      child: Text(
                        _engine.challengeBeaten
                            ? '🏆 Hedef Geçildi!'
                            : '🎯 Hedef ${_engine.challengeTargetScore}',
                        style: TextStyle(
                          color: _engine.challengeBeaten
                              ? _theme.gold
                              : _theme.primary,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ] else if (_engine.nodesToRecord >= 1 &&
                      _engine.nodesToRecord <= 5) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: _theme.gold.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _theme.gold.withValues(alpha: 0.32),
                        ),
                      ),
                      child: Text(
                        '★ Rekora ${_engine.nodesToRecord} düğüm',
                        style: TextStyle(
                          color: _theme.gold,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            )
          else
            const Spacer(),
          // Right: Distinct sleek Pause pill while playing, quiet Settings icon on menu
          Expanded(
            child: Align(
              alignment: Alignment.topRight,
              child: _engine.state == GameState.playing
                  ? Padding(
                      padding: const EdgeInsets.only(top: 2, right: 4),
                      child: _ScaleTap(
                        onTap: _openPausePopup,
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: _theme.surface.withValues(
                              alpha: _theme.isLight ? 0.84 : 0.72,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _theme.ink.withValues(alpha: 0.14),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: _theme.isLight ? 0.08 : 0.28,
                                ),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.pause_rounded,
                            color: _theme.ink.withValues(alpha: 0.88),
                            size: 22,
                          ),
                        ),
                      ),
                    )
                  : _ScaleTap(
                      onTap: _openSettingsSheet,
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Icon(
                          Icons.tune_rounded,
                          color: _theme.ink.withValues(alpha: 0.8),
                          size: 22,
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  /// Studio-grade main screen:
  /// - Frosted live orbit behind
  /// - OYNA shifted slightly left paired with a tactile circular Mode Selector button
  /// - Clean Mağaza | İstatistik bottom dock
  Widget _boosterPill({
    required GameTheme t,
    required IconData icon,
    required String label,
    required int cost,
    required bool armed,
    required VoidCallback onTap,
  }) {
    final canAfford = _engine.devMode ||
        armed ||
        _engine.totalShards >= (_engine.armedBoostCost + cost);
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6.5),
          decoration: BoxDecoration(
            color: armed
                ? t.gold.withValues(alpha: 0.22)
                : t.surface.withValues(alpha: 0.80),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: armed
                  ? t.gold.withValues(alpha: 0.85)
                  : t.ink.withValues(alpha: canAfford ? 0.14 : 0.06),
              width: armed ? 1.35 : 1.0,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 12.5,
                    color: armed
                        ? t.gold
                        : t.ink.withValues(alpha: canAfford ? 0.78 : 0.30),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: armed
                            ? t.gold
                            : t.ink.withValues(alpha: canAfford ? 0.84 : 0.32),
                        fontSize: 10.5,
                        fontWeight: armed ? FontWeight.w800 : FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 1.5),
              Text(
                '$cost ♦',
                style: TextStyle(
                  color: armed
                      ? t.gold
                      : t.gold.withValues(alpha: canAfford ? 0.85 : 0.30),
                  fontSize: 9.8,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuOverlay() {
    final t = _theme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            children: [
              const Spacer(),
              // Subtle active mode caption above Play + Mode controls
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.25),
                      end: Offset.zero,
                    ).animate(anim),
                    child: child,
                  ),
                ),
                child: Text(
                  _modeName(_engine.mode).toUpperCase(),
                  key: ValueKey(_engine.mode),
                  style: TextStyle(
                    color: t.ink.withValues(alpha: 0.48),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2.4,
                  ),
                ),
              ),
              if (_engine.boostersAllowed) ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _boosterPill(
                      t: t,
                      icon: Icons.shield_outlined,
                      label: 'Kalkan',
                      cost: kBoostShieldCost,
                      armed: _engine.armedShieldBoost,
                      onTap: () {
                        final nextArmed = !_engine.armedShieldBoost;
                        final needed = _engine.armedBoostCost +
                            (nextArmed ? kBoostShieldCost : -kBoostShieldCost);
                        if (nextArmed &&
                            !_engine.devMode &&
                            _engine.totalShards < needed) {
                          NativeBridge.hapticLight();
                          return;
                        }
                        NativeBridge.playSound('shard');
                        NativeBridge.hapticLight();
                        setState(() => _engine.armedShieldBoost = nextArmed);
                      },
                    ),
                    const SizedBox(width: 7),
                    _boosterPill(
                      t: t,
                      icon: Icons.rocket_launch_outlined,
                      label: '15. Düğüm',
                      cost: kBoostHeadStartCost,
                      armed: _engine.armedHeadStartBoost,
                      onTap: () {
                        final nextArmed = !_engine.armedHeadStartBoost;
                        final needed = _engine.armedBoostCost +
                            (nextArmed
                                ? kBoostHeadStartCost
                                : -kBoostHeadStartCost);
                        if (nextArmed &&
                            !_engine.devMode &&
                            _engine.totalShards < needed) {
                          NativeBridge.hapticLight();
                          return;
                        }
                        NativeBridge.playSound('shard');
                        NativeBridge.hapticLight();
                        setState(() => _engine.armedHeadStartBoost = nextArmed);
                      },
                    ),
                    const SizedBox(width: 7),
                    _boosterPill(
                      t: t,
                      icon: Icons.diamond_outlined,
                      label: '2x ♦',
                      cost: kBoostDoubleShardsCost,
                      armed: _engine.armedDoubleShardsBoost,
                      onTap: () {
                        final nextArmed = !_engine.armedDoubleShardsBoost;
                        final needed = _engine.armedBoostCost +
                            (nextArmed
                                ? kBoostDoubleShardsCost
                                : -kBoostDoubleShardsCost);
                        if (nextArmed &&
                            !_engine.devMode &&
                            _engine.totalShards < needed) {
                          NativeBridge.hapticLight();
                          return;
                        }
                        NativeBridge.playSound('shard');
                        NativeBridge.hapticLight();
                        setState(
                            () => _engine.armedDoubleShardsBoost = nextArmed);
                      },
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              // OYNA slightly left + circular Mode selector button right beside it
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _ScaleTap(
                    onTap: () {
                      NativeBridge.hapticLight();
                      _engine.startGame();
                    },
                    child: Container(
                      width: 192,
                      height: 56,
                      decoration: BoxDecoration(
                        color: t.ink,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: t.isLight ? 0.16 : 0.42),
                            blurRadius: 20,
                            offset: const Offset(0, 7),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'OYNA',
                        style: TextStyle(
                          color: t.bgTop,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 3.2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  _ScaleTap(
                    onTap: _openModeDialog,
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: t.surface.withValues(alpha: 0.92),
                        border: Border.all(
                          color: t.ink.withValues(alpha: 0.13),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: t.isLight ? 0.10 : 0.36),
                            blurRadius: 14,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            transitionBuilder: (child, anim) => ScaleTransition(
                              scale: anim,
                              child: FadeTransition(opacity: anim, child: child),
                            ),
                            child: Icon(
                              _modeIcon(_engine.mode),
                              key: ValueKey(_engine.mode),
                              color: t.ink.withValues(alpha: 0.86),
                              size: 21,
                            ),
                          ),
                          Positioned(
                            right: 11,
                            top: 11,
                            child: Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: t.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              // Accessible bottom dock: Shop & Stats (full-screen pages)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _dockAction(
                    icon: Icons.storefront_outlined,
                    label: 'Mağaza',
                    onTap: _openShopScreen,
                  ),
                  Container(
                    width: 1,
                    height: 16,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    color: t.ink.withValues(alpha: 0.14),
                  ),
                  _dockAction(
                    icon: Icons.bar_chart_rounded,
                    label: 'İstatistik',
                    onTap: _openStatsScreen,
                  ),
                ],
              ),
            ],
          ),
          // Polaroid-style miniature photo frame for sharing the last played run
          if (_engine.lastRunScore > 0)
            Positioned(
              right: 0,
              bottom: _engine.boostersAllowed ? 214 : 148,
              child: _buildLastRunPhotoFrame(),
            ),
        ],
      ),
    );
  }

  /// Miniature tilted gallery/polaroid photo frame with a floating Share icon badge
  /// so players can share their last run right from the Main Menu (even after quitting from Pause).
  Widget _buildLastRunPhotoFrame() {
    final t = _theme;
    return _ScaleTap(
      onTap: _shareLastRunScoreCard,
      child: Transform.rotate(
        angle: -0.065,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Outer Polaroid / gallery photo frame
            Container(
              width: 60,
              padding: const EdgeInsets.fromLTRB(5, 5, 5, 6),
              decoration: BoxDecoration(
                color: t.isLight
                    ? const Color(0xFFFCFBF8)
                    : Color.lerp(t.surface, Colors.white, 0.08)!,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: t.ink.withValues(alpha: t.isLight ? 0.14 : 0.18),
                  width: 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black
                        .withValues(alpha: t.isLight ? 0.16 : 0.48),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Inner "photo" print showing a miniature orbit motif + last score
                  Container(
                    width: 50,
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          t.nodeBody,
                          Color.lerp(t.nodeBody, t.primary, 0.34)!,
                        ],
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Subtle miniature orbital ring decoration
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.18),
                              width: 1.0,
                            ),
                          ),
                        ),
                        // Tiny glowing orb accent on the ring
                        Positioned(
                          right: 8,
                          top: 7,
                          child: Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _engine.lastRunIsNewBest
                                  ? t.gold
                                  : t.primary,
                            ),
                          ),
                        ),
                        // Last run score printed cleanly inside the photo
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${_engine.lastRunScore}',
                              style: const TextStyle(
                                color: Color(0xFFF7F5F0),
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                height: 1.0,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'SON EL',
                    style: TextStyle(
                      color: t.ink.withValues(alpha: 0.56),
                      fontSize: 7.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
            ),
            // Floating circular Share icon badge on the top-right corner of the frame
            Positioned(
              right: -7,
              top: -7,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: t.primary,
                  border: Border.all(
                    color: t.isLight
                        ? const Color(0xFFFCFBF8)
                        : t.surface,
                    width: 1.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: t.primary.withValues(alpha: 0.36),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: _sharingCard
                    ? const SizedBox(
                        width: 10,
                        height: 10,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.6,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Icon(
                        Icons.share_rounded,
                        color: Colors.white,
                        size: 12,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dockAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return _ScaleTap(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: _theme.ink.withValues(alpha: 0.76), size: 18),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                color: _theme.ink.withValues(alpha: 0.84),
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Refined editorial Game Over panel with prominent Share button
  Widget _buildGameOverOverlay() {
    return Center(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 28),
          padding: const EdgeInsets.fromLTRB(26, 26, 26, 20),
          decoration: BoxDecoration(
            color: _theme.surface.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: _theme.ink.withValues(alpha: 0.08),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black
                    .withValues(alpha: _theme.isLight ? 0.12 : 0.48),
                blurRadius: 34,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _engine.isNewBest ? 'YENİ REKOR' : 'TUR BİTTİ',
                style: TextStyle(
                  color: _engine.isNewBest
                      ? _theme.gold
                      : _theme.ink.withValues(alpha: 0.5),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.8,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${_engine.score}',
                style: TextStyle(
                  color: _theme.ink,
                  fontSize: 52,
                  fontWeight: FontWeight.w300,
                  height: 1.0,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: _theme.gold.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _theme.gold.withValues(alpha: 0.36),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      color: _theme.gold,
                      size: 13,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _engine.currentRunTitle.toUpperCase(),
                      style: TextStyle(
                        color: _theme.gold,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'En İyi ${_engine.activeModeBest}  ·  Kombo x${_engine.maxCombo}  ·  +${_engine.runShards} ♦',
                style: TextStyle(
                  color: _theme.ink.withValues(alpha: 0.58),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 22),
              if (_engine.canRevive()) ...[
                _ScaleTap(
                  onTap: _reviveWithCountdown,
                  child: Container(
                    width: double.infinity,
                    height: 46,
                    decoration: BoxDecoration(
                      color: _theme.gold.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(23),
                      border: Border.all(
                        color: _theme.gold.withValues(alpha: 0.30),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${GameEngine.reviveCost} ♦ ile Devam Et',
                      style: TextStyle(
                        color: _theme.gold,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            _ScaleTap(
              onTap: () {
                if (_engine.gameOverCooldown <= 0) {
                  _engine.startGame();
                }
              },
              child: Container(
                width: double.infinity,
                height: 50,
                decoration: BoxDecoration(
                  color: _theme.ink,
                  borderRadius: BorderRadius.circular(25),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.replay_rounded,
                      color: _theme.bgTop,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'TEKRAR OYNA',
                      style: TextStyle(
                        color: _theme.bgTop,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.8,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            // Prominent Share & Friend Challenge row with calm unified editorial styling
            Row(
              children: [
                Expanded(
                  child: _ScaleTap(
                    onTap: _shareScoreCard,
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: _theme.ink.withValues(alpha: 0.075),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: _theme.ink.withValues(alpha: 0.14),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_sharingCard)
                            SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  _theme.primary,
                                ),
                              ),
                            )
                          else
                            Icon(
                              Icons.share_rounded,
                              color: _theme.primary,
                              size: 17,
                            ),
                          const SizedBox(width: 7),
                          Text(
                            _sharingCard ? '...' : 'PAYLAŞ',
                            style: TextStyle(
                              color: _theme.ink,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (_engine.score > 0 && _engine.mode != GameMode.zen) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ScaleTap(
                      onTap: _shareChallengeDialog,
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: _theme.ink.withValues(alpha: 0.075),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: _theme.ink.withValues(alpha: 0.14),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.bolt_rounded,
                              color: _theme.gold,
                              size: 18,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'MEYDAN OKU',
                              style: TextStyle(
                                color: _theme.ink,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            _ScaleTap(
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
                  color: _theme.ink.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(23),
                  border: Border.all(
                    color: _theme.ink.withValues(alpha: 0.08),
                  ),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.home_rounded,
                      color: _theme.ink.withValues(alpha: 0.65),
                      size: 18,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'Ana Ekrana Dön',
                      style: TextStyle(
                        color: _theme.ink.withValues(alpha: 0.70),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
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

  /// Centered animated Pause Popup shown only during gameplay
  Widget _buildPausePopupOverlay() {
    final t = _theme;
    final modeLabel = _engine.mode == GameMode.sprint
        ? '60 sn Sprint'
        : (_engine.mode == GameMode.daily
            ? 'Günlük Yörünge'
            : (_engine.mode == GameMode.hardcore
                ? 'Usta Modu 2x'
                : (_engine.mode == GameMode.zen ? 'Zen Modu' : 'Klasik')));

    return Positioned.fill(
      child: AnimatedBuilder(
        animation: _pausePopupCtrl,
        builder: (context, child) {
          final raw = _pausePopupCtrl.value.clamp(0.0, 1.0);
          final isReversing =
              _pausePopupCtrl.status == AnimationStatus.reverse;
          final fadeT = Curves.easeOut.transform(raw);
          final scaleT = isReversing
              ? (0.90 + 0.10 * Curves.easeInCubic.transform(raw))
              : (0.86 + 0.14 * Curves.easeOutBack.transform(raw));
          final slideY = (1.0 - Curves.easeOutCubic.transform(raw)) * 18.0;

          return Stack(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _resumeWithCountdown,
                child: Container(
                  color: Colors.black.withValues(
                    alpha: (t.isLight ? 0.30 : 0.54) * fadeT,
                  ),
                ),
              ),
              Center(
                child: Opacity(
                  opacity: fadeT,
                  child: Transform.translate(
                    offset: Offset(0, slideY),
                    child: Transform.scale(
                      scale: scaleT,
                      child: child,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 28),
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 22),
          decoration: BoxDecoration(
            color: t.surface.withValues(alpha: 0.97),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: t.ink.withValues(alpha: 0.10),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: t.isLight ? 0.16 : 0.52),
                blurRadius: 36,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: t.primary.withValues(alpha: 0.13),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: t.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: Icon(
                  Icons.pause_rounded,
                  color: t.primary,
                  size: 26,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'DURAKLATILDI',
                style: TextStyle(
                  color: t.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2.2,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Skor ${_engine.score}  ·  $modeLabel',
                style: TextStyle(
                  color: t.ink.withValues(alpha: 0.52),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 22),
              // Primary: Resume with 3-2-1 countdown
              _ScaleTap(
                onTap: _resumeWithCountdown,
                child: Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    color: t.ink,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.play_arrow_rounded,
                        color: t.bgTop,
                        size: 22,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'DEVAM ET',
                        style: TextStyle(
                          color: t.bgTop,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2.0,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Light / Dark theme toggle button
              _ScaleTap(
                onTap: _toggleDarkMode,
                child: Container(
                  width: double.infinity,
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: t.ink.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: t.ink.withValues(alpha: 0.09),
                    ),
                  ),
                  child: Row(
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        transitionBuilder: (child, anim) => RotationTransition(
                          turns: Tween<double>(begin: 0.75, end: 1.0)
                              .animate(anim),
                          child: FadeTransition(opacity: anim, child: child),
                        ),
                        child: Icon(
                          _isDarkMode
                              ? Icons.dark_mode_rounded
                              : Icons.light_mode_rounded,
                          key: ValueKey(_isDarkMode),
                          color: _isDarkMode ? t.gold : t.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _isDarkMode ? 'Karanlık Tema' : 'Aydınlık Tema',
                          style: TextStyle(
                            color: t.ink,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      _cleanSwitch(t, _isDarkMode),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // Quick Audio toggle button inside Pause Popup
              _ScaleTap(
                onTap: _toggleQuickAudio,
                child: Container(
                  width: double.infinity,
                  height: 50,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: t.ink.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: t.ink.withValues(alpha: 0.09),
                    ),
                  ),
                  child: Row(
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          (_sfxEnabled || _musicEnabled)
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded,
                          key: ValueKey(_sfxEnabled || _musicEnabled),
                          color: (_sfxEnabled || _musicEnabled)
                              ? t.primary
                              : t.ink.withValues(alpha: 0.45),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          (_sfxEnabled || _musicEnabled)
                              ? 'Ses ve Müzik Açık'
                              : 'Ses ve Müzik Kapalı',
                          style: TextStyle(
                            color: t.ink,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      _cleanSwitch(t, _sfxEnabled || _musicEnabled),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Instant Restart & Return to Main Menu (calm unified editorial row)
              Row(
                children: [
                  Expanded(
                    child: _ScaleTap(
                      onTap: _restartFromPause,
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: t.ink.withValues(alpha: 0.065),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: t.ink.withValues(alpha: 0.12),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.replay_rounded,
                              color: t.ink.withValues(alpha: 0.84),
                              size: 17,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Yeniden',
                              style: TextStyle(
                                color: t.ink.withValues(alpha: 0.88),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ScaleTap(
                      onTap: _quitToMenuFromPause,
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: t.ink.withValues(alpha: 0.04),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: t.ink.withValues(alpha: 0.09),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.home_rounded,
                              color: t.ink.withValues(alpha: 0.68),
                              size: 17,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Ana Menü',
                              style: TextStyle(
                                color: t.ink.withValues(alpha: 0.74),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Animated 3 → 2 → 1 Resume Countdown overlay
  Widget _buildCountdownOverlay() {
    final t = _theme;
    return Positioned.fill(
      child: AbsorbPointer(
        child: AnimatedBuilder(
          animation: _countdownCtrl,
          builder: (context, _) {
            final p = _countdownCtrl.value.clamp(0.0, 1.0);
            final popIn = p < 0.28
                ? Curves.easeOutBack.transform(p / 0.28)
                : 1.0;
            final settleScale = p < 0.28
                ? (0.55 + 0.45 * popIn)
                : (1.0 - 0.08 * ((p - 0.28) / 0.72));
            final numOpacity = p < 0.14
                ? (p / 0.14)
                : (p > 0.80 ? (1.0 - (p - 0.80) / 0.20) : 1.0);
            final rippleScale = 0.88 + 0.78 * Curves.easeOutCubic.transform(p);
            final rippleAlpha = (1.0 - p).clamp(0.0, 1.0) * 0.42;

            return Container(
              color: Colors.black.withValues(
                alpha: t.isLight ? 0.16 : 0.30,
              ),
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 152,
                    height: 152,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Expanding ripple ring
                        Transform.scale(
                          scale: rippleScale,
                          child: Container(
                            width: 112,
                            height: 112,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: t.primary.withValues(alpha: rippleAlpha),
                                width: 2.2,
                              ),
                            ),
                          ),
                        ),
                        // Frosted-look circular medallion
                        Container(
                          width: 112,
                          height: 112,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: t.surface.withValues(alpha: 0.94),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: t.isLight ? 0.14 : 0.46,
                                ),
                                blurRadius: 28,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                        ),
                        // Sweeping countdown progress ring
                        SizedBox(
                          width: 112,
                          height: 112,
                          child: CustomPaint(
                            painter: _CountdownRingPainter(
                              progress: (1.0 - p).clamp(0.0, 1.0),
                              trackColor: t.ink.withValues(alpha: 0.10),
                              activeColor: t.primary,
                            ),
                          ),
                        ),
                        // Popping countdown digit
                        Opacity(
                          opacity: numOpacity.clamp(0.0, 1.0),
                          child: Transform.scale(
                            scale: settleScale,
                            child: Text(
                              '$_countdownValue',
                              style: TextStyle(
                                color: t.ink,
                                fontSize: 54,
                                fontWeight: FontWeight.w300,
                                height: 1.0,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'HAZIRLAN',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 3.2,
                      shadows: const [
                        Shadow(
                          color: Colors.black45,
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// Sleek top slide-down toast banner when a Mastery Badge or Mission unlocks
  Widget _buildAchievementToastOverlay(double topPad) {
    final b = _activeBanner;
    if (b == null) return const SizedBox.shrink();
    final t = _theme;
    return Positioned(
      top: topPad + 12,
      left: 20,
      right: 20,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _bannerCtrl,
          builder: (context, child) {
            final raw = _bannerCtrl.value.clamp(0.0, 1.0);
            final isRev = _bannerCtrl.status == AnimationStatus.reverse;
            final slideT = isRev
                ? Curves.easeInCubic.transform(raw)
                : Curves.easeOutBack.transform(raw);
            final fadeT = Curves.easeOut.transform(raw);
            return Opacity(
              opacity: fadeT,
              child: Transform.translate(
                offset: Offset(0, -34.0 * (1.0 - slideT)),
                child: child,
              ),
            );
          },
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 340),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: t.surface.withValues(alpha: 0.96),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: t.gold.withValues(alpha: 0.45),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black
                        .withValues(alpha: t.isLight ? 0.14 : 0.48),
                    blurRadius: 22,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: t.gold.withValues(alpha: 0.16),
                    ),
                    child: Icon(
                      Icons.emoji_events_rounded,
                      color: t.gold,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          b.tag,
                          style: TextStyle(
                            color: t.gold,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.4,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          b.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: t.ink,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: t.gold.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '+${b.reward} ♦',
                      style: TextStyle(
                        color: t.gold,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChallengeInviteOverlay() {
    final t = _theme;
    final seed = _pendingChallengeSeed ?? 1000;
    final target = _pendingChallengeTarget ?? 100;
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: t.isLight ? 0.34 : 0.58),
        alignment: Alignment.center,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 28),
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          decoration: BoxDecoration(
            color: t.surface.withValues(alpha: 0.97),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: t.gold.withValues(alpha: 0.38)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: t.isLight ? 0.16 : 0.52),
                blurRadius: 34,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: t.gold.withValues(alpha: 0.16),
                ),
                child: Icon(Icons.bolt_rounded, color: t.gold, size: 26),
              ),
              const SizedBox(height: 12),
              Text(
                'MEYDAN OKUMA',
                style: TextStyle(
                  color: t.gold,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2.0,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Hedef: $target Puan',
                style: TextStyle(
                  color: t.ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Harita #$seed · Arkadaşının oynadığı birebir aynı parkurda yarış!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: t.ink.withValues(alpha: 0.62),
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 20),
              _ScaleTap(
                onTap: () {
                  setState(() {
                    _pendingChallengeSeed = null;
                    _pendingChallengeTarget = null;
                  });
                  _engine.startChallenge(seed, target);
                },
                child: Container(
                  width: double.infinity,
                  height: 50,
                  decoration: BoxDecoration(
                    color: t.ink,
                    borderRadius: BorderRadius.circular(25),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'MEYDAN OKUMAYI BAŞLAT',
                    style: TextStyle(
                      color: t.bgTop,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _ScaleTap(
                onTap: () {
                  NativeBridge.hapticLight();
                  setState(() {
                    _pendingChallengeSeed = null;
                    _pendingChallengeTarget = null;
                  });
                },
                child: Container(
                  width: double.infinity,
                  height: 44,
                  alignment: Alignment.center,
                  child: Text(
                    'Şimdi Değil',
                    style: TextStyle(
                      color: t.ink.withValues(alpha: 0.60),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _shareChallengeDialog() async {
    final t = _theme;
    final seed = _engine.currentRunSeed;
    final target = _engine.score;
    final code = 'ORB-$seed-$target';
    final url =
        'https://olmanlabe.github.io/neon-orbit-game/?seed=$seed&target=$target';
    NativeBridge.playSound('shard');
    NativeBridge.hapticLight();
    bool copiedLink = false;
    bool copiedCode = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: t.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Row(
            children: [
              Icon(Icons.bolt_rounded, color: t.gold, size: 22),
              const SizedBox(width: 8),
              Text(
                'Arkadaşına Meydan Oku',
                style: TextStyle(
                  color: t.ink,
                  fontSize: 17.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bu linki veya kodu arkadaşına gönder — birebir aynı haritada $target puanını geçmeye çalışsın!',
                style: TextStyle(
                  color: t.ink.withValues(alpha: 0.68),
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: t.ink.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: t.ink.withValues(alpha: 0.12)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MEYDAN OKUMA KODU',
                      style: TextStyle(
                        color: t.ink.withValues(alpha: 0.48),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      code,
                      style: TextStyle(
                        color: t.ink,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.6,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _ScaleTap(
                onTap: () async {
                  await Clipboard.setData(ClipboardData(
                    text:
                        'Orbelis\'te $target puan yaptım! Aynı haritada beni geçebilir misin?\n$url\n(Uygulama kodu: $code)',
                  ));
                  NativeBridge.playSound('shard');
                  NativeBridge.hapticLight();
                  setDlg(() => copiedLink = true);
                },
                child: Container(
                  width: double.infinity,
                  height: 46,
                  decoration: BoxDecoration(
                    color: t.ink,
                    borderRadius: BorderRadius.circular(23),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    copiedLink ? '✓ LİNK KOPYALANDI' : 'DAVET LİNKİNİ KOPYALA',
                    style: TextStyle(
                      color: t.bgTop,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _ScaleTap(
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: code));
                  NativeBridge.playSound('shard');
                  NativeBridge.hapticLight();
                  setDlg(() => copiedCode = true);
                },
                child: Container(
                  width: double.infinity,
                  height: 44,
                  decoration: BoxDecoration(
                    color: t.ink.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: t.ink.withValues(alpha: 0.12)),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    copiedCode ? '✓ KOD KOPYALANDI' : 'SADECE KODU KOPYALA',
                    style: TextStyle(
                      color: t.ink,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.9,
                    ),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                'Kapat',
                style: TextStyle(color: t.ink.withValues(alpha: 0.65)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openEnterChallengeDialog(BuildContext sheetCtx) async {
    final t = _theme;
    final ctrl = TextEditingController();
    String? err;
    final res = await showDialog<(int, int)?>(
      context: sheetCtx,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: t.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Text(
            'Meydan Okuma Kodu',
            style: TextStyle(
              color: t.ink,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Arkadaşının paylaştığı kodu (örn. ORB-4829-1250) veya linki yapıştır:',
                style: TextStyle(
                  color: t.ink.withValues(alpha: 0.62),
                  fontSize: 12.5,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                autofocus: true,
                style: TextStyle(color: t.ink, fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  hintText: 'ORB-4829-1250',
                  hintStyle: TextStyle(color: t.ink.withValues(alpha: 0.35)),
                  filled: true,
                  fillColor: t.ink.withValues(alpha: 0.05),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: t.ink.withValues(alpha: 0.14)),
                  ),
                  errorText: err,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(null),
              child: Text(
                'İptal',
                style: TextStyle(color: t.ink.withValues(alpha: 0.6)),
              ),
            ),
            TextButton(
              onPressed: () {
                final raw = ctrl.text.trim();
                int? seed;
                int? target;
                final mCode = RegExp(
                  r'ORB[-_\s]?(\d+)[-_\s](\d+)',
                  caseSensitive: false,
                ).firstMatch(raw);
                if (mCode != null) {
                  seed = int.tryParse(mCode.group(1)!);
                  target = int.tryParse(mCode.group(2)!);
                } else {
                  final uri = Uri.tryParse(raw);
                  if (uri != null) {
                    seed = int.tryParse(uri.queryParameters['seed'] ?? '');
                    target = int.tryParse(uri.queryParameters['target'] ?? '');
                  }
                }
                if (seed != null && seed > 0 && target != null && target > 0) {
                  Navigator.of(ctx).pop((seed, target));
                } else {
                  setDlg(() => err = 'Geçersiz kod (ör: ORB-4829-1250)');
                }
              },
              child: Text(
                'Başlat',
                style: TextStyle(
                  color: t.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (res != null && mounted) {
      Navigator.of(sheetCtx).pop();
      _engine.startChallenge(res.$1, res.$2);
    }
  }

  Future<void> _openPatchNotesSheet(BuildContext parentCtx) async {
    final t = _theme;
    NativeBridge.playSound('shard');
    NativeBridge.hapticLight();
    await showModalBottomSheet<void>(
      context: parentCtx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.78,
        ),
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(22, 16, 18, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Yama Notları',
                  style: TextStyle(
                    color: t.ink,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: t.ink.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    kOrbelisVersion,
                    style: TextStyle(
                      color: t.ink.withValues(alpha: 0.78),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(ctx).pop(),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(
                      Icons.close_rounded,
                      color: t.ink.withValues(alpha: 0.65),
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.separated(
                physics: const BouncingScrollPhysics(),
                itemCount: orbelisPatchNotes.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, idx) {
                  final note = orbelisPatchNotes[idx];
                  final isLatest = idx == 0;
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: t.ink.withValues(
                        alpha: isLatest ? 0.065 : 0.032,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isLatest
                            ? t.primary.withValues(alpha: 0.42)
                            : t.ink.withValues(alpha: 0.07),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: isLatest
                                    ? t.primary.withValues(alpha: 0.16)
                                    : t.ink.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: Text(
                                note.version,
                                style: TextStyle(
                                  color: isLatest
                                      ? t.primary
                                      : t.ink.withValues(alpha: 0.75),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                note.title,
                                style: TextStyle(
                                  color: t.ink,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ...note.changes.map(
                          (line) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '·  ',
                                  style: TextStyle(
                                    color: t.ink.withValues(alpha: 0.48),
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    line,
                                    style: TextStyle(
                                      color: t.ink.withValues(alpha: 0.74),
                                      fontSize: 12.2,
                                      height: 1.32,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Focused Settings sheet (clean menu settings with separate audio & haptics controls)
  Future<void> _openSettingsSheet() async {
    setState(() => _pausedOverlay = true);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final t = _theme;
            return Container(
              decoration: BoxDecoration(
                color: t.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(22, 16, 18, 28),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Ayarlar',
                          style: TextStyle(
                            color: t.ink,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => Navigator.of(ctx).pop(),
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: Icon(
                              Icons.close_rounded,
                              color: t.ink.withValues(alpha: 0.65),
                              size: 22,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _settingsRow(
                      t: t,
                      title: 'Görünüm',
                      subtitle: _isDarkMode ? 'Karanlık Tema' : 'Aydınlık Tema',
                      trailing: _cleanSwitch(t, _isDarkMode),
                      onTap: () {
                        _toggleDarkMode();
                        setSheetState(() {});
                      },
                    ),
                    Divider(height: 1, color: t.ink.withValues(alpha: 0.08)),
                    _settingsRow(
                      t: t,
                      title: 'Müzik',
                      subtitle: _musicEnabled ? 'Açık' : 'Kapalı',
                      trailing: _cleanSwitch(t, _musicEnabled),
                      onTap: () {
                        _toggleMusic();
                        setSheetState(() {});
                      },
                    ),
                    Divider(height: 1, color: t.ink.withValues(alpha: 0.08)),
                    _settingsRow(
                      t: t,
                      title: 'Ses Efektleri',
                      subtitle: _sfxEnabled ? 'Açık' : 'Kapalı',
                      trailing: _cleanSwitch(t, _sfxEnabled),
                      onTap: () {
                        _toggleSfx();
                        setSheetState(() {});
                      },
                    ),
                    Divider(height: 1, color: t.ink.withValues(alpha: 0.08)),
                    _settingsRow(
                      t: t,
                      title: 'Titreşim',
                      subtitle: _hapticsEnabled ? 'Açık' : 'Kapalı',
                      trailing: _cleanSwitch(t, _hapticsEnabled),
                      onTap: () {
                        _toggleHaptics();
                        setSheetState(() {});
                      },
                    ),
                    Divider(height: 1, color: t.ink.withValues(alpha: 0.08)),
                    _settingsRow(
                      t: t,
                      title: 'Çekiş Hassasiyeti',
                      subtitle: _sensitiveAim
                          ? 'Hassas · Kısa çekişle tam güç'
                          : 'Normal · Standart çekiş',
                      trailing: _cleanSwitch(t, _sensitiveAim),
                      onTap: () {
                        _toggleSensitiveAim();
                        setSheetState(() {});
                      },
                    ),
                    Divider(height: 1, color: t.ink.withValues(alpha: 0.08)),
                    _settingsRow(
                      t: t,
                      title: 'Meydan Okuma Kodu',
                      subtitle: 'Arkadaşının harita koduyla yarış',
                      trailing: Icon(
                        Icons.bolt_rounded,
                        color: t.gold,
                        size: 20,
                      ),
                      onTap: () => _openEnterChallengeDialog(ctx),
                    ),
                    Divider(height: 1, color: t.ink.withValues(alpha: 0.08)),
                    _settingsRow(
                      t: t,
                      title: 'Yama Notları',
                      subtitle: 'Tüm sürümler ve yenilikler',
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: t.ink.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          kOrbelisVersion,
                          style: TextStyle(
                            color: t.ink.withValues(alpha: 0.78),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      onTap: () => _openPatchNotesSheet(ctx),
                    ),
                    Divider(height: 1, color: t.ink.withValues(alpha: 0.08)),
                    _settingsRow(
                      t: t,
                      title: 'Eğitimi Tekrar Oyna',
                      subtitle: '4 adımlı etkileşimli kontrol eğitimi',
                      trailing: Icon(
                        Icons.play_arrow_rounded,
                        color: t.ink.withValues(alpha: 0.65),
                        size: 22,
                      ),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        setState(() {
                          _showTutorialPrompt = false;
                        });
                        _engine.startTutorial();
                      },
                    ),
                    Divider(height: 1, color: t.ink.withValues(alpha: 0.08)),
                    _settingsRow(
                      t: t,
                      title: 'Geliştirici Modu',
                      subtitle: _engine.devMode
                          ? 'Aktif · Kayıtlar korunuyor'
                          : 'Şifreli test modu',
                      trailing: _cleanSwitch(t, _engine.devMode),
                      onTap: () async {
                        if (_engine.devMode) {
                          _exitDevMode();
                          setSheetState(() {});
                        } else {
                          final ok = await _promptDevPassword(ctx);
                          if (ok) {
                            _enterDevMode();
                            setSheetState(() {});
                          }
                        }
                      },
                    ),
                    if (_engine.devMode) ...[
                      Divider(height: 1, color: t.ink.withValues(alpha: 0.08)),
                      _settingsRow(
                        t: t,
                        title: 'İlerlemeyi Sıfırla',
                        subtitle: 'Ana oyun kayıtlarını seçerek sıfırla',
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: t.danger.withValues(alpha: 0.13),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Seç',
                            style: TextStyle(
                              color: t.danger,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        onTap: () async {
                          await _openResetProgressDialog(ctx);
                          setSheetState(() {});
                        },
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (!mounted) return;
    setState(() {
      _pausedOverlay = false;
      _lastElapsed = null;
    });
    if (_engine.state == GameState.playing && _musicEnabled) {
      NativeBridge.startMusic();
    }
  }

  Widget _settingsRow({
    required GameTheme t,
    required String title,
    required String subtitle,
    required Widget trailing,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: t.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: t.ink.withValues(alpha: 0.5),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }

  Widget _cleanSwitch(GameTheme t, bool value) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 46,
      height: 26,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: value ? t.primary : t.ink.withValues(alpha: 0.16),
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
    );
  }
}

/// Subtle tactile press-scale micro-interaction for studio-grade button feel.
class _ScaleTap extends StatefulWidget {
  final VoidCallback onTap;
  final Widget child;

  const _ScaleTap({required this.onTap, required this.child});

  @override
  State<_ScaleTap> createState() => _ScaleTapState();
}

class _ScaleTapState extends State<_ScaleTap> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.955 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: _pressed ? 0.86 : 1.0,
          duration: const Duration(milliseconds: 100),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}

class _CountdownRingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color activeColor;

  const _CountdownRingPainter({
    required this.progress,
    required this.trackColor,
    required this.activeColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const double halfPi = 1.5707963267948966;
    const double twoPi = 6.283185307179586;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 4.0;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2,
    );

    if (progress > 0.005) {
      canvas.drawArc(
        rect,
        -halfPi,
        twoPi * progress,
        false,
        Paint()
          ..color = activeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.6
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CountdownRingPainter old) =>
      old.progress != progress ||
      old.trackColor != trackColor ||
      old.activeColor != activeColor;
}

