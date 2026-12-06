import 'dart:async';
import 'dart:math';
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

/// Fast-paced 60-second oxygen survival blitz mode.
/// Rarer answers refill more oxygen (+2s Bubble up to +10s Gem).
class SonarRushScreen extends StatefulWidget {
  final List<PromptItem> promptPool;
  final ProgressStore progress;
  final AudioService audio;
  final AdService ads;
  final ReviewManager reviews;

  const SonarRushScreen({
    super.key,
    required this.promptPool,
    required this.progress,
    required this.audio,
    required this.ads,
    required this.reviews,
  });

  @override
  State<SonarRushScreen> createState() => _SonarRushScreenState();
}

class _SonarRushScreenState extends State<SonarRushScreen> {
  static const int _startingOxygen = 60;
  static const int _maxOxygen = 75;

  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final _matcher = const AnswerMatcher();
  late final List<PromptItem> _deck;

  int _index = 0;
  int _oxygen = _startingOxygen;
  int _score = 0;
  int _combo = 0;
  int _bestCombo = 0;
  int _comboBonus = 0;
  int _pingsLeft = 2;
  bool _finished = false;
  bool _reviveUsed = false;
  bool _reviveReady = false;

  Timer? _timer;
  SonarPingClue? _activeClue;
  String? _feedbackText;
  Color _feedbackColor = GlimmerColors.cyanBright;
  final List<PromptOutcome> _outcomes = [];

