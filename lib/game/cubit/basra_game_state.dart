part of 'basra_game_cubit.dart';

class BasraGameState extends Equatable {
  const BasraGameState({
    required this.snapshot,
    this.selectedHandCard,
    this.selectedTableCards = const [],
    this.isLoadingHighScore = false,
    this.revealAiCards = false,
    this.historyExpanded = false,
    this.celebratedBasraMoveCount = 0,
  });

  final BasraGameSnapshot snapshot;
  final CardModel? selectedHandCard;
  final List<CardModel> selectedTableCards;
  final bool isLoadingHighScore;
  final bool revealAiCards;
  final bool historyExpanded;
  final int celebratedBasraMoveCount;

  BasraGameState copyWith({
    BasraGameSnapshot? snapshot,
    CardModel? selectedHandCard,
    bool clearSelectedHandCard = false,
    List<CardModel>? selectedTableCards,
    bool? isLoadingHighScore,
    bool? revealAiCards,
    bool? historyExpanded,
    int? celebratedBasraMoveCount,
  }) {
    return BasraGameState(
      snapshot: snapshot ?? this.snapshot,
      selectedHandCard: clearSelectedHandCard
          ? null
          : selectedHandCard ?? this.selectedHandCard,
      selectedTableCards: selectedTableCards ?? this.selectedTableCards,
      isLoadingHighScore: isLoadingHighScore ?? this.isLoadingHighScore,
      revealAiCards: revealAiCards ?? this.revealAiCards,
      historyExpanded: historyExpanded ?? this.historyExpanded,
      celebratedBasraMoveCount:
          celebratedBasraMoveCount ?? this.celebratedBasraMoveCount,
    );
  }

  @override
  List<Object?> get props => [
    snapshot,
    selectedHandCard,
    selectedTableCards,
    isLoadingHighScore,
    revealAiCards,
    historyExpanded,
    celebratedBasraMoveCount,
  ];
}
