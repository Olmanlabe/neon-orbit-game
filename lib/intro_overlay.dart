import 'dart:math';
import 'package:flutter/material.dart';
import 'native_bridge.dart';
import 'themes.dart';

/// Shared exact vertical offset (below SafeArea top) for the "ORBELIS" wordmark
/// so the intro glides pixel-for-pixel into the exact main menu header position
/// with zero snap or teleport.
const double kOrbelisTitleTopOffset = 94.0;

TextStyle orbelisTitleStyle({
  required Color color,
  double letterSpacing = 6.5,
}) {
  return TextStyle(
    color: color,
    fontSize: 38,
    fontWeight: FontWeight.w300,
    letterSpacing: letterSpacing,
    height: 1.0,
    decoration: TextDecoration.none,
  );
}

/// Multi-stage cinematic launch intro for Orbelis:
/// 0.00 - 0.07: Ultra-brief black screen
/// 0.07 - 0.38: Golden spark -> orbital ring draws itself -> glowing orb sweeps with comet tail
/// 0.38 - 0.62: Ring expands & dissolves; "ORBELIS" materializes at center
/// 0.62 - 1.00: "ORBELIS" glides smoothly to kOrbelisTitleTopOffset while black backdrop
///              fades smoothly into the frosted live main screen (notifying parent for UI fade-in)
class LaunchIntroOverlay extends StatefulWidget {
  final GameTheme theme;
  final ValueChanged<double>? onRevealProgress;
  final VoidCallback onFinished;

  const LaunchIntroOverlay({
    super.key,
    required this.theme,
    this.onRevealProgress,
    required this.onFinished,
  });

  @override
  State<LaunchIntroOverlay> createState() => _LaunchIntroOverlayState();
}

