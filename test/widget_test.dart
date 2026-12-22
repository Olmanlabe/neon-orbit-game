import 'package:flutter_test/flutter_test.dart';
import 'package:neon_orbit/game_engine.dart';
import 'package:neon_orbit/themes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('GameEngine initializes in menu and starts game cleanly', () {
    final engine = GameEngine();
    expect(engine.state, GameState.menu);
    expect(engine.nodes.length, greaterThan(5));

    engine.startGame();
    expect(engine.state, GameState.playing);
    expect(engine.score, 0);
    expect(engine.isOrbiting, isTrue);

    engine.tap(gameThemes.first);
    expect(engine.isOrbiting, isFalse);
  });
}
