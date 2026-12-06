import 'package:flutter/material.dart';
import '../data/progress.dart';
import '../ui/theme.dart';
import 'content.dart';
import 'tiers.dart';

class DiverRank {
  final String title;
  final int minXp;
  final Color color;
  final IconData icon;

  const DiverRank({
    required this.title,
    required this.minXp,
    required this.color,
    required this.icon,
  });

  static const List<DiverRank> all = [
    DiverRank(
      title: 'Surface Scout',
      minXp: 0,
      color: GlimmerColors.cyanBright,
      icon: Icons.sailing_rounded,
    ),
    DiverRank(
      title: 'Sunlit Snorkeler',
      minXp: 500,
      color: GlimmerColors.foam,
      icon: Icons.waves_rounded,
    ),
    DiverRank(
      title: 'Coral Navigator',
      minXp: 1500,
      color: GlimmerColors.coral,
      icon: Icons.explore_rounded,
    ),
    DiverRank(
      title: 'Twilight Explorer',
      minXp: 3500,
      color: GlimmerColors.violet,
      icon: Icons.radar_rounded,
    ),
    DiverRank(
      title: 'Midnight Voyager',
      minXp: 7000,
      color: GlimmerColors.magenta,
      icon: Icons.nights_stay_rounded,
    ),
    DiverRank(
      title: 'Abyssal Legend',
      minXp: 12000,
      color: GlimmerColors.gold,
      icon: Icons.diamond_rounded,
    ),
  ];

  static DiverRank forXp(int xp) {
    DiverRank current = all.first;
    for (final rank in all) {
      if (xp >= rank.minXp) current = rank;
    }
    return current;
  }

  static DiverRank? nextForXp(int xp) {
    for (final rank in all) {
      if (xp < rank.minXp) return rank;
    }
    return null;
  }
}

class ReefDiscovery {
  final String id;
  final String name;
  final String zoneLabel;
  final String lore;
  final String requirementText;
  final String asset;
  final Color accentColor;
  final bool Function(ProgressStore progress) isUnlocked;

  const ReefDiscovery({
    required this.id,
    required this.name,
    required this.zoneLabel,
    required this.lore,
    required this.requirementText,
    required this.asset,
    required this.accentColor,
    required this.isUnlocked,
  });

