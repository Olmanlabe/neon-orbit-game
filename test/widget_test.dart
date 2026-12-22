import 'package:flutter_test/flutter_test.dart';
import 'package:neon_orbit/game_engine.dart';
import 'package:neon_orbit/themes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('GameEngine ignores background tap in menu and launches only when playing', () {
    final engine = GameEngine();
    final lightTheme = gameThemes.first.resolved(false);
    final darkTheme = gameThemes.first.resolved(true);

    expect(lightTheme.isLight, isTrue);
    expect(darkTheme.isLight, isFalse);

    expect(engine.state, GameState.menu);
    // Background tap in menu must NOT start the game
    engine.tap(lightTheme);
    expect(engine.state, GameState.menu);

    // Explicit startGame() starts playing
    engine.startGame();
    expect(engine.state, GameState.playing);
    expect(engine.isOrbiting, isTrue);

    // Tap while playing launches orb
    engine.tap(darkTheme);
    expect(engine.isOrbiting, isFalse);
  });
}
