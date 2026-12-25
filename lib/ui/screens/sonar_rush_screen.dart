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
import '../theme.dart';
import '../vault_scene.dart';
import '../widgets/vault_widgets.dart';
import 'results_screen.dart';

/// Fast-paced 60-second Overclock Blitz survival mode.
/// Rarer answers recharge more CPU clock seconds (+2s Common up to +10s Apex).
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
  static const int _startingCharge = 60;
  static const int _maxCharge = 75;

  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final _matcher = const AnswerMatcher();
  late final List<PromptItem> _deck;

  int _index = 0;
  int _charge = _startingCharge;
  int _score = 0;
  int _combo = 0;
  int _bestCombo = 0;
  int _comboBonus = 0;
  int _tracesLeft = 2;
  bool _finished = false;
  bool _reviveUsed = false;
  bool _reviveReady = false;

  Timer? _timer;
  TraceClue? _activeClue;
  String? _feedbackText;
  Color _feedbackColor = VaultColors.emerald;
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
      if (_charge > 1) {
        setState(() => _charge -= 1);
        if (_charge <= 8) {
          widget.audio.play('audio/tick.wav');
        }
      } else {
        _onClockDepleted();
      }
    });
  }

  int _chargeGainForTier(Tier tier) => switch (tier) {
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
        final timeGain = _chargeGainForTier(entry.tier);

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
          _charge = (_charge + timeGain).clamp(0, _maxCharge);
          _index += 1;
          _activeClue = null;
          _feedbackText = wasFuzzy
              ? '"${entry.display}" • +${entry.tier.points} pts & +${timeGain}s!'
              : '${entry.tier.label}! +${entry.tier.points} pts & +${timeGain}s!';
          _feedbackColor = entry.tier.color;
        });

      case MatchTypoHint():
        widget.audio.play('audio/typo.wav');
        widget.audio.hapticLight();
        setState(() {
          _feedbackText = 'Almost! Check spelling.';
          _feedbackColor = VaultColors.gold;
        });

      case MatchMiss():
        widget.audio.play('audio/reject.wav');
        widget.audio.hapticLight();
        _controller.clear();
        setState(() {
          _combo = 0;
          _feedbackText = 'Miss — try another or Skip (-3s)';
          _feedbackColor = VaultColors.coral;
        });
    }
  }

  void _skipPrompt() {
    if (_finished) return;
    widget.audio.play('audio/tap.wav');
    _outcomes.add(PromptOutcome(prompt: _prompt, timedOut: false));
    _controller.clear();
    final nextCharge = (_charge - 3).clamp(0, _maxCharge);
    if (nextCharge <= 0) {
      _onClockDepleted();
      return;
    }
    setState(() {
      _charge = nextCharge;
      _combo = 0;
      _index += 1;
      _activeClue = null;
      _feedbackText = 'Skipped (-3s)';
      _feedbackColor = VaultColors.slateLight;
    });
  }

  void _useTrace() {
    if (_finished || _tracesLeft <= 0) return;
    widget.audio.play('audio/bubble.wav');
    setState(() {
      _tracesLeft -= 1;
      _activeClue = TraceHintEngine.generate(
        _prompt,
        revealLastLetter: _activeClue != null,
      );
    });
  }

  Future<void> _onClockDepleted() async {
    _timer?.cancel();
    widget.audio.play('audio/timeout.wav');
    widget.audio.hapticMedium();
    final canRevive = !_reviveUsed && await widget.ads.isRewardedReady();
    if (!mounted) return;
    setState(() {
      _charge = 0;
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
          _charge = 15;
          _feedbackText = '+15s Emergency Charge!';
          _feedbackColor = VaultColors.emerald;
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
    final beforeIds = VaultRelic.catalog
        .where((d) => d.isUnlocked(widget.progress))
        .map((d) => d.id)
        .toSet();

    final hits = _outcomes.where((o) => o.isHit).length;
    await widget.progress.recordOverclockRush(
      score: _score,
      hits: hits,
      outcomes: _outcomes,
    );

    final newRelics = VaultRelic.catalog
        .where(
          (d) => !beforeIds.contains(d.id) && d.isUnlocked(widget.progress),
        )
        .toList();

    final summary = DiveSummary(
      mode: DiveMode.sonarRush,
      setId: 'overclock_blitz',
      title: 'Overclock Blitz',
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
          totalRunsCompleted: widget.progress.totalRunsCompleted,
          reviews: widget.reviews,
          newRelics: newRelics,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final blocks = _score * 10;
    final fraction = (_charge / _maxCharge).clamp(0.0, 1.0);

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
                    const SignalPill(
                      icon: Icons.electric_bolt_rounded,
                      label: 'OVERCLOCK BLITZ',
                      color: VaultColors.coral,
                    ),
                    const Spacer(),
                    SignalPill(
                      label: '$_score pts',
                      color: VaultColors.gold,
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
                        VaultColors.voidBg.withValues(alpha: 0.78),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _charge <= 10 ? VaultColors.coral : VaultColors.emerald,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$_charge s CPU charge',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color:
                            _charge <= 10 ? VaultColors.coral : VaultColors.mint,
                      ),
                    ),
                    Text(
                      '${_outcomes.where((o) => o.isHit).length} hits • $blocks blk',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: VaultColors.slateLight,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: SingleChildScrollView(
                    child: _finished
                        ? VaultGlassCard(
                            elevatedGlow: true,
                            accentColor: VaultColors.coral,
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              children: [
                                const CipherHalo(
                                  size: 106,
                                  color: VaultColors.coral,
                                  child: VaultEmblem(
                                    size: 78,
                                    borderColor: VaultColors.coral,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'CPU Charge Depleted!',
                                  style:
                                      Theme.of(context).textTheme.headlineSmall,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Decrypted $blocks blk ($_score pts) with ${_outcomes.where((o) => o.isHit).length} keys.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: VaultColors.slateLight,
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
                                        'Watch Ad for +15s Emergency Charge',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                ],
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: _finishAndShowResults,
                                    child: const Text('See Blitz Summary'),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Center(
                                child: CipherHalo(
                                  size: 98,
                                  color: VaultColors.coral,
                                  child: VaultEmblem(
                                    size: 72,
                                    borderColor: VaultColors.coral,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              VaultGlassCard(
                                elevatedGlow: true,
                                accentColor: VaultColors.coral,
                                padding: const EdgeInsets.all(18),
                                child: Column(
                                  children: [
                                    SignalPill(
                                      label: _prompt.theme.toUpperCase(),
                                      color: VaultColors.coral,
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
                                VaultGlassCard(
                                  accentColor: _activeClue!.targetTier.color,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  child: Text(
                                    'Trace: ${_activeClue!.summary}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: VaultColors.ice,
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
                                  hintText: 'Decode fast — rare hits add time…',
                                  filled: true,
                                  fillColor: VaultColors.voidBg
                                      .withValues(alpha: 0.88),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(18),
                                    borderSide: const BorderSide(
                                      color: VaultColors.coral,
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
                                  OutlinedButton(
                                    onPressed: _skipPrompt,
                                    child: const Text('Skip (-3s)'),
                                  ),
                                  const SizedBox(width: 8),
                                  if (_tracesLeft > 0) ...[
                                    OutlinedButton(
                                      onPressed: _useTrace,
                                      child: Text('Trace ($_tracesLeft)'),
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
