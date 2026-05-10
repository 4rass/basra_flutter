import 'dart:async';
import 'dart:math' as math;

import 'package:basra_flutter/game/game.dart';
import 'package:basra_flutter/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

const _surfaceInk = Color(0xFF0A0F14);
const _panelInk = Color(0xFF101923);
const _neonCyan = Color(0xFF2FE6D0);
const _neonGold = Color(0xFFFFC857);
const _neonCoral = Color(0xFFFF5C7A);
const _paperWhite = Color(0xFFEFFCF8);

String _playerName(BuildContext context, PlayerId playerId) {
  return playerId == PlayerId.human ? context.l10n.you : context.l10n.bot;
}

String _historySummary(BuildContext context, MoveHistoryEntry entry) {
  final playerName = _playerName(context, entry.playerId);
  final playedLabel = entry.playedCard.displayLabel;
  if (!entry.capturedAnyCards) {
    return '$playerName ${context.l10n.floor}: $playedLabel';
  }

  final capturedLabels = entry.capturedCards
      .map((card) => card.displayLabel)
      .join(' ');
  final basraText = entry.isBasra ? ' ${context.l10n.basra}' : '';
  return '$playerName $playedLabel → $capturedLabels$basraText';
}

class BasraGamePage extends StatelessWidget {
  const BasraGamePage({
    required this.locale,
    required this.onLocaleChanged,
    super.key,
  });

  final Locale locale;
  final ValueChanged<Locale> onLocaleChanged;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => BasraGameCubit(
        highScoreRepository: const SharedPreferencesHighScoreRepository(),
      ),
      child: BasraGameView(
        locale: locale,
        onLocaleChanged: onLocaleChanged,
      ),
    );
  }
}

class BasraGameView extends StatelessWidget {
  const BasraGameView({
    required this.locale,
    required this.onLocaleChanged,
    super.key,
  });

  final Locale locale;
  final ValueChanged<Locale> onLocaleChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = context.watch<BasraGameCubit>().state;
    final snapshot = state.snapshot;
    final shouldCelebrateBasra =
        snapshot.lastMoveWasBasra &&
        snapshot.moveHistory.length > state.celebratedBasraMoveCount;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          PopupMenuButton<Locale>(
            tooltip: l10n.language,
            icon: const Icon(Icons.language),
            onSelected: onLocaleChanged,
            itemBuilder: (context) => [
              CheckedPopupMenuItem(
                value: const Locale('en'),
                checked: locale.languageCode == 'en',
                child: const Text('English'),
              ),
              CheckedPopupMenuItem(
                value: const Locale('he'),
                checked: locale.languageCode == 'he',
                child: const Text('עברית'),
              ),
            ],
          ),
          IconButton.filledTonal(
            tooltip: l10n.restartGame,
            onPressed: context.read<BasraGameCubit>().restartGame,
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF090D11),
                  Color(0xFF101923),
                  Color(0xFF111013),
                ],
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  children: [
                    _ScorePanel(state: state),
                    const SizedBox(height: 8),
                    _AiPanel(state: state),
                    const SizedBox(height: 8),
                    Expanded(child: _TableArea(state: state)),
                    const SizedBox(height: 8),
                    _MoveHistoryPanel(state: state),
                    if (state.historyExpanded) const SizedBox(height: 8),
                    _PlayerHand(state: state),
                  ],
                ),
              ),
            ),
          ),
          if (snapshot.phase == GamePhase.roundOver)
            _RoundOverOverlay(snapshot: snapshot),
          if (snapshot.phase == GamePhase.gameOver)
            _GameOverOverlay(snapshot: snapshot),
          if (shouldCelebrateBasra)
            _BasraCelebrationOverlay(entry: snapshot.lastMove!),
        ],
      ),
    );
  }
}

class _RoundOverOverlay extends StatelessWidget {
  const _RoundOverOverlay({required this.snapshot});

  final BasraGameSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final humanLeads = snapshot.human.totalScore > snapshot.ai.totalScore;
    final tied = snapshot.human.totalScore == snapshot.ai.totalScore;
    final title = tied
        ? l10n.roundComplete
        : humanLeads
        ? l10n.youLead
        : l10n.botLeads;

