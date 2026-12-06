import 'content.dart';
import 'tiers.dart';

enum DiveMode {
  daily,
  archive,
  endless,
  theme,
  sonarRush,
}

class PromptOutcome {
  final PromptItem prompt;
  final String? userAnswer;
  final AnswerEntry? matchedEntry;
  final bool timedOut;

  const PromptOutcome({
    required this.prompt,
    this.userAnswer,
    this.matchedEntry,
    this.timedOut = false,
  });

  int get points => matchedEntry?.tier.points ?? 0;
  Tier? get tier => matchedEntry?.tier;
  bool get isHit => matchedEntry != null;
}

class DiveSummary {
  final DiveMode mode;
  final String setId;
  final String title;
  final int totalScore;
  final int maxScore;
  final int comboBonus;
  final int bestCombo;
  final List<PromptOutcome> outcomes;
  final DateTime completedAt;

  const DiveSummary({
    required this.mode,
    required this.setId,
    required this.title,
    required this.totalScore,
    required this.maxScore,
    this.comboBonus = 0,
    this.bestCombo = 0,
    required this.outcomes,
    required this.completedAt,
  });

  int get depthMeters => totalScore * 10;
  int get hitsCount => outcomes.where((o) => o.isHit).length;
  int get gemsCount => outcomes.where((o) => o.tier == Tier.gem).length;

  /// Generates a clean Wordle-style emoji dive card for clipboard sharing.
  String buildShareText() {
    final icons = outcomes.map((o) {
      return switch (o.tier) {
        Tier.gem => '💎',
        Tier.abyssal => '🟣',
        Tier.pearl => '🔮',
        Tier.shoal => '🐟',
        Tier.herring => '🦐',
        Tier.bubble => '🫧',
        null => '⬛',
      };
    }).join('');
    final zone = OceanZone.forDepth(depthMeters).name;
    return 'Krakion — $title\n'
        '$depthMeters m ($totalScore pts) • $zone\n'
        '$icons';
  }
}
