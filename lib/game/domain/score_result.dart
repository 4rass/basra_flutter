import 'package:equatable/equatable.dart';

class ScoreResult extends Equatable {
  const ScoreResult({
    required this.humanRoundPoints,
    required this.aiRoundPoints,
    required this.carryPoints,
    required this.isCardCountTie,
  });

  final int humanRoundPoints;
  final int aiRoundPoints;
  final int carryPoints;
  final bool isCardCountTie;

  @override
  List<Object> get props => [
    humanRoundPoints,
    aiRoundPoints,
    carryPoints,
    isCardCountTie,
  ];
}