  @override
  void initState() {
    super.initState();
    _deck = List<PromptItem>.from(widget.promptPool)..shuffle(Random());
    widget.audio.play('audio/descend.wav');
    _startClock();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  PromptItem get _prompt => _deck[_index % _deck.length];

  void _startClock() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _finished) return;
      if (_oxygen > 1) {
        setState(() => _oxygen -= 1);
        if (_oxygen <= 8) {
          widget.audio.play('audio/tick.wav');
        }
      } else {
        _onOxygenDepleted();
      }
    });
  }

  int _oxygenGainForTier(Tier tier) => switch (tier) {
        Tier.bubble => 2,
        Tier.herring => 3,
        Tier.shoal => 4,
        Tier.pearl => 6,
        Tier.abyssal => 8,
        Tier.gem => 10,
      };

  void _submit() {
    if (_finished) return;
    final raw = _controller.text.trim();
    if (raw.isEmpty) return;

    final result = _matcher.match(_prompt, raw);
    switch (result) {
      case MatchHit(:final entry, :final wasFuzzy):
        widget.audio.play(entry.tier.audioAsset);
        if (entry.tier == Tier.gem) {
          widget.audio.play('audio/glimmer.wav');
        }
        widget.audio.hapticMedium();

        _combo += 1;
        if (_combo > _bestCombo) _bestCombo = _combo;
        final bonus = _combo >= 3 ? 10 : (_combo == 2 ? 5 : 0);
        _comboBonus += bonus;
        final airGain = _oxygenGainForTier(entry.tier);

        _outcomes.add(
          PromptOutcome(
            prompt: _prompt,
            userAnswer: raw,
            matchedEntry: entry,
          ),
        );
        _controller.clear();
        setState(() {
          _score += entry.tier.points + bonus;
          _oxygen = (_oxygen + airGain).clamp(0, _maxOxygen);
          _index += 1;
          _activeClue = null;
          _feedbackText = wasFuzzy
              ? '"${entry.display}" • +${entry.tier.points} pts & +${airGain}s O₂!'
              : '${entry.tier.label}! +${entry.tier.points} pts & +${airGain}s O₂!';
          _feedbackColor = entry.tier.color;
        });

      case MatchTypoHint():
        widget.audio.play('audio/typo.wav');
        widget.audio.hapticLight();
        setState(() {
          _feedbackText = 'Almost! Check spelling.';
          _feedbackColor = GlimmerColors.gold;
        });

      case MatchMiss():
        widget.audio.play('audio/reject.wav');
        widget.audio.hapticLight();
        _controller.clear();
        setState(() {
          _combo = 0;
          _feedbackText = 'Miss — try another or Skip (-3s O₂)';
          _feedbackColor = GlimmerColors.coral;
        });
    }
  }

  void _skipPrompt() {
    if (_finished) return;
    widget.audio.play('audio/tap.wav');
    _outcomes.add(PromptOutcome(prompt: _prompt, timedOut: false));
    _controller.clear();
    final nextAir = (_oxygen - 3).clamp(0, _maxOxygen);
    if (nextAir <= 0) {
      _onOxygenDepleted();
      return;
    }
    setState(() {
      _oxygen = nextAir;
      _combo = 0;
      _index += 1;
      _activeClue = null;
      _feedbackText = 'Skipped (-3s O₂)';
      _feedbackColor = GlimmerColors.sky;
    });
  }

  void _usePing() {
    if (_finished || _pingsLeft <= 0) return;
    widget.audio.play('audio/bubble.wav');
    setState(() {
      _pingsLeft -= 1;
      _activeClue = SonarHintEngine.generate(
        _prompt,
        revealLastLetter: _activeClue != null,
      );
    });
  }

  Future<void> _onOxygenDepleted() async {
    _timer?.cancel();
    widget.audio.play('audio/timeout.wav');
    widget.audio.hapticMedium();
    final canRevive = !_reviveUsed && await widget.ads.isRewardedReady();
    if (!mounted) return;
    setState(() {
      _oxygen = 0;
      _finished = true;
      _reviveReady = canRevive;
    });
  }

  Future<void> _reviveWithAd() async {
    await widget.ads.showRewarded(
      onRewardEarned: () {
        if (!mounted) return;
        setState(() {
          _reviveUsed = true;
          _reviveReady = false;
          _finished = false;
          _oxygen = 15;
          _feedbackText = '+15s Emergency Oxygen!';
          _feedbackColor = GlimmerColors.cyanBright;
        });
        _startClock();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _focusNode.requestFocus();
        });
      },
    );
  }

  Future<void> _finishAndShowResults() async {
    widget.audio.play('audio/results.wav');
    final beforeIds = ReefDiscovery.catalog
        .where((d) => d.isUnlocked(widget.progress))
        .map((d) => d.id)
        .toSet();

    final hits = _outcomes.where((o) => o.isHit).length;
    await widget.progress.recordSonarRush(
      score: _score,
      hits: hits,
      outcomes: _outcomes,
    );

    final newDiscoveries = ReefDiscovery.catalog
        .where(
          (d) => !beforeIds.contains(d.id) && d.isUnlocked(widget.progress),
        )
        .toList();

    final summary = DiveSummary(
      mode: DiveMode.sonarRush,
      setId: 'sonar_rush',
      title: 'Sonar Rush Blitz',
      totalScore: _score,
      maxScore: max(_score, 500),
      comboBonus: _comboBonus,
      bestCombo: _bestCombo,
      outcomes: List.unmodifiable(_outcomes),
      completedAt: DateTime.now(),
    );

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

  @override
  Widget build(BuildContext context) {
    final depth = _score * 10;
    final fraction = (_oxygen / _maxOxygen).clamp(0.0, 1.0);

    return Scaffold(
      body: OceanScene(
        depthMeters: depth,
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
                    const GlowPill(
                      icon: Icons.bolt_rounded,
                      label: 'SONAR RUSH',
                      color: GlimmerColors.coral,
                    ),
                    const Spacer(),
                    GlowPill(
                      label: '$_score pts',
                      color: GlimmerColors.gold,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: fraction,
                    minHeight: 12,
                    backgroundColor:
                        GlimmerColors.abyss.withValues(alpha: 0.72),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _oxygen <= 10
                          ? GlimmerColors.coral
                          : GlimmerColors.cyanBright,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$_oxygen s O₂ tank',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _oxygen <= 10
                            ? GlimmerColors.coral
                            : GlimmerColors.foam,
                      ),
                    ),
                    Text(
                      '${_outcomes.where((o) => o.isHit).length} hits • $depth m',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: GlimmerColors.sky,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: SingleChildScrollView(
                    child: _finished
                        ? AbyssGlassCard(
                            elevatedGlow: true,
                            accentColor: GlimmerColors.coral,
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              children: [
                                const SonarHalo(
                                  size: 106,
                                  color: GlimmerColors.coral,
                                  child: AppIconMedallion(
                                    size: 78,
                                    borderColor: GlimmerColors.coral,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Oxygen Tank Empty!',
                                  style:
                                      Theme.of(context).textTheme.headlineSmall,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'You reached $depth m ($_score pts) with ${_outcomes.where((o) => o.isHit).length} answers.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: GlimmerColors.sky,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                if (_reviveReady) ...[
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      onPressed: _reviveWithAd,
                                      icon: const Icon(
                                        Icons.play_circle_outline_rounded,
                                      ),
                                      label: const Text(
                                        'Watch Ad for +15s Emergency O₂',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                ],
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: _finishAndShowResults,
                                    child: const Text('See Blitz Results'),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Center(
                                child: SonarHalo(
                                  size: 98,
                                  color: GlimmerColors.coral,
                                  child: AppIconMedallion(
                                    size: 72,
                                    borderColor: GlimmerColors.coral,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              AbyssGlassCard(
                                elevatedGlow: true,
                                accentColor: GlimmerColors.coral,
                                padding: const EdgeInsets.all(18),
                                child: Column(
                                  children: [
                                    GlowPill(
                                      label: _prompt.theme.toUpperCase(),
                                      color: GlimmerColors.coral,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      _prompt.text,
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall,
                                    ),
                                  ],
                                ),
                              ),
                              if (_activeClue != null) ...[
                                const SizedBox(height: 10),
                                AbyssGlassCard(
                                  accentColor: _activeClue!.targetTier.color,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  child: Text(
                                    'Ping: ${_activeClue!.summary}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: GlimmerColors.ice,
                                    ),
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
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: _feedbackColor,
                                    ),
                                  ),
                                ),
                              TextField(
                                controller: _controller,
                                focusNode: _focusNode,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _submit(),
                                decoration: InputDecoration(
                                  hintText: 'Type fast — rare hits add more O₂…',
                                  filled: true,
                                  fillColor: GlimmerColors.abyss
                                      .withValues(alpha: 0.85),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(18),
                                    borderSide: const BorderSide(
                                      color: GlimmerColors.coral,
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
                                  OutlinedButton(
                                    onPressed: _skipPrompt,
                                    child: const Text('Skip (-3s)'),
                                  ),
                                  const SizedBox(width: 8),
                                  if (_pingsLeft > 0) ...[
                                    OutlinedButton(
                                      onPressed: _usePing,
                                      child: Text('Ping ($_pingsLeft)'),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: _submit,
                                      child: const Text('Submit'),
                                    ),
                                  ),
                                ],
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