    return Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.5)),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _panelInk.withValues(alpha: 0.96),
                  border: Border.all(color: _neonCyan.withValues(alpha: 0.5)),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: _neonCyan.withValues(alpha: 0.16),
                      blurRadius: 28,
                      offset: const Offset(0, 16),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.flag, size: 48, color: _neonCyan),
                      const SizedBox(height: 10),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: _paperWhite,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.firstToWins(basraWinningScore),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: _paperWhite.withValues(alpha: 0.72),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _SummaryScoreTile(
                              label: l10n.you,
                              score: snapshot.human.totalScore,
                              cards: snapshot.human.capturedCards.length,
                              basras: snapshot.human.basraCount,
                              highlighted: humanLeads && !tied,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _SummaryScoreTile(
                              label: l10n.bot,
                              score: snapshot.ai.totalScore,
                              cards: snapshot.ai.capturedCards.length,
                              basras: snapshot.ai.basraCount,
                              highlighted: !humanLeads && !tied,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: context
                            .read<BasraGameCubit>()
                            .startNextRound,
                        icon: const Icon(Icons.arrow_forward),
                        label: Text(l10n.nextRound),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GameOverOverlay extends StatelessWidget {
  const _GameOverOverlay({required this.snapshot});

  final BasraGameSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final humanWon = snapshot.human.totalScore > snapshot.ai.totalScore;
    final tied = snapshot.human.totalScore == snapshot.ai.totalScore;
    final winnerName = tied
        ? l10n.tieGame
        : humanWon
        ? l10n.youWin
        : l10n.botWins;

    return Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.62)),
        child: Stack(
          children: [
            const Positioned.fill(child: _ConfettiBurst()),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: _panelInk.withValues(alpha: 0.96),
                      border: Border.all(
                        color: _neonGold.withValues(alpha: 0.7),
                      ),
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: _neonGold.withValues(alpha: 0.2),
                          blurRadius: 32,
                          offset: const Offset(0, 18),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            tied ? Icons.handshake : Icons.emoji_events,
                            size: 54,
                            color: tied ? _neonCyan : _neonGold,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            winnerName,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  color: _paperWhite,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.finalScore,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: _paperWhite.withValues(alpha: 0.7),
                                ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _SummaryScoreTile(
                                  label: l10n.you,
                                  score: snapshot.human.totalScore,
                                  cards: snapshot.human.capturedCards.length,
                                  basras: snapshot.human.basraCount,
                                  highlighted: humanWon && !tied,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _SummaryScoreTile(
                                  label: l10n.bot,
                                  score: snapshot.ai.totalScore,
                                  cards: snapshot.ai.capturedCards.length,
                                  basras: snapshot.ai.basraCount,
                                  highlighted: !humanWon && !tied,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            l10n.highScoreMoves(
                              snapshot.highScore,
                              snapshot.moveHistory.length,
                            ),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: _neonGold,
                                  letterSpacing: 0,
                                ),
                          ),
                          const SizedBox(height: 18),
                          FilledButton.icon(
                            onPressed: context
                                .read<BasraGameCubit>()
                                .restartGame,
                            icon: const Icon(Icons.refresh),
                            label: Text(l10n.playAgain),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryScoreTile extends StatelessWidget {
  const _SummaryScoreTile({
    required this.label,
    required this.score,
    required this.cards,
    required this.basras,
    required this.highlighted,
  });

  final String label;
  final int score;
  final int cards;
  final int basras;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final accent = highlighted ? _neonGold : _neonCyan;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: accent.withValues(alpha: highlighted ? 0.16 : 0.08),
        border: Border.all(color: accent.withValues(alpha: 0.42)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: _paperWhite,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              context.l10n.scoreValue(score),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: accent,
                fontWeight: FontWeight.w900,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              context.l10n.scoreDetails(cards, basras),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: _paperWhite.withValues(alpha: 0.74),
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfettiBurst extends StatefulWidget {
  const _ConfettiBurst();

  @override
  State<_ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<_ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    );
    unawaited(_controller.forward());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return CustomPaint(
          painter: _ConfettiPainter(progress: _controller.value),
        );
      },
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final colors = [_neonGold, _neonCyan, _neonCoral, _paperWhite];
    final center = Offset(size.width / 2, size.height * 0.28);
    final paint = Paint();

    for (var index = 0; index < 72; index += 1) {
      final angle = (index / 72) * math.pi * 2;
      final speed = 80.0 + ((index * 37) % 180);
      final drift = Offset(math.cos(angle), math.sin(angle)) * speed * progress;
      final gravity = Offset(0, 210 * progress * progress);
      final position = center + drift + gravity;
      final opacity = (1 - progress).clamp(0.0, 1.0);
      paint.color = colors[index % colors.length].withValues(alpha: opacity);

      canvas
        ..save()
        ..translate(position.dx, position.dy)
        ..rotate(angle + progress * math.pi * 2)
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: 6 + (index % 3) * 2,
              height: 10,
            ),
            const Radius.circular(2),
          ),
          paint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _ScorePanel extends StatelessWidget {
  const _ScorePanel({required this.state});

  final BasraGameState state;

  static const _scoringService = BasraScoringService();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final snapshot = state.snapshot;
    final humanLivePoints = _scoringService.liveRoundPoints(snapshot.human);
    final aiLivePoints = _scoringService.liveRoundPoints(snapshot.ai);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: _panelInk.withValues(alpha: 0.9),
        border: Border.all(color: _neonCyan.withValues(alpha: 0.28)),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: _neonCyan.withValues(alpha: 0.08),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: _PlayerScore(player: snapshot.human)),
                const SizedBox(width: 12),
                Expanded(child: _PlayerScore(player: snapshot.ai)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.liveRound(humanLivePoints, aiLivePoints),
                  style: textTheme.bodySmall?.copyWith(color: _neonCyan),
                ),
                Text(
                  l10n.highScore(snapshot.highScore),
                  style: textTheme.bodySmall?.copyWith(color: _neonGold),
                ),
                Text(
                  l10n.deckCount(snapshot.deck.length),
                  style: textTheme.bodySmall?.copyWith(color: _paperWhite),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _statusMessage(context, state),
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: _paperWhite),
            ),
          ],
        ),
      ),
    );
  }
}

