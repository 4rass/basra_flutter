import 'package:basra_flutter/game/domain/card_model.dart';
import 'package:basra_flutter/game/domain/move.dart';
import 'package:basra_flutter/game/domain/player_state.dart';
import 'package:equatable/equatable.dart';

enum GamePhase { playing, roundOver, gameOver }

const basraWinningScore = 52;

class BasraGameSnapshot extends Equatable {
  const BasraGameSnapshot({
    required this.deck,
    required this.tableCards,
    required this.human,
    required this.ai,
    required this.currentTurn,
    required this.phase,
    required this.carryPoints,
    required this.highScore,
    this.moveHistory = const [],
    this.lastCapturingPlayer,
    this.message = 'Your turn.',
  });

  final List<CardModel> deck;
  final List<CardModel> tableCards;
  final PlayerState human;
  final PlayerState ai;
  final PlayerId currentTurn;
  final PlayerId? lastCapturingPlayer;
  final GamePhase phase;
  final int carryPoints;
  final int highScore;
  final List<MoveHistoryEntry> moveHistory;
  final String message;

  PlayerState player(PlayerId id) {
    return switch (id) {
      PlayerId.human => human,
      PlayerId.ai => ai,
    };
  }

  bool get isHumanTurn => currentTurn == PlayerId.human;

  bool get isAiTurn => currentTurn == PlayerId.ai;

  bool get isFinished => phase != GamePhase.playing;

  int get bestScore =>
      human.totalScore > ai.totalScore ? human.totalScore : ai.totalScore;

  bool get lastMoveWasBasra =>
      moveHistory.isNotEmpty && moveHistory.last.isBasra;

  MoveHistoryEntry? get lastMove =>
      moveHistory.isEmpty ? null : moveHistory.last;

  BasraGameSnapshot copyWith({
    List<CardModel>? deck,
    List<CardModel>? tableCards,
    PlayerState? human,
    PlayerState? ai,
    PlayerId? currentTurn,
    PlayerId? lastCapturingPlayer,
    bool clearLastCapturingPlayer = false,
    GamePhase? phase,
    int? carryPoints,
    int? highScore,
    List<MoveHistoryEntry>? moveHistory,
    String? message,
  }) {
    return BasraGameSnapshot(
      deck: deck ?? this.deck,
      tableCards: tableCards ?? this.tableCards,
      human: human ?? this.human,
      ai: ai ?? this.ai,
      currentTurn: currentTurn ?? this.currentTurn,
      lastCapturingPlayer: clearLastCapturingPlayer
          ? null
          : lastCapturingPlayer ?? this.lastCapturingPlayer,
      phase: phase ?? this.phase,
      carryPoints: carryPoints ?? this.carryPoints,
      highScore: highScore ?? this.highScore,
      moveHistory: moveHistory ?? this.moveHistory,
      message: message ?? this.message,
    );
  }

  @override
  List<Object?> get props => [
    deck,
    tableCards,
    human,
    ai,
    currentTurn,
    lastCapturingPlayer,
    phase,
    carryPoints,
    highScore,
    moveHistory,
    message,
  ];
}
