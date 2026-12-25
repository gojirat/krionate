import 'dart:async';
import 'package:flutter/material.dart';
import '../../app/ad_service.dart';
import '../../app/audio_service.dart';
import '../../app/review_manager.dart';
import '../../core/content.dart';
import '../../core/discoveries.dart';
import '../../core/matcher.dart';
import '../../core/session.dart';
import '../../core/tiers.dart';
import '../../data/progress.dart';
import '../theme.dart';
import '../vault_scene.dart';
import '../widgets/vault_widgets.dart';
import 'results_screen.dart';

enum _PromptPhase {
  reading,
  answering,
  revealed,
}

class GameScreen extends StatefulWidget {
  final DiveMode mode;
  final String setId;
  final String title;
  final List<PromptItem> prompts;
  final ProgressStore progress;
  final AudioService audio;
  final AdService ads;
  final ReviewManager reviews;
  final int? dailyIndex;
  final bool countsForStreak;

  const GameScreen({
    super.key,
    required this.mode,
    required this.setId,
    required this.title,
    required this.prompts,
    required this.progress,
    required this.audio,
    required this.ads,
    required this.reviews,
    this.dailyIndex,
    this.countsForStreak = false,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  static const int _readSeconds = 3;
  static const int _answerSeconds = 25;

  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final _matcher = const AnswerMatcher();

  int _index = 0;
  int _totalScore = 0;
  int _combo = 0;
  int _bestCombo = 0;
  int _comboBonus = 0;
  int _tracesLeft = 2;
  int _secondsLeft = _readSeconds;
  _PromptPhase _phase = _PromptPhase.reading;
  Timer? _timer;
  Timer? _missFlashTimer;

  String? _feedbackText;
  Color _feedbackColor = VaultColors.ice;
  TraceClue? _activeClue;
  bool _showMissFlash = false;
  PromptOutcome? _currentOutcome;
  bool _rewardUsedThisPrompt = false;
  bool _rewardAvailable = false;
  final List<PromptOutcome> _outcomes = [];

  @override
  void initState() {
    super.initState();
    widget.audio.play('audio/descend.wav');
    _startPrompt();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _missFlashTimer?.cancel();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  PromptItem get _prompt => widget.prompts[_index];

  void _startPrompt() {
    _timer?.cancel();
    _missFlashTimer?.cancel();
    _controller.clear();
    setState(() {
      _phase = _PromptPhase.reading;
      _secondsLeft = _readSeconds;
      _feedbackText = null;
      _activeClue = null;
      _showMissFlash = false;
      _currentOutcome = null;
      _rewardUsedThisPrompt = false;
      _rewardAvailable = false;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_secondsLeft > 1) {
        setState(() => _secondsLeft -= 1);
        if (_phase == _PromptPhase.answering && _secondsLeft <= 5) {
          widget.audio.play('audio/tick.wav');
        }
      } else {
        if (_phase == _PromptPhase.reading) {
          _enterAnsweringPhase();
        } else if (_phase == _PromptPhase.answering) {
          _onTimeout();
        }
      }
    });
  }

  void _enterAnsweringPhase() {
    if (_phase != _PromptPhase.reading) return;
    setState(() {
      _phase = _PromptPhase.answering;
      _secondsLeft = _answerSeconds;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  Future<void> _useSignalTrace() async {
    if (_phase != _PromptPhase.answering) return;
    if (_tracesLeft <= 0) {
      final earned = await widget.ads.watchOptInRewarded(
        context,
        actionLabel: 'Extra Signal Trace',
      );
      if (!earned || !mounted) return;
      setState(() => _tracesLeft += 1);
    }

    widget.audio.play('audio/bubble.wav');
    widget.audio.hapticLight();
    final deeper = _activeClue != null;
    setState(() {
      _tracesLeft -= 1;
      _activeClue = TraceHintEngine.generate(
        _prompt,
        revealLastLetter: deeper,
      );
    });
  }

  Future<void> _onTimeout() async {
    _timer?.cancel();
    widget.audio.play('audio/timeout.wav');
    widget.audio.hapticMedium();
    final outcome = PromptOutcome(
      prompt: _prompt,
      timedOut: true,
    );
    _outcomes.add(outcome);
    _combo = 0;
    final rewardReady =
        !_rewardUsedThisPrompt && await widget.ads.isRewardedReady();
    if (!mounted) return;
    setState(() {
      _phase = _PromptPhase.revealed;
      _currentOutcome = outcome;
      _rewardAvailable = rewardReady;
      _feedbackText = 'Signal timed out! +0 pts';
      _feedbackColor = VaultColors.coral;
    });
  }

  Future<void> _useExtraTimeReward() async {
    await widget.ads.showRewarded(
      onRewardEarned: () {
        if (!mounted) return;
        if (_outcomes.isNotEmpty && _outcomes.last.timedOut) {
          _outcomes.removeLast();
        }
        _timer?.cancel();
        setState(() {
          _rewardUsedThisPrompt = true;
          _rewardAvailable = false;
          _currentOutcome = null;
          _phase = _PromptPhase.answering;
          _secondsLeft = 15;
          _feedbackText = '+15s Signal Boost!';
          _feedbackColor = VaultColors.emerald;
        });
        _timer = Timer.periodic(const Duration(seconds: 1), (t) {
          if (!mounted) return;
          if (_secondsLeft > 1) {
            setState(() => _secondsLeft -= 1);
            if (_secondsLeft <= 5) {
              widget.audio.play('audio/tick.wav');
            }
          } else {
            _onTimeout();
          }
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _focusNode.requestFocus();
        });
      },
    );
  }

  void _submit() {
    if (_phase != _PromptPhase.answering) return;
    final raw = _controller.text.trim();
    if (raw.isEmpty) return;

    final result = _matcher.match(_prompt, raw);
    switch (result) {
      case MatchHit(:final entry, :final wasFuzzy):
        _timer?.cancel();
        _missFlashTimer?.cancel();
        widget.audio.play(entry.tier.audioAsset);
        if (entry.tier == Tier.gem) {
          widget.audio.play('audio/glimmer.wav');
        }
        widget.audio.hapticMedium();

        _combo += 1;
        if (_combo > _bestCombo) _bestCombo = _combo;
        final bonus = _combo >= 3 ? 10 : (_combo == 2 ? 5 : 0);
        _comboBonus += bonus;

        final outcome = PromptOutcome(
          prompt: _prompt,
          userAnswer: raw,
          matchedEntry: entry,
        );
        _outcomes.add(outcome);
        final bonusTag = bonus > 0 ? ' (+$bonus chain!)' : '';
        setState(() {
          _showMissFlash = false;
          _totalScore += entry.tier.points + bonus;
          _phase = _PromptPhase.revealed;
          _currentOutcome = outcome;
          _feedbackText = wasFuzzy
              ? 'Matched "${entry.display}"! +${entry.tier.points} pts$bonusTag'
              : '${entry.tier.label}! +${entry.tier.points} pts$bonusTag';
          _feedbackColor = entry.tier.color;
        });

      case MatchTypoHint():
        widget.audio.play('audio/typo.wav');
        widget.audio.hapticLight();
        setState(() {
          _feedbackText = 'Close signal! Check your spelling.';
          _feedbackColor = VaultColors.gold;
        });

      case MatchMiss():
        widget.audio.play('audio/reject.wav');
        widget.audio.hapticLight();
        _missFlashTimer?.cancel();
        setState(() {
          _showMissFlash = true;
          _feedbackText = 'Key rejected — try another word!';
          _feedbackColor = VaultColors.coral;
        });
        _missFlashTimer = Timer(const Duration(milliseconds: 850), () {
          if (mounted) setState(() => _showMissFlash = false);
        });
        _controller.clear();
    }
  }

  Future<void> _next() async {
    widget.audio.play('audio/tap.wav');
    if (_index + 1 < widget.prompts.length) {
      setState(() => _index += 1);
      _startPrompt();
      return;
    }

    widget.audio.play('audio/results.wav');
    final beforeIds = VaultRelic.catalog
        .where((d) => d.isUnlocked(widget.progress))
        .map((d) => d.id)
        .toSet();

    final summary = DiveSummary(
      mode: widget.mode,
      setId: widget.setId,
      title: widget.title,
      totalScore: _totalScore,
      maxScore: widget.prompts.length * 100,
      comboBonus: _comboBonus,
      bestCombo: _bestCombo,
      outcomes: List.unmodifiable(_outcomes),
      completedAt: DateTime.now(),
    );

    if (widget.mode == DiveMode.daily || widget.mode == DiveMode.archive) {
      await widget.progress.recordDailyRun(
        date: DateTime.now(),
        dayIndex: widget.dailyIndex ?? 0,
        score: _totalScore,
        apexKeys: summary.apexCount,
        countsForStreak: widget.countsForStreak,
        outcomes: _outcomes,
      );
    } else {
      await widget.progress.recordSetRun(
        setId: widget.setId,
        score: _totalScore,
        outcomes: _outcomes,
      );
    }

    final newRelics = VaultRelic.catalog
        .where(
          (d) => !beforeIds.contains(d.id) && d.isUnlocked(widget.progress),
        )
        .toList();

    if (!mounted) return;
    await widget.ads.showInterstitialIfReady();
    if (!mounted) return;
    await Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ResultsScreen(
          summary: summary,
          totalRunsCompleted: widget.progress.totalRunsCompleted,
          reviews: widget.reviews,
          newRelics: newRelics,
        ),
      ),
    );
  }

  Color _haloColor() {
    if (_phase == _PromptPhase.reading) return VaultColors.cyanPulse;
    if (_phase == _PromptPhase.answering) {
      return _showMissFlash
          ? VaultColors.coral
          : widget.progress.selectedEmblem.auraColor;
    }
    return _currentOutcome?.tier?.color ?? VaultColors.coral;
  }

  @override
  Widget build(BuildContext context) {
    final blocks = _totalScore * 10;
    final layer = SecurityLayer.forBlocks(blocks);
    final maxBarSeconds =
        _phase == _PromptPhase.reading ? _readSeconds : _answerSeconds;
    final fraction = (_secondsLeft / maxBarSeconds).clamp(0.0, 1.0);

    return Scaffold(
      body: VaultScene(
        blocks: blocks,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            '$blocks blk • ${layer.name}',
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontSize: 14,
                                  color: layer.accent,
                                ),
                          ),
                          const SizedBox(height: 5),
                          _NodeProgressStrip(
                            total: widget.prompts.length,
                            currentIndex: _index,
                            outcomes: _outcomes,
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        SignalPill(
                          label: '$_totalScore pts',
                          color: VaultColors.gold,
                        ),
                        if (_combo >= 2) ...[
                          const SizedBox(height: 4),
                          SignalPill(
                            icon: Icons.bolt_rounded,
                            label: '${_combo}x Chain',
                            color: VaultColors.amber,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_phase != _PromptPhase.revealed) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: fraction,
                              minHeight: 11,
                              backgroundColor:
                                  VaultColors.voidBg.withValues(alpha: 0.78),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                _phase == _PromptPhase.reading
                                    ? VaultColors.cyanPulse
                                    : (_secondsLeft <= 5
                                        ? VaultColors.coral
                                        : VaultColors.emerald),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _phase == _PromptPhase.reading
                                    ? Icons.radar_rounded
                                    : Icons.timer_outlined,
                                size: 15,
                                color: _secondsLeft <= 5 &&
                                        _phase == _PromptPhase.answering
                                    ? VaultColors.coral
                                    : VaultColors.mint,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _phase == _PromptPhase.reading
                                    ? 'Scanning prompt… $_secondsLeft s'
                                    : '$_secondsLeft s clock remaining',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: _secondsLeft <= 5 &&
                                          _phase == _PromptPhase.answering
                                      ? VaultColors.coral
                                      : VaultColors.mint,
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 10),
                        Center(
                          child: CipherHalo(
                            size: 108,
                            color: _haloColor(),
                            child: VaultEmblem(
                              size: 80,
                              borderColor: _haloColor(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        VaultGlassCard(
                          elevatedGlow: true,
                          accentColor: layer.accent,
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SignalPill(
                                    label: _prompt.theme.toUpperCase(),
                                    color: VaultColors.emerald,
                                  ),
                                  const SizedBox(width: 8),
                                  SignalPill(
                                    label:
                                        'Node ${_index + 1}/${widget.prompts.length}',
                                    color: VaultColors.slateLight,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _prompt.text,
                                textAlign: TextAlign.center,
                                style:
                                    Theme.of(context).textTheme.headlineSmall,
                              ),
                            ],
                          ),
                        ),
                        if (_phase == _PromptPhase.reading) ...[
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _enterAnsweringPhase,
                            icon: const Icon(Icons.fast_forward_rounded),
                            label: const Text("I'm Ready — Decode Now"),
                          ),
                        ],
                        if (_activeClue != null &&
                            _phase == _PromptPhase.answering) ...[
                          const SizedBox(height: 10),
                          VaultGlassCard(
                            accentColor: _activeClue!.targetTier.color,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.track_changes_rounded,
                                  color: _activeClue!.targetTier.color,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'SIGNAL TRACE • ${_activeClue!.targetTier.label.toUpperCase()} (+${_activeClue!.targetTier.points} pts)',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.0,
                                          color: _activeClue!.targetTier.color,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${_activeClue!.maskedPattern}  (${_activeClue!.letterCount} letters)',
                                        style: const TextStyle(
                                          fontFamily: 'Fredoka',
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: VaultColors.ice,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        if (_feedbackText != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(
                              _feedbackText!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: _feedbackColor,
                              ),
                            ),
                          ),
                        if (_phase == _PromptPhase.answering) ...[
                          TextField(
                            controller: _controller,
                            focusNode: _focusNode,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              hintText: 'Enter the rarest valid key…',
                              filled: true,
                              fillColor:
                                  VaultColors.voidBg.withValues(alpha: 0.88),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(18),
                                borderSide: const BorderSide(
                                  color: VaultColors.emerald,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(18),
                                borderSide: BorderSide(
                                  color: VaultColors.emerald
                                      .withValues(alpha: 0.45),
                                ),
                              ),
                              suffixIcon: IconButton(
                                onPressed: _submit,
                                icon: const Icon(
                                  Icons.send_rounded,
                                  color: VaultColors.emerald,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              OutlinedButton.icon(
                                onPressed: _useSignalTrace,
                                icon: Icon(
                                  _tracesLeft > 0
                                      ? Icons.track_changes_rounded
                                      : Icons.play_circle_outline_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  _tracesLeft > 0
                                      ? 'Trace ($_tracesLeft)'
                                      : '+1 Trace (Ad)',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: _submit,
                                  child: const Text('Submit Key'),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (_phase == _PromptPhase.revealed &&
                            _currentOutcome != null)
                          VaultGlassCard(
                            elevatedGlow: _currentOutcome!.tier == Tier.gem,
                            accentColor: _currentOutcome!.tier?.color ??
                                VaultColors.gold,
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                if (_currentOutcome!.tier != null) ...[
                                  TierBadgeIcon(
                                    tier: _currentOutcome!.tier!,
                                    size: 56,
                                  ),
                                  const SizedBox(height: 10),
                                ],
                                const Text(
                                  'APEX KEY FOR THIS NODE',
                                  style: TextStyle(
                                    fontSize: 11,
                                    letterSpacing: 1.1,
                                    fontWeight: FontWeight.w800,
                                    color: VaultColors.gold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _prompt.gem.display,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(color: VaultColors.gold),
                                ),
                                if (_prompt.fact.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    _prompt.fact,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: VaultColors.slateLight,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 16),
                                if (_currentOutcome!.timedOut &&
                                    _rewardAvailable) ...[
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      onPressed: _useExtraTimeReward,
                                      icon: const Icon(
                                        Icons.play_circle_outline_rounded,
                                      ),
                                      label: const Text(
                                        'Watch Ad for +15s Signal Boost',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                ],
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: _next,
                                    child: Text(
                                      _index + 1 < widget.prompts.length
                                          ? 'Next Vault Node'
                                          : 'View Run Summary',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NodeProgressStrip extends StatelessWidget {
  final int total;
  final int currentIndex;
  final List<PromptOutcome> outcomes;

  const _NodeProgressStrip({
    required this.total,
    required this.currentIndex,
    required this.outcomes,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < total; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            margin: const EdgeInsets.symmetric(horizontal: 2.5),
            width: i == currentIndex ? 22 : 11,
            height: 7,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              color: i < outcomes.length
                  ? (outcomes[i].tier?.color ?? VaultColors.coral)
                  : i == currentIndex
                      ? VaultColors.emerald
                      : VaultColors.slateLight.withValues(alpha: 0.25),
            ),
          ),
      ],
    );
  }
}
