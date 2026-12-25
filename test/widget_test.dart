import 'package:flutter_test/flutter_test.dart';
import 'package:neon_vault/core/content.dart';
import 'package:neon_vault/core/discoveries.dart';
import 'package:neon_vault/core/matcher.dart';
import 'package:neon_vault/core/normalize.dart';
import 'package:neon_vault/core/session.dart';
import 'package:neon_vault/core/tiers.dart';
import 'package:neon_vault/data/content_loader.dart';
import 'package:neon_vault/data/progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('normalizeAnswer strips articles, diacritics, and punctuation', () {
    expect(normalizeAnswer('  The Kākāpō! '), 'kakapo');
    expect(normalizeAnswer("Pallas's Cat"), 'pallass cat');
  });

  test('AnswerMatcher matches exact, alias, plural, and typo', () {
    final prompt = PromptItem.fromJson({
      'id': 'n-cat',
      'theme': 'nature',
      'text': 'Name a species of wild cat.',
      'gem': 'Margay|Tree Ocelot',
      'fact': 'Test fact',
      'tiers': {
        'common': 'Tiger; Lion',
        'masked': 'Ocelot',
      },
    });
    const matcher = AnswerMatcher();

    final apexHit = matcher.match(prompt, 'tree ocelot');
    expect(apexHit, isA<MatchHit>());
    expect((apexHit as MatchHit).entry.tier, Tier.gem);

    final pluralHit = matcher.match(prompt, 'tigers');
    expect(pluralHit, isA<MatchHit>());
    expect((pluralHit as MatchHit).entry.tier, Tier.bubble);

    final fuzzyHit = matcher.match(prompt, 'ocelots');
    expect(fuzzyHit, isA<MatchHit>());
    expect((fuzzyHit as MatchHit).entry.tier, Tier.shoal);

    final miss = matcher.match(prompt, 'elephant');
    expect(miss, isA<MatchMiss>());
  });

  test('ContentLibrary loads original Neon Vault sets and prompts cleanly',
      () async {
    final library = await ContentLibrary.load();
    expect(library.manifest.daily.length, 40);
    expect(library.manifest.endless.length, 12);
    expect(library.manifest.themes.length, 7);
    expect(library.promptsById.length, 98);
    expect(library.dailyPromptsForIndex(0).length, 7);
    expect(library.endlessPromptsForIndex(0).length, 7);
  });

  test('TraceHintEngine generates non-spoiler masked clues', () {
    final prompt = PromptItem.fromJson({
      'id': 't-hint',
      'theme': 'tech',
      'text': 'Name a programming language.',
      'gem': 'Prolog',
      'fact': 'Fact',
      'tiers': {
        'phantom': 'Haskell',
        'common': 'Python',
      },
    });

    final trace1 = TraceHintEngine.generate(prompt);
    expect(trace1.targetTier, Tier.abyssal);
    expect(trace1.letterCount, 7);
    expect(trace1.maskedPattern.startsWith('H '), isTrue);
    expect(trace1.maskedPattern.contains('_'), isTrue);

    final trace2 = TraceHintEngine.generate(prompt, revealLastLetter: true);
    expect(trace2.targetTier, Tier.gem);
    expect(trace2.maskedPattern, 'P _ _ _ _ G');
  });

  test('CipherRank, VaultRelic, and ProgressStore track progression & Blitz',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final progress = ProgressStore(prefs);

    expect(CipherRank.forXp(progress.totalXp).title, 'Signal Rookie');
    expect(VaultRelic.unlockedCount(progress), 0);

    final prompt = PromptItem.fromJson({
      'id': 'p1',
      'theme': 'tech',
      'text': 'Test',
      'gem': 'Prolog',
      'fact': 'Fact',
      'tiers': {'common': 'Python'},
    });

    await progress.recordOverclockRush(
      score: 260,
      hits: 5,
      outcomes: [
        PromptOutcome(
          prompt: prompt,
          userAnswer: 'Prolog',
          matchedEntry: prompt.gem,
        ),
      ],
    );

    expect(progress.bestRushScore, 260);
    expect(progress.bestRushHits, 5);
    expect(progress.totalXp, 260);
    expect(progress.totalApexAllModes, 1);
    expect(VaultRelic.unlockedCount(progress), greaterThanOrEqualTo(4));

    final summary = DiveSummary(
      mode: DiveMode.sonarRush,
      setId: 'overclock_blitz',
      title: 'Overclock Blitz',
      totalScore: 260,
      maxScore: 500,
      outcomes: [
        PromptOutcome(
          prompt: prompt,
          userAnswer: 'Prolog',
          matchedEntry: prompt.gem,
        ),
      ],
      completedAt: DateTime(2026, 12, 25),
    );
    expect(summary.buildShareText(), contains('🔑'));
    expect(summary.buildShareText(), contains('2600 blk'));
  });
}
