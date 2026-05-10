import 'package:basra_flutter/game/domain/card_model.dart';
import 'package:basra_flutter/game/domain/player_state.dart';
import 'package:equatable/equatable.dart';

class Move extends Equatable {
  const Move({
    required this.playerId,
    required this.playedCard,
    this.selectedTableCards = const [],
  });

  final PlayerId playerId;
  final CardModel playedCard;
  final List<CardModel> selectedTableCards;

  @override
  List<Object> get props => [playerId, playedCard, selectedTableCards];
}

class MoveResult extends Equatable {
  const MoveResult({
    required this.move,
    required this.isValid,
    required this.capturedCards,
    required this.clearsTable,
    required this.isBasra,
    this.errorMessage,
  });

  factory MoveResult.invalid(Move move, String errorMessage) {
    return MoveResult(
      move: move,
      isValid: false,
      capturedCards: const [],
      clearsTable: false,
      isBasra: false,
      errorMessage: errorMessage,
    );
  }

  final Move move;
  final bool isValid;
  final List<CardModel> capturedCards;
  final bool clearsTable;
  final bool isBasra;
  final String? errorMessage;

  bool get capturesCards => capturedCards.isNotEmpty;

  @override
  List<Object?> get props => [
    move,
    isValid,
    capturedCards,
    clearsTable,
    isBasra,
    errorMessage,
  ];
}

class MoveHistoryEntry extends Equatable {
  const MoveHistoryEntry({
    required this.playerId,
    required this.playedCard,
    required this.capturedCards,
    required this.tableAfterMove,
    required this.isBasra,
  });

  final PlayerId playerId;
  final CardModel playedCard;
  final List<CardModel> capturedCards;
  final List<CardModel> tableAfterMove;
  final bool isBasra;

  bool get capturedAnyCards => capturedCards.isNotEmpty;

  String get summary {
    final playerName = playerId.label;
    final playedLabel = playedCard.displayLabel;
    if (!capturedAnyCards) {
      return '$playerName played $playedLabel';
    }

    final capturedLabels = capturedCards
        .map((card) => card.displayLabel)
        .join(' ');
    final basraText = isBasra ? ' - BASRA' : '';
    return '$playerName played $playedLabel, took $capturedLabels$basraText';
  }

  @override
  List<Object> get props => [
    playerId,
    playedCard,
    capturedCards,
    tableAfterMove,
    isBasra,
  ];
}
