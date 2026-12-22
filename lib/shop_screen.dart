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

class _ShopScreenState extends State<ShopScreen> {
  int _category = 0;
  late int _themeIdx;

  static const _categories = [
    'Temalar',
    'Küreler',
    'Kuyruklar',
    'Düğümler',
    'Efektler',
  ];

  GameTheme get _theme => gameThemes[_themeIdx].resolved(widget.isDarkMode);

  @override
  void initState() {
    super.initState();
    _themeIdx = widget.selectedThemeIdx;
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
                padding: const EdgeInsets.fromLTRB(8, 8, 20, 4),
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
                      'Mağaza',
                      style: TextStyle(
                        color: t.ink,
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.diamond_rounded, color: t.gold, size: 17),
                    const SizedBox(width: 5),
                    Text(
                      '${widget.engine.totalShards}',
                      style: TextStyle(
                        color: t.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              // Editorial underline category tabs
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: _categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 22),
                  itemBuilder: (_, idx) {
                    final active = idx == _category;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _category = idx),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _categories[idx],
                            style: TextStyle(
                              color: active
                                  ? t.ink
                                  : t.ink.withValues(alpha: 0.45),
                              fontSize: 14,
                              fontWeight:
                                  active ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 6),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            height: 2,
                            width: active ? 24 : 0,
                            decoration: BoxDecoration(
                              color: t.primary,
                              borderRadius: BorderRadius.circular(1),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Divider(
                height: 1,
                thickness: 1,
                color: t.ink.withValues(alpha: 0.08),
              ),
              // 2-Column Tactile Shop Grid
              Expanded(
                child: _buildGrid(t),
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
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.84,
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
            unlocked: unlocked,
            selected: selected,
            preview: _themePreview(pal),
            onTap: () => _handleThemeTap(i),
          );
        } else if (_category == 1) {
          final s = orbSkins[i];
          return _gridCard(
            t: t,
            title: s.name,
            subtitle: s.desc,
            cost: s.cost,
            unlocked: p.unlockedSkins.contains(i),
            selected: p.selectedSkinIdx == i,
            preview: CosmeticPreviewBox(theme: t, size: 68, orb: s.type),
            onTap: () => _handleSkinTap(i),
          );
        } else if (_category == 2) {
          final tr = trailStyles[i];
          return _gridCard(
            t: t,
            title: tr.name,
            subtitle: tr.desc,
            cost: tr.cost,
            unlocked: p.unlockedTrails.contains(i),
            selected: p.selectedTrailIdx == i,
            preview: CosmeticPreviewBox(theme: t, size: 68, trail: tr.type),
            onTap: () => _handleTrailTap(i),
          );
        } else if (_category == 3) {
          final ns = nodeStyles[i];
          return _gridCard(
            t: t,
            title: ns.name,
            subtitle: ns.desc,
            cost: ns.cost,
            unlocked: p.unlockedNodes.contains(i),
            selected: p.selectedNodeIdx == i,
            preview: CosmeticPreviewBox(theme: t, size: 68, node: ns.type),
            onTap: () => _handleNodeTap(i),
          );
        } else {
          final imp = impactStyles[i];
          return _gridCard(
            t: t,
            title: imp.name,
            subtitle: imp.desc,
            cost: imp.cost,
            unlocked: p.unlockedImpacts.contains(i),
            selected: p.selectedImpactIdx == i,
            preview: CosmeticPreviewBox(theme: t, size: 68, impact: imp.type),
            onTap: () => _handleImpactTap(i),
          );
        }
      },
    );
  }

  Widget _themePreview(GameTheme pal) {
    return Container(
      width: 68,
      height: 68,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [pal.bgTop, pal.bgBottom],
        ),
        border: Border.all(
          color: pal.ink.withValues(alpha: 0.10),
        ),
      ),
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: pal.nodeBody,
                border: Border.all(color: pal.accent, width: 2),
              ),
            ),
            Transform.translate(
              offset: const Offset(13, -13),
              child: Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: pal.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _gridCard({
    required GameTheme t,
    required String title,
    required String subtitle,
    required int cost,
    required bool unlocked,
    required bool selected,
    required Widget preview,
    required VoidCallback onTap,
  }) {
    final canAfford = widget.engine.totalShards >= cost;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
        decoration: BoxDecoration(
          color: t.surface.withValues(alpha: selected ? 1.0 : 0.78),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? t.ink
                : t.ink.withValues(alpha: 0.08),
            width: selected ? 1.6 : 1.0,
          ),
        ),
        child: Column(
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
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            // Clean footer status
            Container(
              height: 30,
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected
                    ? t.nodeBody
                    : (unlocked
                        ? t.ink.withValues(alpha: 0.06)
                        : (canAfford
                            ? t.gold.withValues(alpha: 0.16)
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
                          ? t.ink.withValues(alpha: 0.75)
                          : (canAfford
                              ? t.gold
                              : t.ink.withValues(alpha: 0.38))),
                  fontSize: 12,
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