  static final List<ReefDiscovery> catalog = [
    ReefDiscovery(
      id: 'clownfish',
      name: 'Coral Clownfish',
      zoneLabel: 'Sunlit Zone',
      lore: 'Darting between anemones, it greets every diver on their first plunge.',
      requirementText: 'Complete 1 dive',
      asset: 'assets/art/creatures/fish_clown.png',
      accentColor: GlimmerColors.amber,
      isUnlocked: (p) => p.totalDivesCompleted >= 1 || p.bestRushScore > 0,
    ),
    ReefDiscovery(
      id: 'turtle',
      name: 'Sunlit Sea Turtle',
      zoneLabel: 'Reef Zone • 1,000 m',
      lore: 'Glides effortlessly through calm currents using magnetic ocean maps.',
      requirementText: 'Reach 1,000 m in any dive',
      asset: 'assets/art/creatures/turtle.png',
      accentColor: GlimmerColors.cyanBright,
      isUnlocked: (p) => p.deepestMeters >= 1000,
    ),
    ReefDiscovery(
      id: 'angelfish',
      name: 'Gilded Angelfish',
      zoneLabel: 'Reef Zone',
      lore: 'Drawn to rare trivia answers that sparkle beyond common guesses.',
      requirementText: 'Land 3 Pearl, Abyssal, or Gem answers',
      asset: 'assets/art/creatures/fish_angel.png',
      accentColor: GlimmerColors.gold,
      isUnlocked: (p) => p.rareHitsCount >= 3,
    ),
    ReefDiscovery(
      id: 'pink_jelly',
      name: 'Prism Jellyfish',
      zoneLabel: 'Twilight Zone • 2,000 m',
      lore: 'Pulses with soft neon light where sunlight begins to fade.',
      requirementText: 'Reach 2,000 m in any dive',
      asset: 'assets/art/creatures/jelly_pink.png',
      accentColor: GlimmerColors.magenta,
      isUnlocked: (p) => p.deepestMeters >= 2000,
    ),
    ReefDiscovery(
      id: 'shell_relic',
      name: 'Whispering Conch',
      zoneLabel: 'Daily Current',
      lore: 'Carries echoes of consecutive daily expeditions across the tide.',
      requirementText: 'Reach a 2-day Daily Dive streak',
      asset: 'assets/art/decor/shell_a.png',
      accentColor: GlimmerColors.foam,
      isUnlocked: (p) => p.bestStreak >= 2,
    ),
    ReefDiscovery(
      id: 'manta',
      name: 'Phantom Manta',
      zoneLabel: 'Twilight Zone • 3,000 m',
      lore: 'Sweeps silently over abyssal canyons in search of obscure knowledge.',
      requirementText: 'Reach 3,000 m in any dive',
      asset: 'assets/art/creatures/manta.png',
      accentColor: GlimmerColors.sky,
      isUnlocked: (p) => p.deepestMeters >= 3000,
    ),
    ReefDiscovery(
      id: 'rush_shark',
      name: 'Jetstream Shark',
      zoneLabel: 'Sonar Rush Blitz',
      lore: 'Only appears to divers who thrive under rapid-fire oxygen pressure.',
      requirementText: 'Score 200+ pts in Sonar Rush',
      asset: 'assets/art/creatures/shark.png',
      accentColor: GlimmerColors.coral,
      isUnlocked: (p) => p.bestRushScore >= 200,
    ),
    ReefDiscovery(
      id: 'crystal',
      name: 'Abyssal Gem Crystal',
      zoneLabel: 'Gem Rarity',
      lore: 'Crystallizes whenever Pip uncovers the rarest possible Gem answer.',
      requirementText: 'Discover your first Gem (+100 pts)',
      asset: 'assets/art/decor/crystal.png',
      accentColor: GlimmerColors.gold,
      isUnlocked: (p) => p.totalGemsAllModes >= 1,
    ),
    ReefDiscovery(
      id: 'violet_jelly',
      name: 'Midnight Medusa',
      zoneLabel: 'Midnight Zone • 4,000 m',
      lore: 'Its violet tendrils illuminate sunken trivia vaults four kilometers down.',
      requirementText: 'Reach 4,000 m in any dive',
      asset: 'assets/art/creatures/jelly_violet.png',
      accentColor: GlimmerColors.violet,
      isUnlocked: (p) => p.deepestMeters >= 4000,
    ),
    ReefDiscovery(
      id: 'sunken_ruins',
      name: 'Sunken Archway',
      zoneLabel: 'Atlas Explorer',
      lore: 'Ancient reef pillars carved by scholars who mastered many themes.',
      requirementText: 'Complete 5 different dive sets',
      asset: 'assets/art/decor/ruins.png',
      accentColor: GlimmerColors.cyanBright,
      isUnlocked: (p) => p.totalDivesCompleted >= 5,
    ),
    ReefDiscovery(
      id: 'treasure_chest',
      name: 'Trench Treasure Chest',
      zoneLabel: 'Abyssal Zone • 5,000 m',
      lore: 'A legendary vault unlocked only by the deepest word-trivia divers.',
      requirementText: 'Reach 5,000 m in any dive',
      asset: 'assets/art/decor/treasure_chest.png',
      accentColor: GlimmerColors.gold,
      isUnlocked: (p) => p.deepestMeters >= 5000,
    ),
    ReefDiscovery(
      id: 'sunken_anchor',
      name: 'Captain\'s Anchor',
      zoneLabel: 'Veteran Diver',
      lore: 'Forged for divers who return to the deep day after day.',
      requirementText: 'Reach a 7-day Daily Dive streak',
      asset: 'assets/art/decor/anchor.png',
      accentColor: GlimmerColors.amber,
      isUnlocked: (p) => p.bestStreak >= 7,
    ),
  ];

  static int unlockedCount(ProgressStore progress) =>
      catalog.where((d) => d.isUnlocked(progress)).length;
}

class SonarPingClue {
  final Tier targetTier;
  final String maskedPattern;
  final int letterCount;
  final int wordCount;

  const SonarPingClue({
    required this.targetTier,
    required this.maskedPattern,
    required this.letterCount,
    required this.wordCount,
  });

  String get summary =>
      '${targetTier.label} (+${targetTier.points} pts) • $maskedPattern ($letterCount letters${wordCount > 1 ? ', $wordCount words' : ''})';
}

/// Generates non-spoiler Sonar Ping clues for rare answers in a prompt.
class SonarHintEngine {
  static SonarPingClue generate(PromptItem prompt, {bool revealLastLetter = false}) {
    final target = _pickTarget(prompt, preferGem: revealLastLetter);
    final display = target.display.trim();
    final words = display.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final letterCount = display.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').length;

    final maskedWords = words.map((word) {
      final chars = word.split('');
      if (chars.length <= 2) {
        return '${chars.first}${'_' * (chars.length - 1)}';
      }
      final buffer = StringBuffer();
      for (var i = 0; i < chars.length; i++) {
        final ch = chars[i];
        final isAlphaNum = RegExp(r'[A-Za-z0-9]').hasMatch(ch);
        if (!isAlphaNum) {
          buffer.write(ch);
        } else if (i == 0 || (revealLastLetter && i == chars.length - 1)) {
          buffer.write(ch.toUpperCase());
        } else {
          buffer.write('_');
        }
        if (i < chars.length - 1) buffer.write(' ');
      }
      return buffer.toString();
    }).join('   ');

    return SonarPingClue(
      targetTier: target.tier,
      maskedPattern: maskedWords,
      letterCount: letterCount,
      wordCount: words.length,
    );
  }

  static AnswerEntry _pickTarget(PromptItem prompt, {required bool preferGem}) {
    if (preferGem) return prompt.gem;
    for (final tier in const [Tier.abyssal, Tier.pearl, Tier.shoal]) {
      final list = prompt.tiers[tier];
      if (list != null && list.isNotEmpty) {
        return list.first;
      }
    }
    return prompt.gem;
  }
}