class _LaunchIntroOverlayState extends State<LaunchIntroOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _chimePlayed = false;
  double _lastReveal = -1.0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2700),
    )
      ..addListener(() {
        if (!_chimePlayed && _ctrl.value >= 0.36) {
          _chimePlayed = true;
          NativeBridge.playSound('unlock');
        }
        final reveal = Curves.easeOutCubic.transform(
          _interval(_ctrl.value, 0.66, 0.98),
        );
        if ((reveal - _lastReveal).abs() > 0.005) {
          _lastReveal = reveal;
          widget.onRevealProgress?.call(reveal);
        }
      })
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          widget.onRevealProgress?.call(1.0);
          widget.onFinished();
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  double _interval(double v, double start, double end) {
    if (v <= start) return 0.0;
    if (v >= end) return 1.0;
    return (v - start) / (end - start);
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    final screenH = MediaQuery.of(context).size.height;
    final targetTopY = topPad + kOrbelisTitleTopOffset;
    // Center Y accounts for the 38px text height so it sits visually dead-center
    final centerY = screenH * 0.46 - 19.0;

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final v = _ctrl.value;

        // Backdrop fade: solid obsidian-black until 0.62, then smoothly reveals main screen
        final bgReveal = Curves.easeInOutCubic.transform(_interval(v, 0.62, 0.96));
        final bgOpacity = (1.0 - bgReveal).clamp(0.0, 1.0);

        // Title appear (0.35..0.55) and upward glide (0.60..0.95)
        final titleAppear =
            Curves.easeOutCubic.transform(_interval(v, 0.35, 0.55));
        final titleGlide =
            Curves.easeInOutCubic.transform(_interval(v, 0.60, 0.95));
        final titleY = centerY + (targetTopY - centerY) * titleGlide;
        final letterSpace = 14.0 - 7.5 * titleAppear;
        final titleColor = Color.lerp(
          const Color(0xFFF7F5F0),
          widget.theme.ink,
          bgReveal,
        )!;

        return IgnorePointer(
          ignoring: bgReveal > 0.72,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Black curtain fading slowly into the frosted live main screen
              if (bgOpacity > 0.004)
                Container(
                  color: const Color(0xFF07080C).withValues(alpha: bgOpacity),
                ),

              // Kinetic orbital ring, comet orb & golden particles
              CustomPaint(
                painter: _IntroFxPainter(
                  progress: v,
                  accent: widget.theme.accent,
                  primary: widget.theme.primary,
                  gold: widget.theme.gold,
                ),
                size: Size.infinite,
              ),

              // Title "ORBELIS" gliding pixel-perfectly into main menu header position
              if (titleAppear > 0.01)
                Positioned(
                  left: 0,
                  right: 0,
                  top: titleY,
                  child: Opacity(
                    opacity: titleAppear,
                    child: Text(
                      'ORBELIS',
                      textAlign: TextAlign.center,
                      style: orbelisTitleStyle(
                        color: titleColor,
                        letterSpacing: letterSpace,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _IntroFxPainter extends CustomPainter {
  final double progress;
  final Color accent;
  final Color primary;
  final Color gold;

  _IntroFxPainter({
    required this.progress,
    required this.accent,
    required this.primary,
    required this.gold,
  });

  double _iv(double a, double b) {
    if (progress <= a) return 0.0;
    if (progress >= b) return 1.0;
    return (progress - a) / (b - a);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (progress < 0.06 || progress > 0.78) return;

    final cx = size.width / 2;
    final cy = size.height * 0.46;
    final center = Offset(cx, cy);

    // Phase 1: Initial spark ignition (0.06..0.22)
    final sparkIn = Curves.easeOut.transform(_iv(0.06, 0.16));
    final sparkFade = 1.0 - Curves.easeIn.transform(_iv(0.18, 0.34));
    if (sparkIn > 0 && sparkFade > 0) {
      final sr = (6.0 + sparkIn * 24.0) * 2.2;
      canvas.drawCircle(
        center,
        sr,
        Paint()
          ..shader = RadialGradient(
            colors: [
              primary.withValues(alpha: 0.55 * sparkFade),
              primary.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: sr)),
      );
      canvas.drawCircle(
        center,
        4.5 * sparkFade,
        Paint()..color = Colors.white.withValues(alpha: sparkFade),
      );
    }

    // Phase 2: Golden orbital ring draws itself & expands outward on reveal
    final ringDraw = Curves.easeOutCubic.transform(_iv(0.10, 0.36));
    final ringExpand = Curves.easeInCubic.transform(_iv(0.36, 0.68));
    final ringFade = 1.0 - ringExpand;
    if (ringDraw > 0 && ringFade > 0.01) {
      final baseR = 54.0 + ringExpand * 130.0;
      final rect = Rect.fromCircle(center: center, radius: baseR);

      // Soft outer glow ring
      canvas.drawArc(
        rect,
        -pi / 2,
        2 * pi * ringDraw,
        false,
        Paint()
          ..color = accent.withValues(alpha: 0.22 * ringFade)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8.0,
      );
      // Crisp brushed-gold ring
      canvas.drawArc(
        rect,
        -pi / 2,
        2 * pi * ringDraw,
        false,
        Paint()
          ..color = accent.withValues(alpha: 0.9 * ringFade)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );

      // Secondary inner counter-rotating delicate ring
      final innerR = 36.0 + ringExpand * 70.0;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: innerR),
        pi / 2 + progress * 4.0,
        pi * 1.3 * ringDraw,
        false,
        Paint()
          ..color = gold.withValues(alpha: 0.45 * ringFade)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );

      // Orbiting comet orb whipping around the ring (0.12..0.46)
      final orbT = Curves.easeOutCubic.transform(_iv(0.12, 0.46));
      final orbAlpha = 1.0 - Curves.easeIn.transform(_iv(0.36, 0.50));
      if (orbT > 0 && orbAlpha > 0.01) {
        final headAngle = -pi / 2 + orbT * 2.45 * pi;
        for (int i = 1; i <= 16; i++) {
          final tailFrac = 1.0 - i / 17.0;
          final a = headAngle - i * 0.095;
          final px = cx + cos(a) * baseR;
          final py = cy + sin(a) * baseR;
          canvas.drawCircle(
            Offset(px, py),
            5.8 * tailFrac,
            Paint()
              ..color = Color.lerp(gold, primary, tailFrac)!
                  .withValues(alpha: 0.55 * tailFrac * orbAlpha),
          );
        }
        final ox = cx + cos(headAngle) * baseR;
        final oy = cy + sin(headAngle) * baseR;
        final orbPt = Offset(ox, oy);
        canvas.drawCircle(
          orbPt,
          18.0,
          Paint()
            ..shader = RadialGradient(
              colors: [
                primary.withValues(alpha: 0.60 * orbAlpha),
                primary.withValues(alpha: 0.0),
              ],
            ).createShader(Rect.fromCircle(center: orbPt, radius: 18.0)),
        );
        canvas.drawCircle(
          orbPt,
          7.0,
          Paint()..color = primary.withValues(alpha: orbAlpha),
        );
        canvas.drawCircle(
          orbPt,
          3.4,
          Paint()..color = Colors.white.withValues(alpha: orbAlpha),
        );
      }
    }

    // Phase 3: Golden radial stardust burst when title ignites (0.35..0.72)
    final burstT = Curves.easeOutCubic.transform(_iv(0.35, 0.72));
    if (burstT > 0 && burstT < 1.0) {
      final bAlpha = (1.0 - burstT).clamp(0.0, 1.0);
      for (int i = 0; i < 18; i++) {
        final a = i * (2 * pi / 18) + (i.isEven ? 0.12 : -0.08);
        final dist = 28.0 + burstT * (95.0 + (i % 3) * 35.0);
        final px = cx + cos(a) * dist;
        final py = cy + sin(a) * dist;
        canvas.drawCircle(
          Offset(px, py),
          (2.6 - burstT * 1.6).clamp(0.5, 2.6),
          Paint()
            ..color = (i % 2 == 0 ? gold : primary)
                .withValues(alpha: bAlpha * 0.8),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _IntroFxPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
