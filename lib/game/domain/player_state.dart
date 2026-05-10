import 'package:basra_flutter/game/domain/card_model.dart';
import 'package:equatable/equatable.dart';

enum PlayerId { human, ai }

extension PlayerIdLabel on PlayerId {
  String get label => switch (this) {
    PlayerId.human => 'You',
    PlayerId.ai => 'Basra Bot',
  };
}

class PlayerState extends Equatable {
  const PlayerState({
    required this.id,
    required this.name,
    this.hand = const [],
    this.capturedCards = const [],
    this.basraCount = 0,
    this.totalScore = 0,
  });

  factory PlayerState.forId(PlayerId id) {
    return PlayerState(id: id, name: id.label);
  }

  final PlayerId id;
  final String name;
  final List<CardModel> hand;
  final List<CardModel> capturedCards;
  final int basraCount;
  final int totalScore;

  PlayerState copyWith({
    String? name,
    List<CardModel>? hand,
    List<CardModel>? capturedCards,
    int? basraCount,
    int? totalScore,
  }) {
    return PlayerState(
      id: id,
      name: name ?? this.name,
      hand: hand ?? this.hand,
      capturedCards: capturedCards ?? this.capturedCards,
      basraCount: basraCount ?? this.basraCount,
      totalScore: totalScore ?? this.totalScore,
    );
  }

  @override
  List<Object> get props => [
    id,
    name,
    hand,
    capturedCards,
    basraCount,
    totalScore,
  ];
}
