import 'package:flutter_test/flutter_test.dart';
import 'package:neon_orbit/game_engine.dart';
import 'package:neon_orbit/themes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Slingshot drag launches upward and camera follows orb in flight', () {
    final engine = GameEngine();
    final theme = gameThemes.first.resolved(false);

    expect(engine.state, GameState.menu);
    engine.startAim(100, 100);
    expect(engine.isAiming, isFalse);

    engine.startGame();
    expect(engine.state, GameState.playing);
    expect(engine.isOrbiting, isTrue);

    // Pull downward on screen -> shoots upward in world space
    engine.startAim(200, 300);
    engine.updateAim(200, 410);
    expect(engine.hasValidAim, isTrue);
    expect(engine.aimVy, greaterThan(400));

    engine.releaseAim(theme);
    expect(engine.isOrbiting, isFalse);

    final startCamY = engine.camY;
    for (int i = 0; i < 20; i++) {
      engine.update(0.016, theme);
    }
    expect(engine.camY, greaterThan(startCamY));
  });

  test('Interactive tutorial starts, ticks cleanly, and never freezes', () {
    final engine = GameEngine();
    final theme = gameThemes.first.resolved(false);

    engine.startTutorial();
    expect(engine.isTutorial, isTrue);
    expect(engine.state, GameState.playing);
    expect(engine.nodes.length, 5);

    for (int i = 0; i < 60; i++) {
      engine.update(0.016, theme);
    }
    expect(engine.isTutorial, isTrue);
    expect(engine.nodes.length, 5);
  });
}
