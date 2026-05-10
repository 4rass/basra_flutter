import 'dart:math';

import 'package:basra_flutter/game/domain/basra_game_snapshot.dart';
import 'package:basra_flutter/game/domain/card_model.dart';
import 'package:basra_flutter/game/domain/move.dart';
import 'package:basra_flutter/game/domain/player_state.dart';
import 'package:basra_flutter/game/services/basra_ai_service.dart';
import 'package:basra_flutter/game/services/basra_rules_engine.dart';
import 'package:basra_flutter/game/services/basra_scoring_service.dart';
import 'package:basra_flutter/game/services/deck_service.dart';

class BasraGameEngine {
  const BasraGameEngine({
    this.deckService = const DeckService(),
    this.rulesEngine = const BasraRulesEngine(),
    this.scoringService = const BasraScoringService(),
    this.aiService = const BasraAiService(),
  });

  final DeckService deckService;
  final BasraRulesEngine rulesEngine;
  final BasraScoringService scoringService;
  final BasraAiService aiService;

  BasraGameSnapshot newGame({
    required Random random,
    required int highScore,
  }) {
    return _newRound(
      random: random,
      highScore: highScore,
      humanScore: 0,
      aiScore: 0,
      carryPoints: 0,
      message: 'Your turn. Select a card.',
    );
  }

  BasraGameSnapshot nextRound({
    required BasraGameSnapshot snapshot,
    required Random random,
  }) {
    return _newRound(
      random: random,
      highScore: snapshot.highScore,
      humanScore: snapshot.human.totalScore,
      aiScore: snapshot.ai.totalScore,
      carryPoints: snapshot.carryPoints,
      message: 'Next round. First to $basraWinningScore wins.',
    );
  }

  BasraGameSnapshot _newRound({
    required Random random,
    required int highScore,
    required int humanScore,
    required int aiScore,
    required int carryPoints,
    required String message,
  }) {
    final deck = deckService.shuffledDeck(random);
    final tableDeal = _dealOpeningTable(deck);
    final handDeal = _dealHands(
      deck: tableDeal.remainingDeck,
      human: PlayerState.forId(PlayerId.human).copyWith(
        totalScore: humanScore,
      ),
      ai: PlayerState.forId(PlayerId.ai).copyWith(totalScore: aiScore),
    );

    return BasraGameSnapshot(
      deck: handDeal.deck,
      tableCards: tableDeal.tableCards,
      human: handDeal.human,
      ai: handDeal.ai,
      currentTurn: PlayerId.human,
      phase: GamePhase.playing,
      carryPoints: carryPoints,
      highScore: highScore,
      message: message,
    );
  }

  MoveResult validateHumanMove({
    required BasraGameSnapshot snapshot,
    required CardModel playedCard,
    required List<CardModel> selectedTableCards,
  }) {
    return rulesEngine.validateMove(
      move: Move(
        playerId: PlayerId.human,
        playedCard: playedCard,
        selectedTableCards: selectedTableCards,
      ),
      playerHand: snapshot.human.hand,
      tableCards: snapshot.tableCards,
    );
  }

