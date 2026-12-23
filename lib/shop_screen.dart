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

  Future<void> _handleThemeTap(int idx) async {
    final unlocked = widget.engine.profile.unlockedThemes.contains(idx);
    final cost = gameThemes[idx].cost;
    if (!unlocked && widget.engine.totalShards < cost) {
      NativeBridge.hapticLight();
      return;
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
    final unlocked = p.unlockedSkins.contains(idx);
    if (unlocked) {
      p.selectedSkinIdx = idx;
      await NativeBridge.setInt('selected_skin', idx);
      NativeBridge.playSound('shard');
      NativeBridge.hapticLight();
    } else if (widget.engine.totalShards >= item.cost) {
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
    final unlocked = p.unlockedTrails.contains(idx);
    if (unlocked) {
      p.selectedTrailIdx = idx;
      await NativeBridge.setInt('selected_trail', idx);
      NativeBridge.playSound('shard');
      NativeBridge.hapticLight();
    } else if (widget.engine.totalShards >= item.cost) {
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
    final unlocked = p.unlockedNodes.contains(idx);
    if (unlocked) {
      p.selectedNodeIdx = idx;
      await NativeBridge.setInt('selected_node', idx);
      NativeBridge.playSound('shard');
      NativeBridge.hapticLight();
    } else if (widget.engine.totalShards >= item.cost) {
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
    final unlocked = p.unlockedImpacts.contains(idx);
    if (unlocked) {
      p.selectedImpactIdx = idx;
      await NativeBridge.setInt('selected_impact', idx);
      NativeBridge.playSound('shard');
      NativeBridge.hapticLight();
    } else if (widget.engine.totalShards >= item.cost) {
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
                padding: const EdgeInsets.fromLTRB(8, 8, 18, 6),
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
                    const Spacer(),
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
                                setState(() => _category = idx);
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

              // 2-Column Tactile Shop Grid with smooth category transitions
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeIn,
                  child: KeyedSubtree(
                    key: ValueKey(_category),
                    child: _buildGrid(t),
                  ),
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
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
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
          final unlocked = p.unlockedThemes.contains(i);
          final selected = _themeIdx == i;
          return _gridCard(
            t: t,
            title: pal.name,
            subtitle: pal.subtitle,
            cost: pal.cost,
            isLuxury: pal.cost >= 800,
            unlocked: unlocked,
            selected: selected,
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
            unlocked: p.unlockedSkins.contains(i),
            selected: p.selectedSkinIdx == i,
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
            unlocked: p.unlockedTrails.contains(i),
            selected: p.selectedTrailIdx == i,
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
            unlocked: p.unlockedNodes.contains(i),
            selected: p.selectedNodeIdx == i,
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
            unlocked: p.unlockedImpacts.contains(i),
            selected: p.selectedImpactIdx == i,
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
          color: t.surface.withValues(alpha: selected ? 1.0 : 0.84),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? t.ink
                : (isLuxury
                    ? t.gold.withValues(alpha: 0.36)
                    : t.ink.withValues(alpha: 0.08)),
            width: selected ? 1.6 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: t.isLight ? (selected ? 0.08 : 0.04) : 0.28,
              ),
              blurRadius: selected ? 16 : 10,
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
                Container(
                  height: 31,
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected
                        ? t.nodeBody
                        : (unlocked
                            ? t.ink.withValues(alpha: 0.06)
                            : (canAfford
                                ? t.gold.withValues(alpha: 0.17)
                                : t.ink.withValues(alpha: 0.04))),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    selected
                        ? 'Seçili'
                        : (unlocked ? 'Kullan' : '$cost ♦'),
                    style: TextStyle(
                      color: selected
                          ? const Color(0xFFF7F5F0)
                          : (unlocked
                              ? t.ink.withValues(alpha: 0.78)
                              : (canAfford
                                  ? t.gold
                                  : t.ink.withValues(alpha: 0.4))),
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
