import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'themes.dart';

/// Renders a crisp 1080x1350 studio-grade editorial Score Card PNG matching the player's
/// active theme, ready for instant native Android sharing (WhatsApp, Instagram, etc.).
Future<Uint8List?> renderOrbelisScoreCard({
  required GameTheme theme,
  required int score,
  required int bestScore,
  required int maxCombo,
  required String modeLabel,
  required bool isNewBest,
  String? runTitle,
  String? rankTitle,
  int monumentLevel = 0,
}) async {
  const double w = 1080;
  const double h = 1350;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, w, h));

  // 1. Background gradient
  final bgRect = const Rect.fromLTWH(0, 0, w, h);
  canvas.drawRect(
    bgRect,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [theme.bgTop, theme.bgBottom],
      ).createShader(bgRect),
  );

  // 2. Subtle architectural orbital rings in center-top
  final cx = w / 2;
  final cy = h * 0.44;
  final center = Offset(cx, cy);
  canvas.drawCircle(
    center,
    330,
    Paint()
      ..shader = RadialGradient(
        colors: [
          theme.primary.withValues(alpha: theme.isLight ? 0.14 : 0.22),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: 330)),
  );
  canvas.drawCircle(
    center,
    255,
    Paint()
      ..color = theme.ink.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5,
  );
  canvas.drawCircle(
    center,
    315,
    Paint()
      ..color = theme.accent.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8,
  );
  // Decorative orbiting orb on the outer ring
  const orbAngle = -pi / 4;
  final orbPt = Offset(cx + cos(orbAngle) * 255, cy + sin(orbAngle) * 255);
  canvas.drawCircle(
    orbPt,
    34,
    Paint()
      ..shader = RadialGradient(
        colors: [
          theme.primary.withValues(alpha: 0.55),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: orbPt, radius: 34)),
  );
  canvas.drawCircle(orbPt, 14, Paint()..color = theme.primary);
  canvas.drawCircle(orbPt.translate(-3, -3), 5.5, Paint()..color = Colors.white);

  // 3. Outer subtle border frame
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(44, 44, w - 88, h - 88),
      const Radius.circular(42),
    ),
    Paint()
      ..color = theme.ink.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0,
  );

  void drawCenteredText(
    String text,
    double y,
    TextStyle style,
  ) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: w - 120);
    tp.paint(canvas, Offset((w - tp.width) / 2, y));
  }

  // 4. Wordmark header
  drawCenteredText(
    'ORBELIS',
    130,
    TextStyle(
      color: theme.ink,
      fontSize: 64,
      fontWeight: FontWeight.w300,
      letterSpacing: 16,
    ),
  );
  final parts = <String>[modeLabel.toUpperCase()];
  if (rankTitle != null && rankTitle.isNotEmpty) {
    parts.add(rankTitle.toUpperCase());
  }
  if (monumentLevel > 0) {
    parts.add('◈ ANIT LV.$monumentLevel');
  }
  drawCenteredText(
    parts.join('  ·  '),
    222,
    TextStyle(
      color: theme.ink.withValues(alpha: 0.52),
      fontSize: 22,
      fontWeight: FontWeight.w700,
      letterSpacing: 4.5,
    ),
  );

  // 5. Center Hero Score
  if (isNewBest) {
    drawCenteredText(
      'YENİ REKOR',
      cy - 148,
      TextStyle(
        color: theme.gold,
        fontSize: 30,
        fontWeight: FontWeight.w800,
        letterSpacing: 5,
      ),
    );
  }
  drawCenteredText(
    '$score',
    cy - 98,
    TextStyle(
      color: theme.ink,
      fontSize: 196,
      fontWeight: FontWeight.w300,
      height: 1.0,
    ),
  );
  drawCenteredText(
    'PUAN',
    cy + 112,
    TextStyle(
      color: theme.ink.withValues(alpha: 0.48),
      fontSize: 26,
      fontWeight: FontWeight.w700,
      letterSpacing: 7,
    ),
  );
  if (runTitle != null && runTitle.isNotEmpty) {
    final titleTp = TextPainter(
      text: TextSpan(
        text: '★  ${runTitle.toUpperCase()}',
        style: TextStyle(
          color: theme.gold,
          fontSize: 26,
          fontWeight: FontWeight.w800,
          letterSpacing: 3.0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: w - 180);
    final pillW = titleTp.width + 64;
    final pillH = 60.0;
    final pillRect = Rect.fromLTWH((w - pillW) / 2, cy + 178, pillW, pillH);
    canvas.drawRRect(
      RRect.fromRectAndRadius(pillRect, const Radius.circular(30)),
      Paint()..color = theme.gold.withValues(alpha: 0.14),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(pillRect, const Radius.circular(30)),
      Paint()
        ..color = theme.gold.withValues(alpha: 0.48)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    titleTp.paint(
      canvas,
      Offset((w - titleTp.width) / 2, pillRect.top + (pillH - titleTp.height) / 2),
    );
  }

  // 6. Bottom stats card
  final cardRect = const Rect.fromLTWH(120, 920, w - 240, 175);
  canvas.drawRRect(
    RRect.fromRectAndRadius(cardRect, const Radius.circular(32)),
    Paint()..color = theme.surface.withValues(alpha: 0.88),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(cardRect, const Radius.circular(32)),
    Paint()
      ..color = theme.ink.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0,
  );

  void drawStatCol(String val, String lbl, double centerX) {
    final vp = TextPainter(
      text: TextSpan(
        text: val,
        style: TextStyle(
          color: theme.ink,
          fontSize: 54,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    vp.paint(canvas, Offset(centerX - vp.width / 2, 952));

    final lp = TextPainter(
      text: TextSpan(
        text: lbl,
        style: TextStyle(
          color: theme.ink.withValues(alpha: 0.5),
          fontSize: 24,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    lp.paint(canvas, Offset(centerX - lp.width / 2, 1028));
  }

  drawStatCol('$bestScore', 'En İyi', w * 0.34);
  canvas.drawLine(
    Offset(w / 2, 956),
    Offset(w / 2, 1060),
    Paint()
      ..color = theme.ink.withValues(alpha: 0.12)
      ..strokeWidth = 2,
  );
  drawStatCol('x$maxCombo', 'En Uzun Kombo', w * 0.66);

  // 7. Footer callout
  drawCenteredText(
    'Sen kaç yapabilirsin?',
    1168,
    TextStyle(
      color: theme.ink.withValues(alpha: 0.56),
      fontSize: 30,
      fontWeight: FontWeight.w500,
      letterSpacing: 1.2,
    ),
  );

  final picture = recorder.endRecording();
  final image = await picture.toImage(w.toInt(), h.toInt());
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return byteData?.buffer.asUint8List();
}