  BasraGameSnapshot processMove({
    required BasraGameSnapshot snapshot,
    required Move move,
  }) {
    if (snapshot.phase != GamePhase.playing) {
      return snapshot;
    }

    if (move.playerId != snapshot.currentTurn) {
      return snapshot.copyWith(
        message: 'It is not ${move.playerId.label} turn.',
      );
    }

    final activePlayer = snapshot.player(move.playerId);
    final result = rulesEngine.validateMove(
      move: move,
      playerHand: activePlayer.hand,
      tableCards: snapshot.tableCards,
    );

    if (!result.isValid) {
      return snapshot.copyWith(message: result.errorMessage);
    }

    final nextHand = [...activePlayer.hand]..remove(move.playedCard);
    final nextTable = [...snapshot.tableCards];
    var nextPlayer = activePlayer.copyWith(hand: nextHand);
    var lastCapturingPlayer = snapshot.lastCapturingPlayer;

    if (result.capturesCards) {
      nextTable.removeWhere(result.capturedCards.contains);
      nextPlayer = nextPlayer.copyWith(
        capturedCards: [
          ...nextPlayer.capturedCards,
          move.playedCard,
          ...result.capturedCards,
        ],
        basraCount: nextPlayer.basraCount + (result.isBasra ? 1 : 0),
      );
      lastCapturingPlayer = move.playerId;
    } else {
      nextTable.add(move.playedCard);
    }

    var nextSnapshot =
        _replacePlayer(
          snapshot,
          nextPlayer,
        ).copyWith(
          tableCards: nextTable,
          currentTurn: _nextTurn(move.playerId),
          lastCapturingPlayer: lastCapturingPlayer,
          moveHistory: [
            ...snapshot.moveHistory,
            MoveHistoryEntry(
              playerId: move.playerId,
              playedCard: move.playedCard,
              capturedCards: result.capturedCards,
              tableAfterMove: nextTable,
              isBasra: result.isBasra,
            ),
          ],
          message: _moveMessage(result),
        );

    nextSnapshot = _dealHandsIfNeeded(nextSnapshot);
    return _finishGameIfNeeded(nextSnapshot);
  }

  BasraGameSnapshot processAiMove({
    required BasraGameSnapshot snapshot,
    required Random random,
  }) {
    if (snapshot.phase != GamePhase.playing ||
        snapshot.currentTurn != PlayerId.ai) {
      return snapshot;
    }

    final move = aiService.chooseMove(
      hand: snapshot.ai.hand,
      tableCards: snapshot.tableCards,
      random: random,
    );

    return processMove(snapshot: snapshot, move: move);
  }

  OpeningTableDeal _dealOpeningTable(List<CardModel> deck) {
    final nextDeck = [...deck];
    final tableCards = <CardModel>[];

    while (tableCards.length < 4 && nextDeck.isNotEmpty) {
      final card = nextDeck.removeAt(0);
      if (card.isSweepCard) {
        nextDeck.add(card);
      } else {
        tableCards.add(card);
      }
    }

    return OpeningTableDeal(tableCards: tableCards, remainingDeck: nextDeck);
  }

  HandDeal _dealHands({
    required List<CardModel> deck,
    required PlayerState human,
    required PlayerState ai,
  }) {
    var nextDeck = [...deck];
    var nextHuman = human.copyWith(hand: const []);
    var nextAi = ai.copyWith(hand: const []);

    for (var index = 0; index < 4; index += 1) {
      if (nextDeck.isNotEmpty) {
        final deal = deckService.deal(nextDeck, 1);
        nextHuman = nextHuman.copyWith(
          hand: [...nextHuman.hand, ...deal.cards],
        );
        nextDeck = deal.remainingDeck;
      }
      if (nextDeck.isNotEmpty) {
        final deal = deckService.deal(nextDeck, 1);
        nextAi = nextAi.copyWith(hand: [...nextAi.hand, ...deal.cards]);
        nextDeck = deal.remainingDeck;
      }
    }

    return HandDeal(deck: nextDeck, human: nextHuman, ai: nextAi);
  }

  BasraGameSnapshot _dealHandsIfNeeded(BasraGameSnapshot snapshot) {
    final bothHandsAreEmpty =
        snapshot.human.hand.isEmpty && snapshot.ai.hand.isEmpty;
    if (!bothHandsAreEmpty || snapshot.deck.isEmpty) {
      return snapshot;
    }

    final deal = _dealHands(
      deck: snapshot.deck,
      human: snapshot.human,
      ai: snapshot.ai,
    );

    return snapshot.copyWith(deck: deal.deck, human: deal.human, ai: deal.ai);
  }

