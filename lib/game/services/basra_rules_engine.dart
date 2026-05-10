import 'package:basra_flutter/game/domain/card_model.dart';
import 'package:basra_flutter/game/domain/move.dart';
import 'package:basra_flutter/game/domain/player_state.dart';

class BasraRulesEngine {
  const BasraRulesEngine();

  MoveResult validateMove({
    required Move move,
    required List<CardModel> playerHand,
    required List<CardModel> tableCards,
  }) {
    if (!playerHand.contains(move.playedCard)) {
      return MoveResult.invalid(move, 'That card is not in your hand.');
    }

    if (!_containsAll(tableCards, move.selectedTableCards)) {
      return MoveResult.invalid(
        move,
        'Selected table cards are not available.',
      );
    }

    final validCaptures = validCaptureSets(
      playedCard: move.playedCard,
      tableCards: tableCards,
    );

    if (validCaptures.isEmpty) {
      if (move.selectedTableCards.isEmpty) {
        return MoveResult(
          move: move,
          isValid: true,
          capturedCards: const [],
          clearsTable: false,
          isBasra: false,
        );
      }

      return MoveResult.invalid(move, 'This card cannot capture that set.');
    }

    if (move.selectedTableCards.isEmpty) {
      return MoveResult.invalid(move, 'Choose the cards you want to capture.');
    }

    final selectedIsValid = validCaptures.any(
      (set) => _sameCards(set, move.selectedTableCards),
    );

    if (!selectedIsValid) {
      return MoveResult.invalid(
        move,
        'Selected cards do not make a legal move.',
      );
    }

    final clearsTable = move.selectedTableCards.length == tableCards.length;
    return MoveResult(
      move: move,
      isValid: true,
      capturedCards: move.selectedTableCards,
      clearsTable: clearsTable,
      isBasra: clearsTable && _isBasraCapture(move.playedCard, tableCards),
    );
  }

  List<Move> validMovesFor({
    required List<CardModel> hand,
    required List<CardModel> tableCards,
    required PlayerId playerId,
  }) {
    return [
      for (final card in hand)
        ..._movesForCard(
          playedCard: card,
          tableCards: tableCards,
          playerId: playerId,
        ),
    ];
  }

  List<List<CardModel>> validCaptureSets({
    required CardModel playedCard,
    required List<CardModel> tableCards,
  }) {
    if (tableCards.isEmpty) {
      return const [];
    }

    if (playedCard.isSweepCard) {
      return [tableCards];
    }

    final sameRankCards = tableCards
        .where((card) => card.rank == playedCard.rank)
        .toList();
    final sumSets = _sumCaptureCombinations(playedCard, tableCards);
    final sets = <List<CardModel>>[];

    if (sameRankCards.isNotEmpty) {
      sets.add(sameRankCards);
    }
    sets.addAll(sumSets);

    if (sameRankCards.isNotEmpty && sumSets.isNotEmpty) {
      final combined = <CardModel>{...sameRankCards};
      sumSets.forEach(combined.addAll);
      sets.add(combined.toList());
    }

    return _uniqueSets(sets);
  }

  List<Move> _movesForCard({
    required CardModel playedCard,
    required List<CardModel> tableCards,
    required PlayerId playerId,
  }) {
    final captures = validCaptureSets(
      playedCard: playedCard,
      tableCards: tableCards,
    );

    if (captures.isEmpty) {
      return [Move(playerId: playerId, playedCard: playedCard)];
    }

    return [
      for (final capture in captures)
        Move(
          playerId: playerId,
          playedCard: playedCard,
          selectedTableCards: capture,
        ),
    ];
  }

  List<List<CardModel>> _sumCaptureCombinations(
    CardModel playedCard,
    List<CardModel> tableCards,
  ) {
    final target = playedCard.numericValue;
    if (target == null) {
      return const [];
    }

    final numericCards = tableCards
        .where((card) => card.numericValue != null)
        .toList();
    final combinations = <List<CardModel>>[];

    void search(int start, int sum, List<CardModel> selected) {
      if (sum == target) {
        combinations.add(selected);
        return;
      }

      if (sum > target) {
        return;
      }

      for (var index = start; index < numericCards.length; index += 1) {
        final card = numericCards[index];
        search(index + 1, sum + card.numericValue!, [...selected, card]);
      }
    }

    search(0, 0, []);
    return combinations;
  }

  bool _isBasraCapture(CardModel playedCard, List<CardModel> tableCards) {
    if (playedCard.isJack) {
      return false;
    }

    if (playedCard.isSevenOfDiamonds) {
      final values = tableCards.map((card) => card.numericValue).toList();
      final allCardsAreNumerical = values.every((value) => value != null);
      final floorTotal = values.fold<int>(
        0,
        (total, value) => total + (value ?? 0),
      );
      return allCardsAreNumerical && floorTotal <= 10;
    }

    return true;
  }

  List<List<CardModel>> _uniqueSets(List<List<CardModel>> sets) {
    final unique = <String, List<CardModel>>{};
    for (final set in sets) {
      final sortedLabels = set.map((card) => card.displayLabel).toList()
        ..sort();
      unique[sortedLabels.join('|')] = set;
    }
    return unique.values.toList();
  }

  bool _containsAll(List<CardModel> source, List<CardModel> selected) {
    final remaining = [...source];
    for (final card in selected) {
      final index = remaining.indexOf(card);
      if (index == -1) {
        return false;
      }
      remaining.removeAt(index);
    }
    return true;
  }

  bool _sameCards(List<CardModel> first, List<CardModel> second) {
    return first.length == second.length && _containsAll(first, second);
  }
}
