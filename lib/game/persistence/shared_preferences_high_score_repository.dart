import 'package:basra_flutter/game/persistence/high_score_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SharedPreferencesHighScoreRepository implements HighScoreRepository {
  const SharedPreferencesHighScoreRepository();

  static const _highScoreKey = 'basra_high_score';

  @override
  Future<int> loadHighScore() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getInt(_highScoreKey) ?? 0;
  }

  @override
  Future<void> saveHighScore(int score) async {
    final preferences = await SharedPreferences.getInstance();
    final currentScore = preferences.getInt(_highScoreKey) ?? 0;
    if (score > currentScore) {
      await preferences.setInt(_highScoreKey, score);
    }
  }
}
