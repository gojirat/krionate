import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/review_manager.dart';
import '../../core/discoveries.dart';
import '../../core/session.dart';
import '../../core/tiers.dart';
import '../ocean_scene.dart';
import '../theme.dart';
import '../widgets/abyss_widgets.dart';
import 'answers_screen.dart';

class ResultsScreen extends StatefulWidget {
  final DiveSummary summary;
  final int totalDivesCompleted;
  final ReviewManager? reviews;
  final List<ReefDiscovery> newDiscoveries;

  const ResultsScreen({
    super.key,
    required this.summary,
    this.totalDivesCompleted = 0,
    this.reviews,
    this.newDiscoveries = const [],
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
          totalDivesCompleted: widget.totalDivesCompleted,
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
        content: Text('Dive card copied to clipboard — ready to share!'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final summary = widget.summary;
    final zone = OceanZone.forDepth(summary.depthMeters);
    final title = summary.mode == DiveMode.sonarRush
        ? (summary.totalScore >= 300
            ? 'Jetstream Blitz!'
            : summary.totalScore > 0
                ? 'Sonar Rush Complete'
                : 'Out of Oxygen')
        : OceanZone.diveSummaryTitle(summary.totalScore);

    return Scaffold(
      body: OceanScene(
        depthMeters: summary.depthMeters,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 12, 6),
                child: Row(
                  children: [
                    GlowPill(
                      icon: summary.mode == DiveMode.sonarRush
                          ? Icons.bolt_rounded
                          : Icons.scuba_diving_rounded,
                      label: summary.title,
                      color: GlimmerColors.cyanBright,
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
                    AbyssGlassCard(
                      elevatedGlow: true,
                      accentColor: summary.totalScore >= 350
                          ? GlimmerColors.gold
                          : GlimmerColors.cyanBright,
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          SonarHalo(
                            size: 122,
                            color: summary.totalScore > 0
                                ? GlimmerColors.gold
                                : GlimmerColors.coral,
                            child: AppIconMedallion(
                              size: 90,
                              borderColor: summary.totalScore > 0
                                  ? GlimmerColors.gold
                                  : GlimmerColors.coral,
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
                            '${summary.depthMeters} m',
                            style: const TextStyle(
                              fontFamily: 'Fredoka',
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                              color: GlimmerColors.gold,
                              height: 1.05,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            summary.mode == DiveMode.sonarRush
                                ? '${summary.totalScore} pts • ${summary.hitsCount} answers landed'
                                : '${summary.totalScore} / ${summary.maxScore} pts • ${summary.hitsCount}/${summary.outcomes.length} hits',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: GlimmerColors.foam,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: [
                              GlowPill(
                                icon: Icons.layers_rounded,
                                label: zone.name,
                                color: GlimmerColors.cyanBright,
                              ),
                              if (summary.comboBonus > 0)
                                GlowPill(
                                  icon: Icons.bolt_rounded,
                                  label: '+${summary.comboBonus} combo pts',
                                  color: GlimmerColors.amber,
                                ),
                              if (summary.gemsCount > 0)
                                GlowPill(
                                  icon: Icons.diamond_rounded,
                                  label: '${summary.gemsCount} Gem${summary.gemsCount > 1 ? 's' : ''}',
                                  color: GlimmerColors.gold,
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
                                color: GlimmerColors.abyss.withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: GlimmerColors.cyanBright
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
                                              GlimmerColors.sky
                                                  .withValues(alpha: 0.22),
                                          boxShadow: o.tier == Tier.gem
                                              ? [
                                                  BoxShadow(
                                                    color: GlimmerColors.gold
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
                                  icon: const Icon(Icons.ios_share_rounded,
                                      size: 18),
                                  label: const Text('Copy Dive Card'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => Navigator.pop(context),
                                  icon: const Icon(Icons.home_rounded, size: 18),
                                  label: const Text('Surface'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (widget.newDiscoveries.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        'New Reef Discoveries!',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: GlimmerColors.gold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      for (final disc in widget.newDiscoveries)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: AbyssGlassCard(
                            elevatedGlow: true,
                            accentColor: disc.accentColor,
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color:
                                        disc.accentColor.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: disc.accentColor
                                          .withValues(alpha: 0.5),
                                    ),
                                  ),
                                  padding: const EdgeInsets.all(6),
                                  child: Image.asset(
                                    disc.asset,
                                    filterQuality: FilterQuality.none,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'DISCOVERED • ${disc.zoneLabel.toUpperCase()}',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.0,
                                          color: disc.accentColor,
                                        ),
                                      ),
                                      Text(
                                        disc.name,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        disc.lore,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: GlimmerColors.sky,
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
                      'Dive Breakdown (Tap to Explore Answers)',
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
      child: AbyssGlassCard(
        accentColor: tier?.color ?? GlimmerColors.coral,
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
                  backgroundColor:
                      (tier?.color ?? GlimmerColors.oceanBlue).withValues(alpha: 0.25),
                  child: Text(
                    '$index',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: tier?.color ?? GlimmerColors.ice,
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
                  Image.asset(
                    tier.chipAsset,
                    width: 26,
                    height: 26,
                    filterQuality: FilterQuality.none,
                  ),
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
                        : (outcome.timedOut ? 'Out of air' : 'Skipped'),
                    style: TextStyle(
                      color: tier?.color ?? GlimmerColors.coral,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  '+${outcome.points} pts',
                  style: TextStyle(
                    color: tier?.color ?? GlimmerColors.sky,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Gem: ${outcome.prompt.gem.display} — ${outcome.prompt.fact}',
              style: const TextStyle(
                fontSize: 12,
                color: GlimmerColors.sky,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
