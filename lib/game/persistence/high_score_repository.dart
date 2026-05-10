abstract class HighScoreRepository {
  Future<int> loadHighScore();

  Future<void> saveHighScore(int score);
}

class InMemoryHighScoreRepository implements HighScoreRepository {
  InMemoryHighScoreRepository([this._score = 0]);

  int _score;

  @override
  Future<int> loadHighScore() async {
    return _score;
  }

  @override
  Future<void> saveHighScore(int score) async {
    if (score > _score) {
      _score = score;
    }
  }
}
