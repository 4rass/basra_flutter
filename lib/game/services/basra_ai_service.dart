import 'dart:math';

import 'package:basra_flutter/game/domain/card_model.dart';
import 'package:basra_flutter/game/domain/move.dart';
import 'package:basra_flutter/game/domain/player_state.dart';
import 'package:basra_flutter/game/services/basra_rules_engine.dart';

class BasraAiService {
  const BasraAiService({this.rulesEngine = const BasraRulesEngine()});

  final BasraRulesEngine rulesEngine;

  Move chooseMove({
    required List<CardModel> hand,
    required List<CardModel> tableCards,
    required Random random,
  }) {
    final legalMoves = rulesEngine.validMovesFor(
      hand: hand,
      tableCards: tableCards,
      playerId: PlayerId.ai,
    );

    if (legalMoves.isEmpty) {
      throw StateError('AI cannot move with an empty hand.');
    }

    final basraMoves = legalMoves.where((move) {
      final result = rulesEngine.validateMove(
        move: move,
        playerHand: hand,
        tableCards: tableCards,
      );
      return result.isValid && result.isBasra;
    }).toList();
    if (basraMoves.isNotEmpty) {
      return basraMoves[random.nextInt(basraMoves.length)];
    }

    final captureMoves = legalMoves
        .where((move) => move.selectedTableCards.isNotEmpty)
        .toList();
    if (captureMoves.isNotEmpty) {
      return captureMoves[random.nextInt(captureMoves.length)];
    }

    return legalMoves[random.nextInt(legalMoves.length)];
  }
}
