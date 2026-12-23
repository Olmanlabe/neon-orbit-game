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

  bool _confirmOrArmPurchase(String key) {
    if (_pendingKey == key) {
      _pendingKey = null;
      return true;
    }
    NativeBridge.playSound('shard');
    NativeBridge.hapticLight();
    setState(() {
      _pendingKey = key;
    });
    return false;
  }

  Future<void> _handleThemeTap(int idx) async {
    final unlocked =
        _isDev || widget.engine.profile.unlockedThemes.contains(idx);
    final cost = gameThemes[idx].cost;
    if (!unlocked) {
      if (widget.engine.totalShards < cost) {
        NativeBridge.hapticLight();
        return;
      }
      if (!_confirmOrArmPurchase('theme_$idx')) return;
    } else {
      _pendingKey = null;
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
      p.selectedSkinIdx = idx;
      if (!_isDev) await NativeBridge.setInt('selected_skin', idx);
      NativeBridge.playSound('shard');
      NativeBridge.hapticLight();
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
      p.selectedTrailIdx = idx;
      if (!_isDev) await NativeBridge.setInt('selected_trail', idx);
      NativeBridge.playSound('shard');
      NativeBridge.hapticLight();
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
      p.selectedNodeIdx = idx;
      if (!_isDev) await NativeBridge.setInt('selected_node', idx);
      NativeBridge.playSound('shard');
      NativeBridge.hapticLight();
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
      p.selectedImpactIdx = idx;
      if (!_isDev) await NativeBridge.setInt('selected_impact', idx);
      NativeBridge.playSound('shard');
      NativeBridge.hapticLight();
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
      pageBuilder: (_, __, ___) => const SizedBox.shrink(),
      transitionBuilder: (ctx, anim, _, __) {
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
                    final reward = promoCodeRewards[code];
                    if (reward == null) {
                      setDlgState(() {
                        isSuccess = false;
                        feedback = 'Geçersiz promosyon kodu.';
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
                    // Subtle floating "Satın almak için tekrar tıkla" pill
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 16,
                      child: IgnorePointer(
                        child: Center(
                          child: AnimatedSlide(
                            duration: const Duration(milliseconds: 200),
                            curve: Curves.easeOutCubic,
                            offset: _pendingKey != null
                                ? Offset.zero
                                : const Offset(0, 0.8),
                            child: AnimatedOpacity(
                              duration: const Duration(milliseconds: 180),
                              opacity: _pendingKey != null ? 1.0 : 0.0,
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
                                  'Satın almak için tekrar tıkla',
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
        childAspectRatio: 0.78,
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
            isLuxury: pal.cost >= 800,
            unlocked: unlocked,
            selected: selected,
            confirming: _pendingKey == 'theme_$i',
            preview: ThemeScenePreview(
              pal: pal,
              anim: _previewCtrl,
              size: 86,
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
            isLuxury: s.cost >= 750,
            unlocked: _isDev || p.unlockedSkins.contains(i),
            selected: p.selectedSkinIdx == i,
            confirming: _pendingKey == 'skin_$i',
            preview: CosmeticPreviewBox(
              theme: t,
              anim: _previewCtrl,
              size: 86,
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
            isLuxury: tr.cost >= 720,
            unlocked: _isDev || p.unlockedTrails.contains(i),
            selected: p.selectedTrailIdx == i,
            confirming: _pendingKey == 'trail_$i',
            preview: CosmeticPreviewBox(
              theme: t,
              anim: _previewCtrl,
              size: 86,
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
            isLuxury: ns.cost >= 800,
            unlocked: _isDev || p.unlockedNodes.contains(i),
            selected: p.selectedNodeIdx == i,
            confirming: _pendingKey == 'node_$i',
            preview: CosmeticPreviewBox(
              theme: t,
              anim: _previewCtrl,
              size: 86,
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
            isLuxury: imp.cost >= 750,
            unlocked: _isDev || p.unlockedImpacts.contains(i),
            selected: p.selectedImpactIdx == i,
            confirming: _pendingKey == 'impact_$i',
            preview: CosmeticPreviewBox(
              theme: t,
              anim: _previewCtrl,
              size: 86,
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
    required bool isLuxury,
    required bool unlocked,
    required bool selected,
    required bool confirming,
    required Widget preview,
    required VoidCallback onTap,
  }) {
    final canAfford = widget.engine.totalShards >= cost;
    return _ShopCardTap(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 11),
        decoration: BoxDecoration(
          color: t.surface.withValues(alpha: selected || confirming ? 1.0 : 0.84),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: confirming
                ? t.gold
                : (selected
                    ? t.ink
                    : (isLuxury
                        ? t.gold.withValues(alpha: 0.36)
                        : t.ink.withValues(alpha: 0.08))),
            width: confirming || selected ? 1.6 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: t.isLight ? (selected || confirming ? 0.08 : 0.04) : 0.28,
              ),
              blurRadius: selected || confirming ? 16 : 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            if (isLuxury)
              Positioned(
                top: 0,
                right: 0,
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 13,
                  color: t.gold.withValues(alpha: 0.78),
                ),
              ),
            Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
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
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: confirming
                        ? t.gold
                        : (selected
                            ? t.nodeBody
                            : (unlocked
                                ? t.ink.withValues(alpha: 0.06)
                                : (canAfford
                                    ? t.gold.withValues(alpha: 0.17)
                                    : t.ink.withValues(alpha: 0.04)))),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    confirming
                        ? 'Tekrar tıkla'
                        : (selected
                            ? 'Seçili'
                            : (unlocked ? 'Kullan' : '$cost ♦')),
                    style: TextStyle(
                      color: confirming
                          ? Colors.white
                          : (selected
                              ? const Color(0xFFF7F5F0)
                              : (unlocked
                                  ? t.ink.withValues(alpha: 0.78)
                                  : (canAfford
                                      ? t.gold
                                      : t.ink.withValues(alpha: 0.4)))),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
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
