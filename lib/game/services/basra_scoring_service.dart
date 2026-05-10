import 'package:basra_flutter/game/domain/card_model.dart';
import 'package:basra_flutter/game/domain/player_state.dart';
import 'package:basra_flutter/game/domain/score_result.dart';

class BasraScoringService {
  const BasraScoringService();

  ScoreResult scoreRound({
    required PlayerState human,
    required PlayerState ai,
    required int carryPoints,
  }) {
    final humanCards = human.capturedCards.length;
    final aiCards = ai.capturedCards.length;
    final isTie = humanCards == 26 && aiCards == 26;

    if (isTie) {
      return ScoreResult(
        humanRoundPoints: _bonusPoints(human),
        aiRoundPoints: _bonusPoints(ai),
        carryPoints: carryPoints + 30,
        isCardCountTie: true,
      );
    }

    return ScoreResult(
      humanRoundPoints:
          _cardMajorityPoints(humanCards, carryPoints) + _bonusPoints(human),
      aiRoundPoints:
          _cardMajorityPoints(aiCards, carryPoints) + _bonusPoints(ai),
      carryPoints: 0,
      isCardCountTie: false,
    );
  }

  int liveRoundPoints(PlayerState player) {
    return _bonusPoints(player);
  }

  int _cardMajorityPoints(int capturedCardCount, int carryPoints) {
    return capturedCardCount >= 27 ? 30 + carryPoints : 0;
  }

  int _bonusPoints(PlayerState player) {
    final aceAndJackPoints = player.capturedCards
        .where((card) => card.isAce || card.isJack)
        .length;
    final twoOfClubs =
        player.capturedCards.any(
          (card) => card.suit == Suit.clubs && card.rank == Rank.two,
        )
        ? 2
        : 0;
    final tenOfDiamonds =
        player.capturedCards.any(
          (card) => card.suit == Suit.diamonds && card.rank == Rank.ten,
        )
        ? 3
        : 0;

    return aceAndJackPoints +
        twoOfClubs +
        tenOfDiamonds +
        (player.basraCount * 10);
  }
}
