import 'package:flutter/material.dart';
import '../../core/content.dart';
import '../../core/tiers.dart';
import '../ocean_scene.dart';
import '../theme.dart';
import '../widgets/abyss_widgets.dart';

class AnswersScreen extends StatelessWidget {
  final PromptItem prompt;
  final String? userAnswer;

  const AnswersScreen({
    super.key,
    required this.prompt,
    this.userAnswer,
  });

  @override
  Widget build(BuildContext context) {
    final orderedTiers = [
      Tier.abyssal,
      Tier.pearl,
      Tier.shoal,
      Tier.herring,
      Tier.bubble,
    ];

    return Scaffold(
      body: OceanScene(
        depthMeters: 2400,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            prompt.theme.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 11,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w800,
                              color: GlimmerColors.cyanBright,
                            ),
                          ),
                          Text(
                            prompt.text,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  children: [
                    if (userAnswer != null && userAnswer!.isNotEmpty) ...[
                      AbyssGlassCard(
                        accentColor: GlimmerColors.cyanBright,
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.person_rounded,
                              color: GlimmerColors.cyanBright,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Your answer: $userAnswer',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    _TierSection(
                      tier: Tier.gem,
                      entries: [prompt.gem],
                      subtitle: prompt.fact.isNotEmpty ? prompt.fact : null,
                      elevated: true,
                    ),
                    for (final tier in orderedTiers)
                      if ((prompt.tiers[tier] ?? const []).isNotEmpty)
                        _TierSection(
                          tier: tier,
                          entries: prompt.tiers[tier]!,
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

class _TierSection extends StatelessWidget {
  final Tier tier;
  final List<AnswerEntry> entries;
  final String? subtitle;
  final bool elevated;

  const _TierSection({
    required this.tier,
    required this.entries,
    this.subtitle,
    this.elevated = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AbyssGlassCard(
        accentColor: tier.color,
        elevatedGlow: elevated,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Image.asset(
                  tier.chipAsset,
                  width: 28,
                  height: 28,
                  filterQuality: FilterQuality.none,
                ),
                const SizedBox(width: 10),
                Text(
                  tier.label,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: tier.color,
                      ),
                ),
                const Spacer(),
                GlowPill(
                  label: '+${tier.points} pts',
                  color: tier.color,
                ),
              ],
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                style: const TextStyle(
                  fontSize: 13,
                  color: GlimmerColors.sky,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in entries)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: tier.color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: tier.color.withValues(alpha: 0.42),
                      ),
                    ),
                    child: Text(
                      e.display,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
