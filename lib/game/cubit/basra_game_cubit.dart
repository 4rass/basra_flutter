import 'dart:async';
import 'dart:math';

import 'package:basra_flutter/game/domain/basra_game_snapshot.dart';
import 'package:basra_flutter/game/domain/card_model.dart';
import 'package:basra_flutter/game/domain/move.dart';
import 'package:basra_flutter/game/domain/player_state.dart';
import 'package:basra_flutter/game/persistence/high_score_repository.dart';
import 'package:basra_flutter/game/services/basra_game_engine.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'basra_game_state.dart';

class BasraGameCubit extends Cubit<BasraGameState> {
  BasraGameCubit({
    BasraGameEngine engine = const BasraGameEngine(),
    HighScoreRepository? highScoreRepository,
    Random? random,
  }) : _engine = engine,
       _highScoreRepository =
           highScoreRepository ?? InMemoryHighScoreRepository(),
       _random = random ?? Random(),
       super(
         BasraGameState(
           snapshot: engine.newGame(random: random ?? Random(), highScore: 0),
           isLoadingHighScore: true,
         ),
       ) {
    unawaited(_loadHighScore());
  }

  final BasraGameEngine _engine;
  final HighScoreRepository _highScoreRepository;
  final Random _random;

  Future<void> _loadHighScore() async {
    final highScore = await _highScoreRepository.loadHighScore();
    emit(
      state.copyWith(
        snapshot: _engine.newGame(random: _random, highScore: highScore),
        isLoadingHighScore: false,
        clearSelectedHandCard: true,
        selectedTableCards: const [],
      ),
    );
  }

  void selectHandCard(CardModel card) {
    if (!state.snapshot.isHumanTurn ||
        state.snapshot.phase != GamePhase.playing) {
      return;
    }

    final captureSets = _engine.rulesEngine.validCaptureSets(
      playedCard: card,
      tableCards: state.snapshot.tableCards,
    );

    if (captureSets.isEmpty) {
      unawaited(_playHumanMove(card: card, selectedTableCards: const []));
      return;
    }

    if (captureSets.length == 1) {
      unawaited(
        _playHumanMove(
          card: card,
          selectedTableCards: captureSets.single,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        selectedHandCard: card,
        selectedTableCards: const [],
        snapshot: state.snapshot.copyWith(
          message: 'Select table cards to capture with ${card.displayLabel}.',
        ),
      ),
    );
  }

  void toggleTableCard(CardModel card) {
    if (!state.snapshot.isHumanTurn ||
        state.snapshot.phase != GamePhase.playing ||
        state.selectedHandCard == null) {
      return;
    }

    final selectedHandCard = state.selectedHandCard;
    if (selectedHandCard == null) {
      return;
    }

    final selectedCards = [...state.selectedTableCards];
    if (selectedCards.contains(card)) {
      selectedCards.remove(card);
    } else {
      selectedCards.add(card);
    }

    emit(state.copyWith(selectedTableCards: selectedCards));

    final result = _engine.validateHumanMove(
      snapshot: state.snapshot,
      playedCard: selectedHandCard,
      selectedTableCards: selectedCards,
    );
    if (result.isValid && result.capturesCards) {
      unawaited(
        _playHumanMove(
          card: selectedHandCard,
          selectedTableCards: selectedCards,
        ),
      );
    }
  }

  void toggleRevealAiCards() {
    emit(state.copyWith(revealAiCards: !state.revealAiCards));
  }

  void toggleHistoryExpanded() {
    emit(state.copyWith(historyExpanded: !state.historyExpanded));
  }

  void markBasraCelebrated() {
    emit(
      state.copyWith(
        celebratedBasraMoveCount: state.snapshot.moveHistory.length,
      ),
    );
  }

  Future<void> _playHumanMove({
    required CardModel card,
    required List<CardModel> selectedTableCards,
  }) async {
    if (state.snapshot.phase != GamePhase.playing ||
        !state.snapshot.isHumanTurn) {
      return;
    }

    var snapshot = _engine.processMove(
      snapshot: state.snapshot,
      move: Move(
        playerId: PlayerId.human,
        playedCard: card,
        selectedTableCards: selectedTableCards,
      ),
    );

    emit(
      state.copyWith(
        snapshot: snapshot,
        clearSelectedHandCard: true,
        selectedTableCards: const [],
      ),
    );

    if (snapshot.phase == GamePhase.playing && snapshot.isAiTurn) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (isClosed) {
        return;
      }

      snapshot = _engine.processAiMove(
        snapshot: state.snapshot,
        random: _random,
      );
      emit(
        state.copyWith(
          snapshot: snapshot,
          clearSelectedHandCard: true,
          selectedTableCards: const [],
        ),
      );
    }

    await _persistHighScoreIfNeeded();
  }

  Future<void> restartGame() async {
    final highScore = await _highScoreRepository.loadHighScore();
    emit(
      BasraGameState(
        snapshot: _engine.newGame(random: _random, highScore: highScore),
      ),
    );
  }

  void startNextRound() {
    if (state.snapshot.phase != GamePhase.roundOver) {
      return;
    }

    emit(
      state.copyWith(
        snapshot: _engine.nextRound(snapshot: state.snapshot, random: _random),
        clearSelectedHandCard: true,
        selectedTableCards: const [],
      ),
    );
  }

  Future<void> _persistHighScoreIfNeeded() async {
    final snapshot = state.snapshot;
    if (snapshot.phase != GamePhase.gameOver) {
      return;
    }

    await _highScoreRepository.saveHighScore(snapshot.highScore);
  }
}
