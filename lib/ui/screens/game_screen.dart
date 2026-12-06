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
import '../ocean_scene.dart';
import '../theme.dart';
import '../widgets/abyss_widgets.dart';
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
  int _sonarPingsLeft = 2;
  int _secondsLeft = _readSeconds;
  _PromptPhase _phase = _PromptPhase.reading;
  Timer? _timer;
  Timer? _oopsTimer;

  String? _feedbackText;
  Color _feedbackColor = GlimmerColors.ice;
  SonarPingClue? _activeClue;
  bool _showOopsAnim = false;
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
    _oopsTimer?.cancel();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  PromptItem get _prompt => widget.prompts[_index];

  void _startPrompt() {
    _timer?.cancel();
    _oopsTimer?.cancel();
    _controller.clear();
    setState(() {
      _phase = _PromptPhase.reading;
      _secondsLeft = _readSeconds;
      _feedbackText = null;
      _activeClue = null;
      _showOopsAnim = false;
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

  Future<void> _useSonarPing() async {
    if (_phase != _PromptPhase.answering) return;
    if (_sonarPingsLeft <= 0) {
      final earned = await widget.ads.watchOptInRewarded(
        context,
        actionLabel: 'Extra Sonar Ping',
      );
      if (!earned || !mounted) return;
      setState(() => _sonarPingsLeft += 1);
    }

    widget.audio.play('audio/bubble.wav');
    widget.audio.hapticLight();
    final deeper = _activeClue != null;
    setState(() {
      _sonarPingsLeft -= 1;
      _activeClue = SonarHintEngine.generate(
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
      _feedbackText = 'Out of air! +0 pts';
      _feedbackColor = GlimmerColors.coral;
    });
  }

  Future<void> _useExtraAirReward() async {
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
          _feedbackText = '+15s Extra Air!';
          _feedbackColor = GlimmerColors.cyanBright;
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
        _oopsTimer?.cancel();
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
        final bonusTag = bonus > 0 ? ' (+$bonus combo!)' : '';
        setState(() {
          _showOopsAnim = false;
          _totalScore += entry.tier.points + bonus;
          _phase = _PromptPhase.revealed;
          _currentOutcome = outcome;
          _feedbackText = wasFuzzy
              ? 'Accepted "${entry.display}"! +${entry.tier.points} pts$bonusTag'
              : '${entry.tier.label}! +${entry.tier.points} pts$bonusTag';
          _feedbackColor = entry.tier.color;
        });

      case MatchTypoHint():
        widget.audio.play('audio/typo.wav');
        widget.audio.hapticLight();
        setState(() {
          _feedbackText = 'Close! Check your spelling and try again.';
          _feedbackColor = GlimmerColors.gold;
        });

      case MatchMiss():
        widget.audio.play('audio/reject.wav');
        widget.audio.hapticLight();
        _oopsTimer?.cancel();
        setState(() {
          _showOopsAnim = true;
          _feedbackText = 'Not on the list — try another answer!';
          _feedbackColor = GlimmerColors.coral;
        });
        _oopsTimer = Timer(const Duration(milliseconds: 950), () {
          if (mounted) setState(() => _showOopsAnim = false);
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
    final beforeIds = ReefDiscovery.catalog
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
      await widget.progress.recordDailyDive(
        date: DateTime.now(),
        dayIndex: widget.dailyIndex ?? 0,
        score: _totalScore,
        gems: summary.gemsCount,
        countsForStreak: widget.countsForStreak,
        outcomes: _outcomes,
      );
    } else {
      await widget.progress.recordSetDive(
        setId: widget.setId,
        score: _totalScore,
        outcomes: _outcomes,
      );
    }

    final newDiscoveries = ReefDiscovery.catalog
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
          totalDivesCompleted: widget.progress.totalDivesCompleted,
          reviews: widget.reviews,
          newDiscoveries: newDiscoveries,
        ),
      ),
    );
  }

  Color _haloColor() {
    if (_phase == _PromptPhase.reading) return GlimmerColors.sky;
    if (_phase == _PromptPhase.answering) {
      return _showOopsAnim ? GlimmerColors.coral : GlimmerColors.cyanBright;
    }
    return _currentOutcome?.tier?.color ?? GlimmerColors.coral;
  }

  @override
  Widget build(BuildContext context) {
    final depthMeters = _totalScore * 10;
    final zone = OceanZone.forDepth(depthMeters);
    final maxBarSeconds =
        _phase == _PromptPhase.reading ? _readSeconds : _answerSeconds;
    final fraction = (_secondsLeft / maxBarSeconds).clamp(0.0, 1.0);

    return Scaffold(
      body: OceanScene(
        depthMeters: depthMeters,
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
                            '$depthMeters m • ${zone.name}',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(color: GlimmerColors.cyanBright),
                          ),
                          const SizedBox(height: 4),
                          _SonarProgressStrip(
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
                        GlowPill(
                          label: '$_totalScore pts',
                          color: GlimmerColors.gold,
                        ),
                        if (_combo >= 2) ...[
                          const SizedBox(height: 4),
                          GlowPill(
                            icon: Icons.bolt_rounded,
                            label: '${_combo}x Current',
                            color: GlimmerColors.amber,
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
                                  GlimmerColors.abyss.withValues(alpha: 0.72),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                _phase == _PromptPhase.reading
                                    ? GlimmerColors.sky
                                    : (_secondsLeft <= 5
                                        ? GlimmerColors.coral
                                        : GlimmerColors.cyanBright),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _phase == _PromptPhase.reading
                                    ? Icons.visibility_rounded
                                    : Icons.air_rounded,
                                size: 15,
                                color: _secondsLeft <= 5 &&
                                        _phase == _PromptPhase.answering
                                    ? GlimmerColors.coral
                                    : GlimmerColors.foam,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _phase == _PromptPhase.reading
                                    ? 'Scanning prompt… $_secondsLeft s'
                                    : '$_secondsLeft s oxygen remaining',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: _secondsLeft <= 5 &&
                                          _phase == _PromptPhase.answering
                                      ? GlimmerColors.coral
                                      : GlimmerColors.foam,
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 10),
                        Center(
                          child: SonarHalo(
                            size: 108,
                            color: _haloColor(),
                            child: AppIconMedallion(
                              size: 80,
                              borderColor: _haloColor(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        AbyssGlassCard(
                          elevatedGlow: true,
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  GlowPill(
                                    label: _prompt.theme.toUpperCase(),
                                    color: GlimmerColors.cyanBright,
                                  ),
                                  const SizedBox(width: 8),
                                  GlowPill(
                                    label:
                                        'Prompt ${_index + 1}/${widget.prompts.length}',
                                    color: GlimmerColors.sky,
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
                            label: const Text("I'm Ready — Answer Now"),
                          ),
                        ],
                        if (_activeClue != null &&
                            _phase == _PromptPhase.answering) ...[
                          const SizedBox(height: 10),
                          AbyssGlassCard(
                            accentColor: _activeClue!.targetTier.color,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.radar_rounded,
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
                                        'SONAR PING • ${_activeClue!.targetTier.label.toUpperCase()} (+${_activeClue!.targetTier.points} pts)',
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
                                          color: GlimmerColors.ice,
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
                              hintText: 'Type the rarest answer you know…',
                              filled: true,
                              fillColor:
                                  GlimmerColors.abyss.withValues(alpha: 0.85),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(18),
                                borderSide: const BorderSide(
                                  color: GlimmerColors.cyanBright,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(18),
                                borderSide: BorderSide(
                                  color: GlimmerColors.cyanBright
                                      .withValues(alpha: 0.45),
                                ),
                              ),
                              suffixIcon: IconButton(
                                onPressed: _submit,
                                icon: const Icon(
                                  Icons.send_rounded,
                                  color: GlimmerColors.cyanBright,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              OutlinedButton.icon(
                                onPressed: _useSonarPing,
                                icon: Icon(
                                  _sonarPingsLeft > 0
                                      ? Icons.radar_rounded
                                      : Icons.play_circle_outline_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  _sonarPingsLeft > 0
                                      ? 'Ping ($_sonarPingsLeft)'
                                      : '+1 Ping (Ad)',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: _submit,
                                  child: const Text('Submit Answer'),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (_phase == _PromptPhase.revealed &&
                            _currentOutcome != null)
                          AbyssGlassCard(
                            elevatedGlow: _currentOutcome!.tier == Tier.gem,
                            accentColor: _currentOutcome!.tier?.color ??
                                GlimmerColors.gold,
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                if (_currentOutcome!.tier != null) ...[
                                  Image.asset(
                                    _currentOutcome!.tier!.badgeAsset,
                                    width: 64,
                                    height: 64,
                                    filterQuality: FilterQuality.none,
                                  ),
                                  const SizedBox(height: 8),
                                ],
                                const Text(
                                  'THE GEM OF THIS PROMPT',
                                  style: TextStyle(
                                    fontSize: 11,
                                    letterSpacing: 1.1,
                                    fontWeight: FontWeight.w800,
                                    color: GlimmerColors.gold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _prompt.gem.display,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(color: GlimmerColors.gold),
                                ),
                                if (_prompt.fact.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    _prompt.fact,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: GlimmerColors.sky,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 16),
                                if (_currentOutcome!.timedOut &&
                                    _rewardAvailable) ...[
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      onPressed: _useExtraAirReward,
                                      icon: const Icon(
                                        Icons.play_circle_outline_rounded,
                                      ),
                                      label: const Text(
                                        'Watch Ad for +15s Extra Air',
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
                                          ? 'Dive to Next Prompt'
                                          : 'See Dive Results',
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

class _SonarProgressStrip extends StatelessWidget {
  final int total;
  final int currentIndex;
  final List<PromptOutcome> outcomes;

  const _SonarProgressStrip({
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
                  ? (outcomes[i].tier?.color ?? GlimmerColors.coral)
                  : i == currentIndex
                      ? GlimmerColors.cyanBright
                      : GlimmerColors.sky.withValues(alpha: 0.25),
            ),
          ),
      ],
    );
  }
}