String _statusMessage(BuildContext context, BasraGameState state) {
  final snapshot = state.snapshot;
  final selectedHandCard = state.selectedHandCard;
  if (selectedHandCard != null && snapshot.phase == GamePhase.playing) {
    return context.l10n.selectTableCards(selectedHandCard.displayLabel);
  }

  if (snapshot.phase == GamePhase.gameOver) {
    final humanWon = snapshot.human.totalScore > snapshot.ai.totalScore;
    final tied = snapshot.human.totalScore == snapshot.ai.totalScore;
    if (tied) {
      return context.l10n.tieGame;
    }
    return humanWon ? context.l10n.youWin : context.l10n.botWins;
  }

  if (snapshot.phase == GamePhase.roundOver) {
    return context.l10n.roundComplete;
  }

  final lastMove = snapshot.lastMove;
  if (lastMove != null) {
    return _historySummary(context, lastMove);
  }

  return snapshot.isHumanTurn ? context.l10n.yourTurn : context.l10n.aiTurn;
}

class _PlayerScore extends StatelessWidget {
  const _PlayerScore({required this.player});

  final PlayerState player;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_playerName(context, player.id), style: textTheme.titleSmall),
        Text(
          l10n.playerStats(
            player.totalScore,
            player.capturedCards.length,
            player.basraCount,
          ),
          style: textTheme.bodySmall?.copyWith(
            color: _paperWhite.withValues(alpha: 0.76),
          ),
        ),
      ],
    );
  }
}

class _AiPanel extends StatelessWidget {
  const _AiPanel({required this.state});

  final BasraGameState state;

