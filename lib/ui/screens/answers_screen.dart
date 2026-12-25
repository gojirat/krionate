import 'package:flutter/material.dart';
import '../../core/content.dart';
import '../../core/tiers.dart';
import '../theme.dart';
import '../vault_scene.dart';
import '../widgets/vault_widgets.dart';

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
      body: VaultScene(
        blocks: 2600,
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
                              color: VaultColors.emerald,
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
                      VaultGlassCard(
                        accentColor: VaultColors.emerald,
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.person_rounded,
                              color: VaultColors.emerald,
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
      child: VaultGlassCard(
        accentColor: tier.color,
        elevatedGlow: elevated,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TierBadgeIcon(tier: tier, size: 30),
                const SizedBox(width: 10),
                Text(
                  tier.label,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: tier.color,
                      ),
                ),
                const Spacer(),
                SignalPill(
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
                  color: VaultColors.slateLight,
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
