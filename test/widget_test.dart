import 'package:flutter_test/flutter_test.dart';
import 'package:glimmer_deep/core/content.dart';
import 'package:glimmer_deep/core/discoveries.dart';
import 'package:glimmer_deep/core/matcher.dart';
import 'package:glimmer_deep/core/normalize.dart';
import 'package:glimmer_deep/core/session.dart';
import 'package:glimmer_deep/core/tiers.dart';
import 'package:glimmer_deep/data/content_loader.dart';
import 'package:glimmer_deep/data/progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('normalizeAnswer strips articles, diacritics, and punctuation', () {
    expect(normalizeAnswer('  The Kākāpō! '), 'kakapo');
    expect(normalizeAnswer("Pallas's Cat"), 'pallass cat');
  });

  test('AnswerMatcher matches exact, alias, plural, and typo', () {
    final prompt = PromptItem.fromJson({
      'id': 'n-wild-cats',
      'theme': 'nature',
      'text': 'Name a species of wild cat.',
      'gem': "Pallas's cat|Pallas cat|manul",
      'fact': 'Test fact',
      'tiers': {
        'bubble': 'Tiger; Lion',
        'shoal': 'Cheetah',
      },
    });
    const matcher = AnswerMatcher();

    final gemHit = matcher.match(prompt, 'manul');
    expect(gemHit, isA<MatchHit>());
    expect((gemHit as MatchHit).entry.tier, Tier.gem);

    final pluralHit = matcher.match(prompt, 'tigers');
    expect(pluralHit, isA<MatchHit>());
    expect((pluralHit as MatchHit).entry.tier, Tier.bubble);

    final fuzzyHit = matcher.match(prompt, 'cheetahs');
    expect(fuzzyHit, isA<MatchHit>());
    expect((fuzzyHit as MatchHit).entry.tier, Tier.shoal);

    final miss = matcher.match(prompt, 'elephant');
    expect(miss, isA<MatchMiss>());
  });

  test('ContentLibrary loads bundled sets and prompts cleanly', () async {
    final library = await ContentLibrary.load();
    expect(library.manifest.daily.length, 115);
    expect(library.manifest.endless.length, 23);
    expect(library.manifest.themes.length, 7);
    expect(library.dailyPromptsForIndex(0).length, 7);
    expect(library.endlessPromptsForIndex(0).length, 7);
  });

  test('SonarHintEngine generates non-spoiler masked clues', () {
    final prompt = PromptItem.fromJson({
      'id': 'test-hint',
      'theme': 'nature',
      'text': 'Name a wild cat.',
      'gem': 'Ocelot',
      'fact': 'Fact',
      'tiers': {
        'abyssal': 'Caracal',
        'bubble': 'Lion',
      },
    });

    final ping1 = SonarHintEngine.generate(prompt);
    expect(ping1.targetTier, Tier.abyssal);
    expect(ping1.letterCount, 7);
    expect(ping1.maskedPattern.startsWith('C '), isTrue);
    expect(ping1.maskedPattern.contains('_'), isTrue);

    final ping2 = SonarHintEngine.generate(prompt, revealLastLetter: true);
    expect(ping2.targetTier, Tier.gem);
    expect(ping2.maskedPattern, 'O _ _ _ _ T');
  });

  test('DiverRank, ReefDiscovery, and ProgressStore track progression & Rush',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final progress = ProgressStore(prefs);

    expect(DiverRank.forXp(progress.totalXp).title, 'Surface Scout');
    expect(ReefDiscovery.unlockedCount(progress), 0);

    final prompt = PromptItem.fromJson({
      'id': 'p1',
      'theme': 'nature',
      'text': 'Test',
      'gem': 'Narwhal',
      'fact': 'Fact',
      'tiers': {'bubble': 'Shark'},
    });

    await progress.recordSonarRush(
      score: 260,
      hits: 5,
      outcomes: [
        PromptOutcome(prompt: prompt, userAnswer: 'Narwhal', matchedEntry: prompt.gem),
      ],
    );

    expect(progress.bestRushScore, 260);
    expect(progress.bestRushHits, 5);
    expect(progress.totalXp, 260);
    expect(progress.totalGemsAllModes, 1);
    expect(ReefDiscovery.unlockedCount(progress), greaterThanOrEqualTo(4));

    final summary = DiveSummary(
      mode: DiveMode.sonarRush,
      setId: 'sonar_rush',
      title: 'Sonar Rush Blitz',
      totalScore: 260,
      maxScore: 500,
      outcomes: [
        PromptOutcome(prompt: prompt, userAnswer: 'Narwhal', matchedEntry: prompt.gem),
      ],
      completedAt: DateTime(2026, 12, 6),
    );
    expect(summary.buildShareText(), contains('💎'));
    expect(summary.buildShareText(), contains('2600 m'));
  });
}
