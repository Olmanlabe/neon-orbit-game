import 'package:flutter/material.dart';
import 'game_engine.dart';
import 'native_bridge.dart';
import 'shop_previews.dart';
import 'skins_missions.dart';
import 'themes.dart';

class ShopScreen extends StatefulWidget {
  final GameEngine engine;
  final int selectedThemeIdx;
  final bool isDarkMode;
  final Future<void> Function(int) onSelectTheme;
  final VoidCallback onProfileUpdated;

  const ShopScreen({
    super.key,
    required this.engine,
    required this.selectedThemeIdx,
    required this.isDarkMode,
    required this.onSelectTheme,
    required this.onProfileUpdated,
  });

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen>
    with SingleTickerProviderStateMixin {
  int _category = 0;
  late int _themeIdx;
  late final AnimationController _previewCtrl;

  static const _categories = [
    (Icons.palette_outlined, 'Tema'),
    (Icons.brightness_7_outlined, 'Küre'),
    (Icons.auto_awesome_outlined, 'Kuyruk'),
    (Icons.adjust_rounded, 'Düğüm'),
    (Icons.blur_circular_rounded, 'Efekt'),
  ];

  GameTheme get _theme => gameThemes[_themeIdx].resolved(widget.isDarkMode);

  @override
  void initState() {
    super.initState();
    _themeIdx = widget.selectedThemeIdx;
    _previewCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )..repeat();
  }

  @override
  void dispose() {
    _previewCtrl.dispose();
    super.dispose();
  }

  bool get _isDev => widget.engine.devMode;
  String? _pendingKey;
  String? _prestigeHint;

  void _showPrestigeHint(String quest, String progress) {
    NativeBridge.hapticLight();
    setState(() {
      _pendingKey = null;
      _prestigeHint = 'Görev: $quest ($progress)';
    });
    Future.delayed(const Duration(milliseconds: 2400), () {
      if (!mounted) return;
      if (_prestigeHint == 'Görev: $quest ($progress)') {
        setState(() => _prestigeHint = null);
      }
    });
  }

  bool _confirmOrArmPurchase(String key) {
    if (_pendingKey == key) {
      _pendingKey = null;
      return true;
    }
    NativeBridge.playSound('shard');
    NativeBridge.hapticLight();
    setState(() {
      _prestigeHint = null;
      _pendingKey = key;
    });
    return false;
  }

  Future<void> _handleThemeTap(int idx) async {
    final item = gameThemes[idx];
    final unlocked =
        _isDev || widget.engine.profile.unlockedThemes.contains(idx);
    if (!unlocked) {
      if (item.prestigeQuest != null) {
        _showPrestigeHint(
            item.prestigeQuest!, '${widget.engine.bestScore} / 20000');
        return;
      }
      if (widget.engine.totalShards < item.cost) {
        NativeBridge.hapticLight();
        return;
      }
      if (!_confirmOrArmPurchase('theme_$idx')) return;
    } else {
      _pendingKey = null;
      _prestigeHint = null;
    }
    await widget.onSelectTheme(idx);
    if (!mounted) return;
    setState(() {
      _themeIdx = idx;
    });
  }

  Future<void> _handleSkinTap(int idx) async {
    final p = widget.engine.profile;
    final item = orbSkins[idx];
    final unlocked = _isDev || p.unlockedSkins.contains(idx);
    if (unlocked) {
      _pendingKey = null;
      _prestigeHint = null;
      p.selectedSkinIdx = idx;
      if (!_isDev) await NativeBridge.setInt('selected_skin', idx);
      NativeBridge.playSound('shard');
      NativeBridge.hapticLight();
    } else if (item.prestigeQuest != null) {
      _showPrestigeHint(item.prestigeQuest!, '${p.totalSlingshots} / 15');
      return;
    } else if (widget.engine.totalShards >= item.cost) {
      if (!_confirmOrArmPurchase('skin_$idx')) return;
      widget.engine.totalShards -= item.cost;
      await NativeBridge.setInt('total_shards', widget.engine.totalShards);
      await p.saveUnlockSkin(idx);
      p.selectedSkinIdx = idx;
      await NativeBridge.setInt('selected_skin', idx);
      NativeBridge.playSound('unlock');
      NativeBridge.hapticMedium();
    } else {
      NativeBridge.hapticLight();
      return;
    }
    widget.onProfileUpdated();
    if (mounted) setState(() {});
  }

