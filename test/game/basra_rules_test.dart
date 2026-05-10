import 'dart:math';

import 'package:basra_flutter/game/game.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const rules = BasraRulesEngine();
  const scoring = BasraScoringService();
  const ai = BasraAiService();
  const engine = BasraGameEngine();
  const deckService = DeckService();

  CardModel card(Suit suit, Rank rank) {
    return CardModel(suit: suit, rank: rank);
  }

  group('DeckService', () {
    test('card labels use playing-card suit signs', () {
      expect(card(Suit.clubs, Rank.jack).displayLabel, 'J♣');
      expect(card(Suit.diamonds, Rank.seven).displayLabel, '7♦');
      expect(card(Suit.hearts, Rank.ace).displayLabel, 'A♥');
      expect(card(Suit.spades, Rank.king).displayLabel, 'K♠');
    });

    test('generates exactly four Jacks in one deck', () {
      final deck = deckService.generateDeck();
      final jacks = deck.where((card) => card.rank == Rank.jack);

      expect(deck, hasLength(52));
      expect(jacks, hasLength(4));
      expect(jacks.map((card) => card.suit).toSet(), Suit.values.toSet());
    });
  });

  group('BasraRulesEngine', () {
    test('9 captures 5 + 4', () {
      final playedCard = card(Suit.clubs, Rank.nine);
      final tableCards = [
        card(Suit.hearts, Rank.five),
        card(Suit.spades, Rank.four),
        card(Suit.diamonds, Rank.king),
      ];
      final selectedTableCards = tableCards.take(2).toList();

      final result = rules.validateMove(
        move: Move(
          playerId: PlayerId.human,
          playedCard: playedCard,
          selectedTableCards: selectedTableCards,
        ),
        playerHand: [playedCard],
        tableCards: tableCards,
      );

      expect(result.isValid, isTrue);
      expect(result.capturedCards, selectedTableCards);
    });

    test('7 captures 7', () {
      final playedCard = card(Suit.clubs, Rank.seven);
      final tableCard = card(Suit.hearts, Rank.seven);

      final result = rules.validateMove(
        move: Move(
          playerId: PlayerId.human,
          playedCard: playedCard,
          selectedTableCards: [tableCard],
        ),
        playerHand: [playedCard],
        tableCards: [tableCard, card(Suit.diamonds, Rank.king)],
      );

      expect(result.isValid, isTrue);
      expect(result.capturedCards, [tableCard]);
    });

    test('Jack captures all', () {
      final playedCard = card(Suit.clubs, Rank.jack);
      final tableCards = [
        card(Suit.hearts, Rank.two),
        card(Suit.spades, Rank.king),
        card(Suit.diamonds, Rank.nine),
      ];

      final result = rules.validateMove(
        move: Move(
          playerId: PlayerId.human,
          playedCard: playedCard,
          selectedTableCards: tableCards,
        ),
        playerHand: [playedCard],
        tableCards: tableCards,
      );

      expect(result.isValid, isTrue);
      expect(result.capturedCards, tableCards);
      expect(result.isBasra, isFalse);
    });

    test('Basra bonus when board is cleared', () {
      final playedCard = card(Suit.clubs, Rank.seven);
      final tableCard = card(Suit.hearts, Rank.seven);

      final result = rules.validateMove(
        move: Move(
          playerId: PlayerId.human,
          playedCard: playedCard,
          selectedTableCards: [tableCard],
        ),
        playerHand: [playedCard],
        tableCards: [tableCard],
      );

      expect(result.isValid, isTrue);
      expect(result.clearsTable, isTrue);
      expect(result.isBasra, isTrue);
    });

    test('7 of diamonds Basra requires numeric floor totaling 10 or less', () {
      final playedCard = card(Suit.diamonds, Rank.seven);
      final lowNumericFloor = [
        card(Suit.hearts, Rank.three),
        card(Suit.spades, Rank.four),
      ];
      final highNumericFloor = [
        card(Suit.hearts, Rank.six),
        card(Suit.spades, Rank.five),
      ];
      final pictureFloor = [
        card(Suit.hearts, Rank.three),
        card(Suit.spades, Rank.jack),
      ];

      expect(
        rules
            .validateMove(
              move: Move(
                playerId: PlayerId.human,
                playedCard: playedCard,
                selectedTableCards: lowNumericFloor,
              ),
              playerHand: [playedCard],
              tableCards: lowNumericFloor,
            )
            .isBasra,
        isTrue,
      );
      expect(
        rules
            .validateMove(
              move: Move(
                playerId: PlayerId.human,
                playedCard: playedCard,
                selectedTableCards: highNumericFloor,
              ),
              playerHand: [playedCard],
              tableCards: highNumericFloor,
            )
            .isBasra,
        isFalse,
      );
      expect(
        rules
            .validateMove(
              move: Move(
                playerId: PlayerId.human,
                playedCard: playedCard,
                selectedTableCards: pictureFloor,
              ),
              playerHand: [playedCard],
              tableCards: pictureFloor,
            )
            .isBasra,
        isFalse,
      );
    });

    test('invalid sum is rejected', () {
      final playedCard = card(Suit.clubs, Rank.nine);
      final selectedTableCards = [
        card(Suit.hearts, Rank.five),
        card(Suit.spades, Rank.three),
      ];

      final result = rules.validateMove(
        move: Move(
          playerId: PlayerId.human,
          playedCard: playedCard,
          selectedTableCards: selectedTableCards,
        ),
        playerHand: [playedCard],
        tableCards: selectedTableCards,
      );

      expect(result.isValid, isFalse);
    });
  });

  group('BasraAiService', () {
    test('AI always returns legal move', () {
      final hand = [
        card(Suit.clubs, Rank.nine),
        card(Suit.hearts, Rank.jack),
        card(Suit.spades, Rank.two),
      ];
      final tableCards = [
        card(Suit.hearts, Rank.five),
        card(Suit.spades, Rank.four),
      ];

      for (var seed = 0; seed < 25; seed += 1) {
        final move = ai.chooseMove(
          hand: hand,
          tableCards: tableCards,
          random: Random(seed),
        );
        final result = rules.validateMove(
          move: move,
          playerHand: hand,
          tableCards: tableCards,
        );

        expect(result.isValid, isTrue);
      }
    });
  });

  group('BasraGameEngine', () {
    test('records move history for cards, captures, and Basra moves', () {
      final playedCard = card(Suit.clubs, Rank.seven);
      final tableCard = card(Suit.hearts, Rank.seven);
      final snapshot = BasraGameSnapshot(
        deck: const [],
        tableCards: [tableCard],
        human: PlayerState.forId(PlayerId.human).copyWith(hand: [playedCard]),
        ai: PlayerState.forId(PlayerId.ai),
        currentTurn: PlayerId.human,
        phase: GamePhase.playing,
        carryPoints: 0,
        highScore: 0,
      );

      final nextSnapshot = engine.processMove(
        snapshot: snapshot,
        move: Move(
          playerId: PlayerId.human,
          playedCard: playedCard,
          selectedTableCards: [tableCard],
        ),
      );

      expect(nextSnapshot.moveHistory, hasLength(1));
      expect(nextSnapshot.moveHistory.single.playedCard, playedCard);
      expect(nextSnapshot.moveHistory.single.capturedCards, [tableCard]);
      expect(nextSnapshot.moveHistory.single.isBasra, isTrue);
    });

    test('ends a round but not the match below 52 points', () {
      final playedCard = card(Suit.clubs, Rank.three);
      final snapshot = BasraGameSnapshot(
        deck: const [],
        tableCards: const [],
        human: PlayerState.forId(PlayerId.human).copyWith(
          hand: [playedCard],
          totalScore: 0,
          capturedCards: [
            for (var index = 0; index < 26; index += 1)
              card(Suit.clubs, Rank.four),
          ],
        ),
        ai: PlayerState.forId(PlayerId.ai).copyWith(
          capturedCards: [
            for (var index = 0; index < 25; index += 1)
              card(Suit.hearts, Rank.five),
          ],
        ),
        currentTurn: PlayerId.human,
        phase: GamePhase.playing,
        carryPoints: 0,
        highScore: 0,
      );

      final nextSnapshot = engine.processMove(
        snapshot: snapshot,
        move: Move(playerId: PlayerId.human, playedCard: playedCard),
      );

      expect(nextSnapshot.phase, GamePhase.roundOver);
      expect(nextSnapshot.human.totalScore, lessThan(basraWinningScore));
    });

    test('ends the match when a player reaches 52 points', () {
      final playedCard = card(Suit.clubs, Rank.three);
      final snapshot = BasraGameSnapshot(
        deck: const [],
        tableCards: const [],
        human: PlayerState.forId(PlayerId.human).copyWith(
          hand: [playedCard],
          totalScore: 30,
          capturedCards: [
            for (var index = 0; index < 27; index += 1)
              card(Suit.clubs, Rank.four),
          ],
        ),
        ai: PlayerState.forId(PlayerId.ai).copyWith(
          capturedCards: [
            for (var index = 0; index < 25; index += 1)
              card(Suit.hearts, Rank.five),
          ],
        ),
        currentTurn: PlayerId.human,
        phase: GamePhase.playing,
        carryPoints: 0,
        highScore: 0,
      );

      final nextSnapshot = engine.processMove(
        snapshot: snapshot,
        move: Move(playerId: PlayerId.human, playedCard: playedCard),
      );

      expect(nextSnapshot.phase, GamePhase.gameOver);
      expect(nextSnapshot.human.totalScore, greaterThanOrEqualTo(52));
    });
  });

  group('BasraScoringService', () {
    test('final scoring works', () {
      final human = PlayerState.forId(PlayerId.human).copyWith(
        basraCount: 1,
        capturedCards: [
          for (var index = 0; index < 27; index += 1)
            card(Suit.clubs, Rank.three),
          card(Suit.clubs, Rank.two),
          card(Suit.diamonds, Rank.ten),
          card(Suit.hearts, Rank.ace),
          card(Suit.spades, Rank.jack),
        ],
      );
      final bot = PlayerState.forId(PlayerId.ai).copyWith(
        capturedCards: [
          for (var index = 0; index < 21; index += 1)
            card(Suit.hearts, Rank.four),
        ],
      );

      final result = scoring.scoreRound(
        human: human,
        ai: bot,
        carryPoints: 0,
      );

      expect(result.humanRoundPoints, 47);
      expect(result.aiRoundPoints, 0);
      expect(result.carryPoints, 0);
    });
  });
}