  BasraGameSnapshot _finishGameIfNeeded(BasraGameSnapshot snapshot) {
    final gameShouldEnd =
        snapshot.deck.isEmpty &&
        snapshot.human.hand.isEmpty &&
        snapshot.ai.hand.isEmpty;
    if (!gameShouldEnd) {
      return snapshot;
    }

    var human = snapshot.human;
    var ai = snapshot.ai;
    if (snapshot.tableCards.isNotEmpty &&
        snapshot.lastCapturingPlayer != null) {
      if (snapshot.lastCapturingPlayer == PlayerId.human) {
        human = human.copyWith(
          capturedCards: [...human.capturedCards, ...snapshot.tableCards],
        );
      } else {
        ai = ai.copyWith(
          capturedCards: [...ai.capturedCards, ...snapshot.tableCards],
        );
      }
    }

    final score = scoringService.scoreRound(
      human: human,
      ai: ai,
      carryPoints: snapshot.carryPoints,
    );
    human = human.copyWith(
      totalScore: human.totalScore + score.humanRoundPoints,
    );
    ai = ai.copyWith(totalScore: ai.totalScore + score.aiRoundPoints);

    final bestScore = human.totalScore > ai.totalScore
        ? human.totalScore
        : ai.totalScore;
    final highScore = bestScore > snapshot.highScore
        ? bestScore
        : snapshot.highScore;
    final reachedTarget =
        human.totalScore >= basraWinningScore ||
        ai.totalScore >= basraWinningScore;
    final phase = reachedTarget ? GamePhase.gameOver : GamePhase.roundOver;
    final leaderText = human.totalScore == ai.totalScore
        ? 'Round tied.'
        : '${human.totalScore > ai.totalScore ? human.name : ai.name} leads.';
    final winnerText = human.totalScore == ai.totalScore
        ? 'Game tied.'
        : '${human.totalScore > ai.totalScore ? human.name : ai.name} wins.';

    return snapshot.copyWith(
      tableCards: const [],
      human: human,
      ai: ai,
      phase: phase,
      carryPoints: score.carryPoints,
      highScore: highScore,
      message: _roundEndMessage(
        reachedTarget: reachedTarget,
        scoreIsTied: score.isCardCountTie,
        winnerText: winnerText,
        leaderText: leaderText,
        humanScore: human.totalScore,
        aiScore: ai.totalScore,
      ),
    );
  }

  BasraGameSnapshot _replacePlayer(
    BasraGameSnapshot snapshot,
    PlayerState player,
  ) {
    return switch (player.id) {
      PlayerId.human => snapshot.copyWith(human: player),
      PlayerId.ai => snapshot.copyWith(ai: player),
    };
  }

  PlayerId _nextTurn(PlayerId playerId) {
    return switch (playerId) {
      PlayerId.human => PlayerId.ai,
      PlayerId.ai => PlayerId.human,
    };
  }

  String _moveMessage(MoveResult result) {
    final playerName = result.move.playerId.label;
    if (!result.capturesCards) {
      return '$playerName played ${result.move.playedCard.displayLabel}.';
    }

    final basraText = result.isBasra ? ' Basra!' : '';
    return '$playerName captured ${result.capturedCards.length} card'
        '${result.capturedCards.length == 1 ? '' : 's'}.$basraText';
  }

  String _roundEndMessage({
    required bool reachedTarget,
    required bool scoreIsTied,
    required String winnerText,
    required String leaderText,
    required int humanScore,
    required int aiScore,
  }) {
    if (reachedTarget) {
      return '$winnerText Final score $humanScore-$aiScore.';
    }

    if (scoreIsTied) {
      return 'Card count tied. Carry points continue next round.';
    }

    return '$leaderText Score $humanScore-$aiScore. First to '
        '$basraWinningScore wins.';
  }
}

class OpeningTableDeal {
  const OpeningTableDeal({
    required this.tableCards,
    required this.remainingDeck,
  });

  final List<CardModel> tableCards;
  final List<CardModel> remainingDeck;
}

class HandDeal {
  const HandDeal({
    required this.deck,
    required this.human,
    required this.ai,
  });

  final List<CardModel> deck;
  final PlayerState human;
  final PlayerState ai;
}