  Future<void> _handleTrailTap(int idx) async {
    final p = widget.engine.profile;
    final item = trailStyles[idx];
    final unlocked = _isDev || p.unlockedTrails.contains(idx);
    if (unlocked) {
      _pendingKey = null;
      _prestigeHint = null;
      p.selectedTrailIdx = idx;
      if (!_isDev) await NativeBridge.setInt('selected_trail', idx);
      NativeBridge.playSound('shard');
      NativeBridge.hapticLight();
    } else if (item.prestigeQuest != null) {
      _showPrestigeHint(item.prestigeQuest!, 'x${p.allTimeMaxCombo} / x18');
      return;
    } else if (widget.engine.totalShards >= item.cost) {
      if (!_confirmOrArmPurchase('trail_$idx')) return;
      widget.engine.totalShards -= item.cost;
      await NativeBridge.setInt('total_shards', widget.engine.totalShards);
      await p.saveUnlockTrail(idx);
      p.selectedTrailIdx = idx;
      await NativeBridge.setInt('selected_trail', idx);
      NativeBridge.playSound('unlock');
      NativeBridge.hapticMedium();
    } else {
      NativeBridge.hapticLight();
      return;
    }
    widget.onProfileUpdated();
    if (mounted) setState(() {});
  }

  Future<void> _handleNodeTap(int idx) async {
    final p = widget.engine.profile;
    final item = nodeStyles[idx];
    final unlocked = _isDev || p.unlockedNodes.contains(idx);
    if (unlocked) {
      _pendingKey = null;
      _prestigeHint = null;
      p.selectedNodeIdx = idx;
      if (!_isDev) await NativeBridge.setInt('selected_node', idx);
      NativeBridge.playSound('shard');
      NativeBridge.hapticLight();
    } else if (item.prestigeQuest != null) {
      _showPrestigeHint(item.prestigeQuest!, '${p.totalShieldsSmashed} / 40');
      return;
    } else if (widget.engine.totalShards >= item.cost) {
      if (!_confirmOrArmPurchase('node_$idx')) return;
      widget.engine.totalShards -= item.cost;
      await NativeBridge.setInt('total_shards', widget.engine.totalShards);
      await p.saveUnlockNode(idx);
      p.selectedNodeIdx = idx;
      await NativeBridge.setInt('selected_node', idx);
      NativeBridge.playSound('unlock');
      NativeBridge.hapticMedium();
    } else {
      NativeBridge.hapticLight();
      return;
    }
    widget.onProfileUpdated();
    if (mounted) setState(() {});
  }

  Future<void> _handleImpactTap(int idx) async {
    final p = widget.engine.profile;
    final item = impactStyles[idx];
    final unlocked = _isDev || p.unlockedImpacts.contains(idx);
    if (unlocked) {
      _pendingKey = null;
      _prestigeHint = null;
      p.selectedImpactIdx = idx;
      if (!_isDev) await NativeBridge.setInt('selected_impact', idx);
      NativeBridge.playSound('shard');
      NativeBridge.hapticLight();
    } else if (item.prestigeQuest != null) {
      _showPrestigeHint(
          item.prestigeQuest!, '${widget.engine.hardcoreBest} / 5000');
      return;
    } else if (widget.engine.totalShards >= item.cost) {
      if (!_confirmOrArmPurchase('impact_$idx')) return;
      widget.engine.totalShards -= item.cost;
      await NativeBridge.setInt('total_shards', widget.engine.totalShards);
      await p.saveUnlockImpact(idx);
      p.selectedImpactIdx = idx;
      await NativeBridge.setInt('selected_impact', idx);
      NativeBridge.playSound('unlock');
      NativeBridge.hapticMedium();
    } else {
      NativeBridge.hapticLight();
      return;
    }
    widget.onProfileUpdated();
    if (mounted) setState(() {});
  }