  @override
  Widget build(BuildContext context) {
    final snapshot = state.snapshot;
    final isAiTurn = snapshot.currentTurn == PlayerId.ai;
    final l10n = context.l10n;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: _surfaceInk.withValues(alpha: 0.72),
        border: Border.all(color: _paperWhite.withValues(alpha: 0.08)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.style, size: 18, color: _neonGold),
                    const SizedBox(width: 8),
                    Text(l10n.aiHand(snapshot.ai.hand.length)),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Tooltip(
                      message: state.revealAiCards
                          ? l10n.hideOpponentCards
                          : l10n.revealOpponentCards,
                      child: IconButton.filledTonal(
                        onPressed: context
                            .read<BasraGameCubit>()
                            .toggleRevealAiCards,
                        icon: Icon(
                          state.revealAiCards
                              ? Icons.visibility_off
                              : Icons.visibility,
                          size: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Chip(
                      avatar: Icon(
                        isAiTurn ? Icons.smart_toy : Icons.person,
                        size: 18,
                        color: isAiTurn ? _neonCoral : _neonCyan,
                      ),
                      label: Text(isAiTurn ? l10n.aiTurn : l10n.yourTurn),
                    ),
                  ],
                ),
              ],
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: snapshot.ai.hand.isEmpty
                  ? const SizedBox.shrink()
                  : Padding(
                      key: ValueKey(state.revealAiCards),
                      padding: const EdgeInsets.only(top: 10),
                      child: _AiHandPreview(
                        cards: snapshot.ai.hand,
                        revealed: state.revealAiCards,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AiHandPreview extends StatelessWidget {
  const _AiHandPreview({required this.cards, required this.revealed});

  final List<CardModel> cards;
  final bool revealed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 60,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: cards.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final card = cards[index];
          return AnimatedSwitcher(
            duration: Duration(milliseconds: 180 + (index * 24)),
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: ScaleTransition(scale: animation, child: child),
              );
            },
            child: revealed
                ? _GameCard(
                    key: ValueKey('ai-${card.displayLabel}-$index'),
                    card: card,
                    selected: false,
                    enabled: false,
                    compact: true,
                  )
                : _CardBack(key: ValueKey('back-$index')),
          );
        },
      ),
    );
  }
}

class _TableArea extends StatelessWidget {
  const _TableArea({required this.state});

  final BasraGameState state;

  @override
  Widget build(BuildContext context) {
    final tableCards = state.snapshot.tableCards;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: _surfaceInk.withValues(alpha: 0.7),
        border: Border.all(color: _neonCyan.withValues(alpha: 0.18)),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.26),
            blurRadius: 18,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: tableCards.isEmpty
              ? Text(
                  context.l10n.tableClear,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: _paperWhite),
                )
              : Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final card in tableCards)
                      _SelectableTableCard(
                        card: card,
                        selected: state.selectedTableCards.contains(card),
                        enabled:
                            state.selectedHandCard != null &&
                            state.snapshot.isHumanTurn,
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _SelectableTableCard extends StatelessWidget {
  const _SelectableTableCard({
    required this.card,
    required this.selected,
    required this.enabled,
  });

  final CardModel card;
  final bool selected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return _GameCard(
      card: card,
      selected: selected,
      enabled: enabled,
      compact: false,
      onTap: enabled
          ? () {
              unawaited(HapticFeedback.selectionClick());
              context.read<BasraGameCubit>().toggleTableCard(card);
            }
          : null,
    );
  }
}

class _MoveHistoryPanel extends StatelessWidget {
  const _MoveHistoryPanel({required this.state});

  final BasraGameState state;

