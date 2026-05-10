import 'package:equatable/equatable.dart';

enum Suit {
  clubs('Clubs', '♣'),
  diamonds('Diamonds', '♦'),
  hearts('Hearts', '♥'),
  spades('Spades', '♠')
  ;

  const Suit(this.label, this.symbol);

  final String label;
  final String symbol;
}

enum Rank {
  ace('Ace', 'A', 1),
  two('Two', '2', 2),
  three('Three', '3', 3),
  four('Four', '4', 4),
  five('Five', '5', 5),
  six('Six', '6', 6),
  seven('Seven', '7', 7),
  eight('Eight', '8', 8),
  nine('Nine', '9', 9),
  ten('Ten', '10', 10),
  jack('Jack', 'J', null),
  queen('Queen', 'Q', null),
  king('King', 'K', null)
  ;

  const Rank(this.label, this.shortLabel, this.numericValue);

  final String label;
  final String shortLabel;
  final int? numericValue;
}

class CardModel extends Equatable {
  const CardModel({required this.suit, required this.rank});

  final Suit suit;
  final Rank rank;

  String get displayLabel => '${rank.shortLabel}${suit.symbol}';

  int? get numericValue => rank.numericValue;

  bool get isJack => rank == Rank.jack;

  bool get isAce => rank == Rank.ace;

  bool get isQueenOrKing => rank == Rank.queen || rank == Rank.king;

  bool get isSevenOfDiamonds => suit == Suit.diamonds && rank == Rank.seven;

  bool get isSweepCard => isJack || isSevenOfDiamonds;

  @override
  List<Object> get props => [suit, rank];
}