  Future<void> _openPromoDialog() async {
    NativeBridge.playSound('shard');
    NativeBridge.hapticLight();
    final ctrl = TextEditingController();
    String? feedback;
    bool isSuccess = false;

    await showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Promosyon Kodu',
      barrierColor: Colors.black.withValues(alpha: _theme.isLight ? 0.30 : 0.60),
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
                  Future<void> submit() async {
                    final code = ctrl.text.trim().toUpperCase();
                    if (code.isEmpty) return;
                    if (_isDev) {
                      setDlgState(() {
                        isSuccess = false;
                        feedback = 'Geliştirici modunda kod kullanılamaz.';
                      });
                      NativeBridge.hapticLight();
                      return;
                    }
                    if (widget.engine.profile.redeemedPromos.contains(code)) {
                      setDlgState(() {
                        isSuccess = false;
                        feedback = 'Bu kod daha önce kullanıldı.';
                      });
                      NativeBridge.hapticLight();
                      return;
                    }
                    if (code == kPrestigePromoCode) {
                      final p = widget.engine.profile;
                      final pt =
                          gameThemes.indexWhere((e) => e.prestigeQuest != null);
                      final ps =
                          orbSkins.indexWhere((e) => e.prestigeQuest != null);
                      final ptr =
                          trailStyles.indexWhere((e) => e.prestigeQuest != null);
                      final pn =
                          nodeStyles.indexWhere((e) => e.prestigeQuest != null);
                      final pi =
                          impactStyles.indexWhere((e) => e.prestigeQuest != null);
                      if (pt >= 0) await p.saveUnlockTheme(pt);
                      if (ps >= 0) await p.saveUnlockSkin(ps);
                      if (ptr >= 0) await p.saveUnlockTrail(ptr);
                      if (pn >= 0) await p.saveUnlockNode(pn);
                      if (pi >= 0) await p.saveUnlockImpact(pi);
                      await p.saveRedeemPromo(code);
                      NativeBridge.playSound('mission');
                      NativeBridge.hapticHeavy();
                      widget.onProfileUpdated();
                      if (mounted) setState(() {});
                      setDlgState(() {
                        isSuccess = true;
                        feedback = '5 parçalık Prestij Seti açıldı!';
                        ctrl.clear();
                      });
                      return;
                    }
                    final reward = promoCodeRewards[code];
                    if (reward == null) {
                      setDlgState(() {
                        isSuccess = false;
                        feedback = 'Geçersiz promosyon kodu.';
                      });
                      NativeBridge.hapticLight();
                      return;
                    }
                    widget.engine.totalShards += reward;
                    await NativeBridge.setInt(
                        'total_shards', widget.engine.totalShards);
                    await widget.engine.profile.saveRedeemPromo(code);
                    NativeBridge.playSound('unlock');
                    NativeBridge.hapticMedium();
                    widget.onProfileUpdated();
                    if (mounted) setState(() {});
                    setDlgState(() {
                      isSuccess = true;
                      feedback = '+$reward ♦ hesabına eklendi!';
                      ctrl.clear();
                    });
                  }

                  return Material(
                    color: Colors.transparent,
                    child: Container(
                      width: MediaQuery.of(ctx).size.width - 48,
                      constraints: const BoxConstraints(maxWidth: 350),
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
                                'Promosyon Kodu',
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
                          const SizedBox(height: 12),
                          TextField(
                            controller: ctrl,
                            autofocus: true,
                            textCapitalization: TextCapitalization.characters,
                            style: TextStyle(
                              color: t.ink,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.5,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Kodu girin',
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
                            onSubmitted: (_) => submit(),
                          ),
                          if (feedback != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              feedback!,
                              style: TextStyle(
                                color: isSuccess ? t.gold : t.danger,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: submit,
                            child: Container(
                              width: double.infinity,
                              height: 46,
                              decoration: BoxDecoration(
                                color: t.nodeBody,
                                borderRadius: BorderRadius.circular(23),
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                'KULLAN',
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
  }

  @override
  Widget build(BuildContext context) {
    final t = _theme;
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
              // Clean editorial top navigation bar
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 6),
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
                    const SizedBox(width: 2),
                    Text(
                      'Mağaza',
                      style: TextStyle(
                        color: t.ink,
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.3,
                      ),
                    ),
                    if (_isDev) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: t.primary.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'DEV',
                          style: TextStyle(
                            color: t.primary,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ],
                    const Spacer(),
                    // Small Promo Code button
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _openPromoDialog,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: t.surface.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: t.ink.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.confirmation_number_outlined,
                              color: t.ink.withValues(alpha: 0.72),
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Kod',
                              style: TextStyle(
                                color: t.ink.withValues(alpha: 0.82),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: t.surface.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: t.ink.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.diamond_rounded, color: t.gold, size: 15),
                          const SizedBox(width: 5),
                          Text(
                            '${widget.engine.totalShards}',
                            style: TextStyle(
                              color: t.ink,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Full-width 5-tab segmented control — fits 100% on every screen with zero scrolling
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Container(
                  height: 52,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: t.ink.withValues(alpha: t.isLight ? 0.055 : 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: t.ink.withValues(alpha: 0.06),
                    ),
                  ),
                  child: Stack(
                    children: [
                      // Smooth sliding active capsule
                      AnimatedAlign(
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        alignment: Alignment(-1.0 + _category * 0.5, 0.0),
                        child: FractionallySizedBox(
                          widthFactor: 0.2,
                          heightFactor: 1.0,
                          child: Container(
                            decoration: BoxDecoration(
                              color: t.surface,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: t.isLight ? 0.08 : 0.32,
                                  ),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // 5 equal-width category buttons
                      Row(
                        children: List.generate(_categories.length, (idx) {
                          final active = idx == _category;
                          final item = _categories[idx];
                          return Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                if (_category == idx) return;
                                NativeBridge.playSound('shard');
                                NativeBridge.hapticLight();
                                setState(() {
                                  _category = idx;
                                  _pendingKey = null;
                                });
                              },
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    item.$1,
                                    size: 17,
                                    color: active
                                        ? t.primary
                                        : t.ink.withValues(alpha: 0.48),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.$2,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: active
                                          ? t.ink
                                          : t.ink.withValues(alpha: 0.5),
                                      fontSize: 10.5,
                                      fontWeight: active
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
              ),

              // 2-Column Tactile Shop Grid with smooth category transitions + confirm toast
              Expanded(
                child: Stack(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeIn,
                      child: KeyedSubtree(
                        key: ValueKey(_category),
                        child: _buildGrid(t),
                      ),
                    ),
                    // Subtle floating confirm or Prestige quest toast pill
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 16,
                      child: IgnorePointer(
                        child: Center(
                          child: AnimatedSlide(
                            duration: const Duration(milliseconds: 200),
                            curve: Curves.easeOutCubic,
                            offset: (_pendingKey != null || _prestigeHint != null)
                                ? Offset.zero
                                : const Offset(0, 0.8),
                            child: AnimatedOpacity(
                              duration: const Duration(milliseconds: 180),
                              opacity: (_pendingKey != null || _prestigeHint != null)
                                  ? 1.0
                                  : 0.0,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: t.nodeBody,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.25),
                                      blurRadius: 14,
                                      offset: const Offset(0, 5),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  _prestigeHint ?? 'Satın almak için tekrar tıkla',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: t.gold,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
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
  }

  Future<void> _handlePolishTap(int category, int idx, int baseCost) async {
    final p = widget.engine.profile;
    final cost = starPolishCost(baseCost);
    final alreadyPolished = (category == 0 && p.polishedThemes.contains(idx)) ||
        (category == 1 && p.polishedSkins.contains(idx)) ||
        (category == 2 && p.polishedTrails.contains(idx)) ||
        (category == 3 && p.polishedNodes.contains(idx)) ||
        (category == 4 && p.polishedImpacts.contains(idx));
    if (alreadyPolished) return;

    if (!_isDev && widget.engine.totalShards < cost) {
      NativeBridge.hapticLight();
      return;
    }
    if (!_isDev && !_confirmOrArmPurchase('polish_${category}_$idx')) return;

    if (!_isDev) {
      widget.engine.totalShards -= cost;
      await NativeBridge.setInt('total_shards', widget.engine.totalShards);
      if (category == 0) await p.savePolishTheme(idx);
      if (category == 1) await p.savePolishSkin(idx);
      if (category == 2) await p.savePolishTrail(idx);
      if (category == 3) await p.savePolishNode(idx);
      if (category == 4) await p.savePolishImpact(idx);
    } else {
      if (category == 0) p.polishedThemes.add(idx);
      if (category == 1) p.polishedSkins.add(idx);
      if (category == 2) p.polishedTrails.add(idx);
      if (category == 3) p.polishedNodes.add(idx);
      if (category == 4) p.polishedImpacts.add(idx);
    }
    NativeBridge.playSound('unlock');
    NativeBridge.hapticHeavy();
    widget.onProfileUpdated();
    if (mounted) setState(() {});
  }

  Widget _buildGrid(GameTheme t) {
    final p = widget.engine.profile;
    final int count;
    if (_category == 0) {
      count = gameThemes.length;
    } else if (_category == 1) {
      count = orbSkins.length;
    } else if (_category == 2) {
      count = trailStyles.length;
    } else if (_category == 3) {
      count = nodeStyles.length;
    } else {
      count = impactStyles.length;
    }

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 60),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.70,
      ),
      itemCount: count,
      itemBuilder: (_, i) {
        if (_category == 0) {
          final pal = gameThemes[i].resolved(widget.isDarkMode);
          final unlocked = _isDev || p.unlockedThemes.contains(i);
          final selected = _themeIdx == i;
          return _gridCard(
            t: t,
            title: pal.name,
            subtitle: pal.subtitle,
            cost: pal.cost,
            prestigeQuest: pal.prestigeQuest,
            isMythic: pal.isMythic,
            isLuxury: pal.cost >= 6000 || pal.prestigeQuest != null || pal.isMythic,
            unlocked: unlocked,
            selected: selected,
            confirming: _pendingKey == 'theme_$i',
            polished: p.polishedThemes.contains(i),
            polishCost: starPolishCost(pal.cost),
            confirmingPolish: _pendingKey == 'polish_0_$i',
            onPolishTap: () => _handlePolishTap(0, i, pal.cost),
            preview: ThemeScenePreview(
              pal: pal,
              anim: _previewCtrl,
              size: 74,
              tierIndex: i,
            ),
            onTap: () => _handleThemeTap(i),
          );
        } else if (_category == 1) {
          final s = orbSkins[i];
          return _gridCard(
            t: t,
            title: s.name,
            subtitle: s.desc,
            cost: s.cost,
            prestigeQuest: s.prestigeQuest,
            isMythic: s.isMythic,
            isLuxury: s.cost >= 5000 || s.prestigeQuest != null || s.isMythic,
            unlocked: _isDev || p.unlockedSkins.contains(i),
            selected: p.selectedSkinIdx == i,
            confirming: _pendingKey == 'skin_$i',
            polished: p.polishedSkins.contains(i),
            polishCost: starPolishCost(s.cost),
            confirmingPolish: _pendingKey == 'polish_1_$i',
            onPolishTap: () => _handlePolishTap(1, i, s.cost),
            preview: CosmeticPreviewBox(
              theme: t,
              anim: _previewCtrl,
              size: 74,
              orb: s.type,
            ),
            onTap: () => _handleSkinTap(i),
          );
        } else if (_category == 2) {
          final tr = trailStyles[i];
          return _gridCard(
            t: t,
            title: tr.name,
            subtitle: tr.desc,
            cost: tr.cost,
            prestigeQuest: tr.prestigeQuest,
            isMythic: tr.isMythic,
            isLuxury: tr.cost >= 4500 || tr.prestigeQuest != null || tr.isMythic,
            unlocked: _isDev || p.unlockedTrails.contains(i),
            selected: p.selectedTrailIdx == i,
            confirming: _pendingKey == 'trail_$i',
            polished: p.polishedTrails.contains(i),
            polishCost: starPolishCost(tr.cost),
            confirmingPolish: _pendingKey == 'polish_2_$i',
            onPolishTap: () => _handlePolishTap(2, i, tr.cost),
            preview: CosmeticPreviewBox(
              theme: t,
              anim: _previewCtrl,
              size: 74,
              trail: tr.type,
            ),
            onTap: () => _handleTrailTap(i),
          );
        } else if (_category == 3) {
          final ns = nodeStyles[i];
          return _gridCard(
            t: t,
            title: ns.name,
            subtitle: ns.desc,
            cost: ns.cost,
            prestigeQuest: ns.prestigeQuest,
            isMythic: ns.isMythic,
            isLuxury: ns.cost >= 5500 || ns.prestigeQuest != null || ns.isMythic,
            unlocked: _isDev || p.unlockedNodes.contains(i),
            selected: p.selectedNodeIdx == i,
            confirming: _pendingKey == 'node_$i',
            polished: p.polishedNodes.contains(i),
            polishCost: starPolishCost(ns.cost),
            confirmingPolish: _pendingKey == 'polish_3_$i',
            onPolishTap: () => _handlePolishTap(3, i, ns.cost),
            preview: CosmeticPreviewBox(
              theme: t,
              anim: _previewCtrl,
              size: 74,
              node: ns.type,
            ),
            onTap: () => _handleNodeTap(i),
          );
        } else {
          final imp = impactStyles[i];
          return _gridCard(
            t: t,
            title: imp.name,
            subtitle: imp.desc,
            cost: imp.cost,
            prestigeQuest: imp.prestigeQuest,
            isMythic: imp.isMythic,
            isLuxury: imp.cost >= 4500 || imp.prestigeQuest != null || imp.isMythic,
            unlocked: _isDev || p.unlockedImpacts.contains(i),
            selected: p.selectedImpactIdx == i,
            confirming: _pendingKey == 'impact_$i',
            polished: p.polishedImpacts.contains(i),
            polishCost: starPolishCost(imp.cost),
            confirmingPolish: _pendingKey == 'polish_4_$i',
            onPolishTap: () => _handlePolishTap(4, i, imp.cost),
            preview: CosmeticPreviewBox(
              theme: t,
              anim: _previewCtrl,
              size: 74,
              impact: imp.type,
            ),
            onTap: () => _handleImpactTap(i),
          );
        }
      },
    );
  }

  Widget _gridCard({
    required GameTheme t,
    required String title,
    required String subtitle,
    required int cost,
    String? prestigeQuest,
    bool isMythic = false,
    required bool isLuxury,
    required bool unlocked,
    required bool selected,
    required bool confirming,
    required bool polished,
    required int polishCost,
    required bool confirmingPolish,
    required VoidCallback onPolishTap,
    required Widget preview,
    required VoidCallback onTap,
  }) {
    final isPrestige = prestigeQuest != null;
    final canAfford = !isPrestige && widget.engine.totalShards >= cost;
    final canAffordPolish = _isDev || widget.engine.totalShards >= polishCost;
    const mythicCyan = Color(0xFF00D4FF);
    const starGold = Color(0xFFFFD166);
    return _ShopCardTap(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
        decoration: BoxDecoration(
          color: t.surface.withValues(alpha: selected || confirming ? 1.0 : 0.84),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: confirming || confirmingPolish
                ? t.gold
                : (polished
                    ? starGold.withValues(alpha: 0.92)
                    : (selected
                        ? t.ink
                        : (isMythic
                            ? mythicCyan.withValues(alpha: 0.78)
                            : (isPrestige
                                ? t.gold.withValues(alpha: 0.65)
                                : (isLuxury
                                    ? t.gold.withValues(alpha: 0.36)
                                    : t.ink.withValues(alpha: 0.08)))))),
            width: confirming || confirmingPolish || polished || selected || isPrestige || isMythic
                ? 1.75
                : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: (polished
                      ? starGold
                      : (isMythic ? mythicCyan : Colors.black))
                  .withValues(
                alpha: polished
                    ? 0.22
                    : (isMythic
                        ? 0.16
                        : (t.isLight
                            ? (selected || confirming ? 0.08 : 0.04)
                            : 0.28)),
              ),
              blurRadius: selected || confirming || polished || isMythic ? 16 : 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Dedicated unobstructed top row for Prestige/Mythic badge + Star Polish CTA
            SizedBox(
              height: 22,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (isPrestige || isMythic)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: (isMythic ? mythicCyan : t.gold)
                            .withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: (isMythic ? mythicCyan : t.gold)
                              .withValues(alpha: 0.55),
                        ),
                      ),
                      child: Text(
                        isMythic ? 'MİTİK' : 'PRESTİJ',
                        style: TextStyle(
                          color: isMythic ? mythicCyan : t.gold,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    )
                  else
                    const SizedBox.shrink(),
                  if (unlocked && polished)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6.5, vertical: 2),
                      decoration: BoxDecoration(
                        color: starGold.withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: starGold.withValues(alpha: 0.72),
                          width: 0.9,
                        ),
                      ),
                      child: const Text(
                        '★ CİLALI',
                        style: TextStyle(
                          color: starGold,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    )
                  else if (unlocked)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onPolishTap,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7.5, vertical: 3),
                        decoration: BoxDecoration(
                          color: confirmingPolish
                              ? starGold
                              : (canAffordPolish
                                  ? starGold.withValues(alpha: 0.16)
                                  : t.ink.withValues(alpha: 0.06)),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: confirmingPolish
                                ? starGold
                                : (canAffordPolish
                                    ? starGold.withValues(alpha: 0.62)
                                    : t.ink.withValues(alpha: 0.14)),
                            width: 0.9,
                          ),
                        ),
                        child: Text(
                          confirmingPolish ? '★ ONAYLA' : '★ $polishCost♦',
                          style: TextStyle(
                            color: confirmingPolish
                                ? Colors.black
                                : (canAffordPolish
                                    ? t.gold
                                    : t.ink.withValues(alpha: 0.38)),
                            fontSize: 8.8,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    )
                  else if (isLuxury)
                    Icon(
                      isMythic
                          ? Icons.diamond_rounded
                          : (isPrestige
                              ? Icons.workspace_premium_rounded
                              : Icons.auto_awesome_rounded),
                      size: (isPrestige || isMythic) ? 15 : 13,
                      color: (isMythic ? mythicCyan : t.gold).withValues(
                          alpha: (isPrestige || isMythic) ? 0.95 : 0.78),
                    )
                  else
                    const SizedBox.shrink(),
                ],
              ),
            ),
            preview,
            Column(
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: t.ink,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: t.ink.withValues(alpha: 0.5),
                        fontSize: 10.8,
                      ),
                    ),
                  ],
                ),
                // Clean tactile footer CTA
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  height: 31,
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: confirming
                        ? t.gold
                        : (selected
                            ? t.nodeBody
                            : (unlocked
                                ? t.ink.withValues(alpha: 0.06)
                                : (isPrestige
                                    ? t.gold.withValues(alpha: 0.13)
                                    : (canAfford
                                        ? t.gold.withValues(alpha: 0.17)
                                        : t.ink.withValues(alpha: 0.04))))),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    confirming
                        ? 'Tekrar tıkla'
                        : (selected
                            ? 'Seçili'
                            : (unlocked
                                ? 'Kullan'
                                : (isPrestige ? prestigeQuest : '$cost ♦'))),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: confirming
                          ? Colors.white
                          : (selected
                              ? const Color(0xFFF7F5F0)
                              : (unlocked
                                  ? t.ink.withValues(alpha: 0.78)
                                  : (isPrestige || canAfford
                                      ? t.gold
                                      : t.ink.withValues(alpha: 0.4)))),
                      fontSize: isPrestige && !unlocked ? 10.2 : 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
  }
}

class _ShopCardTap extends StatefulWidget {
  final VoidCallback onTap;
  final Widget child;

  const _ShopCardTap({required this.onTap, required this.child});

  @override
  State<_ShopCardTap> createState() => _ShopCardTapState();
}

class _ShopCardTapState extends State<_ShopCardTap> {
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
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
