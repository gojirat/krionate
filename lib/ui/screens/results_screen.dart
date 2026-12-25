import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/review_manager.dart';
import '../../core/discoveries.dart';
import '../../core/session.dart';
import '../../core/tiers.dart';
import '../theme.dart';
import '../vault_scene.dart';
import '../widgets/vault_widgets.dart';
import 'answers_screen.dart';

class ResultsScreen extends StatefulWidget {
  final DiveSummary summary;
  final int totalRunsCompleted;
  final ReviewManager? reviews;
  final List<VaultRelic> newRelics;

  const ResultsScreen({
    super.key,
    required this.summary,
    this.totalRunsCompleted = 0,
    this.reviews,
    this.newRelics = const [],
  });

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 1200), () {
        if (!mounted) return;
        widget.reviews?.maybeRequestReview(
          totalDivesCompleted: widget.totalRunsCompleted,
          lastScore: widget.summary.totalScore,
        );
      });
    });
  }

  Future<void> _copyShareCard() async {
    await Clipboard.setData(
      ClipboardData(text: widget.summary.buildShareText()),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Result card copied to clipboard — ready to share!'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final summary = widget.summary;
    final layer = SecurityLayer.forBlocks(summary.blocks);
    final title = summary.mode == DiveMode.sonarRush
        ? (summary.totalScore >= 300
            ? 'Overclock Mastered!'
            : summary.totalScore > 0
                ? 'Overclock Blitz Complete'
                : 'Charge Depleted')
        : SecurityLayer.runSummaryTitle(summary.totalScore);

    return Scaffold(
      body: VaultScene(
        blocks: summary.blocks,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 12, 6),
                child: Row(
                  children: [
                    SignalPill(
                      icon: summary.mode == DiveMode.sonarRush
                          ? Icons.electric_bolt_rounded
                          : Icons.vpn_key_rounded,
                      label: summary.title,
                      color: VaultColors.emerald,
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  children: [
                    VaultGlassCard(
                      elevatedGlow: true,
                      accentColor: summary.totalScore >= 350
                          ? VaultColors.gold
                          : VaultColors.emerald,
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          CipherHalo(
                            size: 122,
                            color: summary.totalScore > 0
                                ? VaultColors.gold
                                : VaultColors.coral,
                            child: VaultEmblem(
                              size: 90,
                              borderColor: summary.totalScore > 0
                                  ? VaultColors.gold
                                  : VaultColors.coral,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            title,
                            style: Theme.of(context).textTheme.headlineSmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${summary.blocks} blk',
                            style: const TextStyle(
                              fontFamily: 'Fredoka',
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                              color: VaultColors.gold,
                              height: 1.05,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            summary.mode == DiveMode.sonarRush
                                ? '${summary.totalScore} pts • ${summary.hitsCount} keys cracked'
                                : '${summary.totalScore} / ${summary.maxScore} pts • ${summary.hitsCount}/${summary.outcomes.length} hits',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: VaultColors.mint,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: [
                              SignalPill(
                                icon: Icons.layers_rounded,
                                label: layer.name,
                                color: layer.accent,
                              ),
                              if (summary.comboBonus > 0)
                                SignalPill(
                                  icon: Icons.bolt_rounded,
                                  label: '+${summary.comboBonus} chain pts',
                                  color: VaultColors.amber,
                                ),
                              if (summary.apexCount > 0)
                                SignalPill(
                                  icon: Icons.vpn_key_rounded,
                                  label:
                                      '${summary.apexCount} Apex Key${summary.apexCount > 1 ? 's' : ''}',
                                  color: VaultColors.gold,
                                ),
                            ],
                          ),
                          if (summary.outcomes.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    VaultColors.voidBg.withValues(alpha: 0.72),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: VaultColors.emerald
                                      .withValues(alpha: 0.25),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (final o in summary.outcomes.take(12))
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 3,
                                      ),
                                      child: Container(
                                        width: 14,
                                        height: 14,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: o.tier?.color ??
                                              VaultColors.slateLight
                                                  .withValues(alpha: 0.22),
                                          boxShadow: o.tier == Tier.gem
                                              ? [
                                                  BoxShadow(
                                                    color: VaultColors.gold
                                                        .withValues(alpha: 0.6),
                                                    blurRadius: 6,
                                                  ),
                                                ]
                                              : null,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _copyShareCard,
                                  icon: const Icon(
                                    Icons.ios_share_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Copy Card'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => Navigator.pop(context),
                                  icon: const Icon(
                                    Icons.home_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Vault Hub'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (widget.newRelics.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        'New Vault Relics Unlocked!',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: VaultColors.gold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      for (final relic in widget.newRelics)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: VaultGlassCard(
                            elevatedGlow: true,
                            accentColor: relic.accentColor,
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Container(
                                  width: 54,
                                  height: 54,
                                  decoration: BoxDecoration(
                                    color: relic.accentColor
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: relic.accentColor
                                          .withValues(alpha: 0.55),
                                    ),
                                  ),
                                  child: Icon(
                                    relic.icon,
                                    color: relic.accentColor,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'UNLOCKED • ${relic.zoneLabel.toUpperCase()}',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.0,
                                          color: relic.accentColor,
                                        ),
                                      ),
                                      Text(
                                        relic.name,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        relic.lore,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: VaultColors.slateLight,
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
                    const SizedBox(height: 16),
                    Text(
                      'Node Breakdown (Tap to Inspect Keys)',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    for (var i = 0; i < summary.outcomes.length; i++)
                      _OutcomeCard(
                        index: i + 1,
                        outcome: summary.outcomes[i],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OutcomeCard extends StatelessWidget {
  final int index;
  final PromptOutcome outcome;

  const _OutcomeCard({
    required this.index,
    required this.outcome,
  });

  @override
  Widget build(BuildContext context) {
    final tier = outcome.tier;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: VaultGlassCard(
        accentColor: tier?.color ?? VaultColors.coral,
        padding: const EdgeInsets.all(14),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AnswersScreen(
                prompt: outcome.prompt,
                userAnswer: outcome.userAnswer,
              ),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: (tier?.color ?? VaultColors.violet)
                      .withValues(alpha: 0.24),
                  child: Text(
                    '$index',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: tier?.color ?? VaultColors.ice,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    outcome.prompt.text,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (tier != null) ...[
                  const SizedBox(width: 8),
                  TierBadgeIcon(tier: tier, size: 28),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    outcome.isHit
                        ? '${outcome.matchedEntry!.display} (${tier!.label})'
                        : (outcome.timedOut ? 'Timed out' : 'Skipped'),
                    style: TextStyle(
                      color: tier?.color ?? VaultColors.coral,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  '+${outcome.points} pts',
                  style: TextStyle(
                    color: tier?.color ?? VaultColors.slateLight,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Apex Key: ${outcome.prompt.gem.display} — ${outcome.prompt.fact}',
              style: const TextStyle(
                fontSize: 12,
                color: VaultColors.slateLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