  @override
  Widget build(BuildContext context) {
    final history = state.snapshot.moveHistory;
    final recentHistory = history.reversed.take(5).toList();
    final l10n = context.l10n;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: _surfaceInk.withValues(alpha: 0.78),
        border: Border.all(color: _neonGold.withValues(alpha: 0.18)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        height: state.historyExpanded ? 132 : 52,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            12,
            6,
            12,
            6,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: context.read<BasraGameCubit>().toggleHistoryExpanded,
                child: SizedBox(
                  height: 40,
                  child: Row(
                    children: [
                      const Icon(Icons.history, size: 16, color: _neonGold),
                      const SizedBox(width: 8),
                      Text(
                        l10n.cardHistory,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: _paperWhite,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        l10n.moveCount(history.length),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: _paperWhite.withValues(alpha: 0.68),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        state.historyExpanded
                            ? l10n.hideHistory
                            : l10n.showHistory,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: _neonGold,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Tooltip(
                        message: state.historyExpanded
                            ? l10n.collapseHistory
                            : l10n.expandHistory,
                        child: Icon(
                          state.historyExpanded
                              ? Icons.expand_less
                              : Icons.expand_more,
                          color: _neonGold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (state.historyExpanded) ...[
                const SizedBox(height: 6),
                SizedBox(
                  height: 72,
                  child: recentHistory.isEmpty
                      ? Text(
                          l10n.noCardsPlayed,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: _paperWhite.withValues(alpha: 0.62),
                              ),
                        )
                      : ListView.separated(
                          reverse: true,
                          scrollDirection: Axis.horizontal,
                          itemCount: recentHistory.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            return _HistoryChip(entry: recentHistory[index]);
                          },
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BasraCelebrationOverlay extends StatefulWidget {
  const _BasraCelebrationOverlay({required this.entry});

  final MoveHistoryEntry entry;

  @override
  State<_BasraCelebrationOverlay> createState() =>
      _BasraCelebrationOverlayState();
}

class _BasraCelebrationOverlayState extends State<_BasraCelebrationOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    );
    unawaited(_controller.forward());

    Future<void>.delayed(const Duration(milliseconds: 1450), () {
      if (mounted) {
        context.read<BasraGameCubit>().markBasraCelebrated();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final opacity = (1 - _controller.value).clamp(0.0, 1.0);
            final scale = 0.86 + (_controller.value * 0.22);

            return Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _ConfettiPainter(progress: _controller.value),
                  ),
                ),
                Center(
                  child: Opacity(
                    opacity: opacity,
                    child: Transform.scale(
                      scale: scale,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: _panelInk.withValues(alpha: 0.92),
                          border: Border.all(
                            color: _neonGold.withValues(alpha: 0.76),
                          ),
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: _neonGold.withValues(alpha: 0.24),
                              blurRadius: 34,
                              offset: const Offset(0, 16),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 26,
                            vertical: 18,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                context.l10n.basra,
                                style: const TextStyle(
                                  color: _neonGold,
                                  fontSize: 34,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                context.l10n.basraSwept(
                                  _playerName(context, widget.entry.playerId),
                                  widget.entry.playedCard.displayLabel,
                                ),
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: _paperWhite),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                context.l10n.basraPoints,
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(
                                      color: _neonCyan,
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HistoryChip extends StatelessWidget {
  const _HistoryChip({required this.entry});

  final MoveHistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isHuman = entry.playerId == PlayerId.human;
    final accent = entry.isBasra
        ? _neonGold
        : isHuman
        ? _neonCyan
        : _neonCoral;
    final capturedText = entry.capturedAnyCards
        ? entry.capturedCards.map((card) => card.displayLabel).join(' ')
        : l10n.floor;

    return Tooltip(
      message: _historySummary(context, entry),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 126,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.1),
          border: Border.all(color: accent.withValues(alpha: 0.42)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(
                  isHuman ? Icons.person : Icons.smart_toy,
                  color: accent,
                  size: 14,
                ),
                const SizedBox(width: 6),
                Text(
                  entry.playedCard.displayLabel,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: _paperWhite,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0,
                  ),
                ),
                if (entry.isBasra) ...[
                  const Spacer(),
                  Text(
                    'B',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: _neonGold,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0,
                    ),
                  ),
                ],
              ],
            ),
            Text(
              capturedText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: _paperWhite.withValues(alpha: 0.72),
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerHand extends StatelessWidget {
  const _PlayerHand({required this.state});

  final BasraGameState state;

  @override
  Widget build(BuildContext context) {
    final hand = state.snapshot.human.hand;
    final canSelect =
        state.snapshot.isHumanTurn && state.snapshot.phase == GamePhase.playing;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.l10n.yourHand,
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(color: _paperWhite),
        ),
        const SizedBox(height: 6),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final card in hand)
              _HandCardButton(
                card: card,
                selected: state.selectedHandCard == card,
                enabled: canSelect,
              ),
          ],
        ),
      ],
    );
  }
}

class _HandCardButton extends StatelessWidget {
  const _HandCardButton({
    required this.card,
    required this.selected,
    required this.enabled,
  });

  final CardModel card;
  final bool selected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return _GameCard(
      card: card,
      selected: selected,
      enabled: enabled,
      compact: false,
      onTap: enabled
          ? () {
              unawaited(HapticFeedback.lightImpact());
              context.read<BasraGameCubit>().selectHandCard(card);
            }
          : null,
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.card,
    required this.selected,
    required this.enabled,
    required this.compact,
    super.key,
    this.onTap,
  });

  final CardModel card;
  final bool selected;
  final bool enabled;
  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isRed = card.suit == Suit.diamonds || card.suit == Suit.hearts;
    final accent = selected
        ? _neonCyan
        : isRed
        ? _neonCoral
        : _paperWhite;
    final width = compact ? 46.0 : 64.0;
    final height = compact ? 60.0 : 88.0;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      builder: (context, entrance, child) {
        return Transform.translate(
          offset: Offset(0, (1 - entrance) * 10),
          child: Opacity(opacity: entrance, child: child),
        );
      },
      child: AnimatedScale(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        scale: selected ? 1.06 : 1,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          width: width,
          height: height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                if (selected)
                  const Color(0xFF183E42)
                else
                  const Color(0xFFF8FFF9),
                if (selected)
                  const Color(0xFF10262F)
                else
                  const Color(0xFFE6ECE8),
              ],
            ),
            border: Border.all(
              color: selected ? _neonCyan : accent.withValues(alpha: 0.34),
              width: selected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: selected
                    ? _neonCyan.withValues(alpha: 0.38)
                    : Colors.black.withValues(alpha: 0.22),
                blurRadius: selected ? 24 : 12,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: enabled ? onTap : null,
              child: Opacity(
                opacity: enabled ? 1 : 0.58,
                child: Stack(
                  children: [
                    Positioned(
                      top: compact ? 5 : 7,
                      left: compact ? 6 : 8,
                      child: Text(
                        card.rank.shortLabel,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: selected ? _paperWhite : accent,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                    Positioned(
                      right: compact ? 6 : 8,
                      bottom: compact ? 5 : 7,
                      child: Text(
                        card.suit.symbol,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: selected ? _paperWhite : accent,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                    Positioned(
                      right: compact ? 6 : 7,
                      top: compact ? 5 : 7,
                      child: Text(
                        card.suit.symbol,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: (selected ? _paperWhite : accent).withValues(
                            alpha: 0.68,
                          ),
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                    Center(
                      child: _CardFace(card: card, selected: selected),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CardBack extends StatelessWidget {
  const _CardBack({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 46,
      height: 60,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF122A34), Color(0xFF070B10)],
        ),
        border: Border.all(color: _neonCyan.withValues(alpha: 0.48)),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: _neonCyan.withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Center(
            child: Container(
              width: 30,
              height: 42,
              decoration: BoxDecoration(
                border: Border.all(color: _neonGold.withValues(alpha: 0.64)),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          Center(
            child: Text(
              'B',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: _neonCyan,
                fontWeight: FontWeight.w900,
                letterSpacing: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardFace extends StatelessWidget {
  const _CardFace({required this.card, required this.selected});

  final CardModel card;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final isRed = card.suit == Suit.diamonds || card.suit == Suit.hearts;
    final color = selected
        ? _paperWhite
        : isRed
        ? const Color(0xFFB4233D)
        : const Color(0xFF101923);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          card.suit.symbol,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: color.withValues(alpha: 0.9),
            fontWeight: FontWeight.w900,
            letterSpacing: 0,
          ),
        ),
        Text(
          card.rank.shortLabel,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w900,
            letterSpacing: 0,
          ),
        ),
      ],
    );
  }
}
