import 'dart:math';

import 'package:basra_flutter/game/domain/card_model.dart';

class DeckService {
  const DeckService();

  List<CardModel> generateDeck() {
    return [
      for (final suit in Suit.values)
        for (final rank in Rank.values) CardModel(suit: suit, rank: rank),
    ];
  }

  List<CardModel> shuffledDeck(Random random) {
    return generateDeck()..shuffle(random);
  }

  DealResult deal(List<CardModel> deck, int count) {
    if (count < 0) {
      throw ArgumentError.value(
        count,
        'count',
        'Deal count cannot be negative',
      );
    }

    final safeCount = count > deck.length ? deck.length : count;
    return DealResult(
      cards: deck.take(safeCount).toList(),
      remainingDeck: deck.skip(safeCount).toList(),
    );
  }
}

class DealResult {
  const DealResult({
    required this.cards,
    required this.remainingDeck,
  });

  final List<CardModel> cards;
  final List<CardModel> remainingDeck;
}
