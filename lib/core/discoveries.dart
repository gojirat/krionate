import 'package:flutter/material.dart';
import '../data/progress.dart';
import '../ui/theme.dart';
import 'content.dart';
import 'tiers.dart';

class CipherRank {
  final String title;
  final int minXp;
  final Color color;
  final IconData icon;

  const CipherRank({
    required this.title,
    required this.minXp,
    required this.color,
    required this.icon,
  });

  static const List<CipherRank> all = [
    CipherRank(
      title: 'Signal Rookie',
      minXp: 0,
      color: VaultColors.emerald,
      icon: Icons.sensors_rounded,
    ),
    CipherRank(
      title: 'Packet Runner',
      minXp: 500,
      color: VaultColors.cyanPulse,
      icon: Icons.bolt_rounded,
    ),
    CipherRank(
      title: 'Firewall Breaker',
      minXp: 1500,
      color: VaultColors.coral,
      icon: Icons.shield_rounded,
    ),
    CipherRank(
      title: 'Cipher Architect',
      minXp: 3500,
      color: VaultColors.violet,
      icon: Icons.memory_rounded,
    ),
    CipherRank(
      title: 'Phantom Ghost',
      minXp: 7000,
      color: VaultColors.magenta,
      icon: Icons.auto_fix_high_rounded,
    ),
    CipherRank(
      title: 'Apex Mastermind',
      minXp: 12000,
      color: VaultColors.gold,
      icon: Icons.vpn_key_rounded,
    ),
  ];

  static CipherRank forXp(int xp) {
    CipherRank current = all.first;
    for (final rank in all) {
      if (xp >= rank.minXp) current = rank;
    }
    return current;
  }

  static CipherRank? nextForXp(int xp) {
    for (final rank in all) {
      if (xp < rank.minXp) return rank;
    }
    return null;
  }
}

class VaultRelic {
  final String id;
  final String name;
  final String zoneLabel;
  final String lore;
  final String requirementText;
  final IconData icon;
  final Color accentColor;
  final bool Function(ProgressStore progress) isUnlocked;

  const VaultRelic({
    required this.id,
    required this.name,
    required this.zoneLabel,
    required this.lore,
    required this.requirementText,
    required this.icon,
    required this.accentColor,
    required this.isUnlocked,
  });

  static final List<VaultRelic> catalog = [
    VaultRelic(
      id: 'pulse_chip',
      name: 'Pulse Keychip',
      zoneLabel: 'Sector 01 • Outer Grid',
      lore: 'A starter relay chip issued on your first completed run.',
      requirementText: 'Complete 1 run',
      icon: Icons.developer_board_rounded,
      accentColor: VaultColors.emerald,
      isUnlocked: (p) => p.totalRunsCompleted >= 1 || p.bestRushScore > 0,
    ),
    VaultRelic(
      id: 'firewall_shard',
      name: 'Firewall Shard',
      zoneLabel: 'Sector 02 • 1,000 blk',
      lore: 'Crystallized code broken off the second perimeter gate.',
      requirementText: 'Reach 1,000 blk in any run',
      icon: Icons.shield_moon_rounded,
      accentColor: VaultColors.cyanPulse,
      isUnlocked: (p) => p.deepestBlocks >= 1000,
    ),
    VaultRelic(
      id: 'cipher_lens',
      name: 'Cipher Prism',
      zoneLabel: 'Rare Signal',
      lore: 'Bends common guesses aside to spotlight obscure answers.',
      requirementText: 'Land 3 Cipher, Phantom, or Apex answers',
      icon: Icons.filter_tilt_shift_rounded,
      accentColor: VaultColors.gold,
      isUnlocked: (p) => p.rareHitsCount >= 3,
    ),
    VaultRelic(
      id: 'subnet_node',
      name: 'Subnet Core',
      zoneLabel: 'Sector 03 • 2,000 blk',
      lore: 'Hums with encrypted packets buried deep below the grid.',
      requirementText: 'Reach 2,000 blk in any run',
      icon: Icons.hub_rounded,
      accentColor: VaultColors.violet,
      isUnlocked: (p) => p.deepestBlocks >= 2000,
    ),
    VaultRelic(
      id: 'streak_beacon',
      name: 'Echo Beacon',
      zoneLabel: 'Daily Signal',
      lore: 'Stays lit for runners who check in on consecutive days.',
      requirementText: 'Reach a 2-day Daily Vault streak',
      icon: Icons.wifi_tethering_rounded,
      accentColor: VaultColors.mint,
      isUnlocked: (p) => p.bestStreak >= 2,
    ),
    VaultRelic(
      id: 'relay_ring',
      name: 'Relay Gyroscope',
      zoneLabel: 'Sector 04 • 3,000 blk',
      lore: 'Stabilizes high-pressure decoding runs in the core relay.',
      requirementText: 'Reach 3,000 blk in any run',
      icon: Icons.radar_rounded,
      accentColor: VaultColors.cyanPulse,
      isUnlocked: (p) => p.deepestBlocks >= 3000,
    ),
    VaultRelic(
      id: 'overclock_cell',
      name: 'Overclock Cell',
      zoneLabel: 'Overclock Blitz',
      lore: 'High-discharge battery awarded for rapid-fire mastery.',
      requirementText: 'Score 200+ pts in Overclock Blitz',
      icon: Icons.electric_bolt_rounded,
      accentColor: VaultColors.coral,
      isUnlocked: (p) => p.bestRushScore >= 200,
    ),
    VaultRelic(
      id: 'apex_key',
      name: 'Apex Master Key',
      zoneLabel: 'Apex Rarity',
      lore: 'Forged when you uncover your very first 100-point Apex Key.',
      requirementText: 'Unlock your first Apex Key (+100 pts)',
      icon: Icons.vpn_key_rounded,
      accentColor: VaultColors.gold,
      isUnlocked: (p) => p.totalApexAllModes >= 1,
    ),
    VaultRelic(
      id: 'phantom_drive',
      name: 'Phantom Drive',
      zoneLabel: 'Sector 05 • 4,000 blk',
      lore: 'Stores unindexed knowledge pulled from black-box vaults.',
      requirementText: 'Reach 4,000 blk in any run',
      icon: Icons.sd_storage_rounded,
      accentColor: VaultColors.magenta,
      isUnlocked: (p) => p.deepestBlocks >= 4000,
    ),
    VaultRelic(
      id: 'archive_compass',
      name: 'Archive Compass',
      zoneLabel: 'Sector Explorer',
      lore: 'Maps connections across every branch of the Vault Atlas.',
      requirementText: 'Complete 5 different vault sets',
      icon: Icons.explore_rounded,
      accentColor: VaultColors.emerald,
      isUnlocked: (p) => p.totalRunsCompleted >= 5,
    ),
    VaultRelic(
      id: 'blackbox_cube',
      name: 'Obsidian Cube',
      zoneLabel: 'Sector 06 • 5,000 blk',
      lore: 'An ultra-rare relic reserved for top-clearance runners.',
      requirementText: 'Reach 5,000 blk in any run',
      icon: Icons.view_in_ar_rounded,
      accentColor: VaultColors.gold,
      isUnlocked: (p) => p.deepestBlocks >= 5000,
    ),
    VaultRelic(
      id: 'chrono_anchor',
      name: 'Chrono Token',
      zoneLabel: 'Veteran Runner',
      lore: 'Awarded to dedicated players holding a full-week streak.',
      requirementText: 'Reach a 7-day Daily Vault streak',
      icon: Icons.verified_rounded,
      accentColor: VaultColors.amber,
      isUnlocked: (p) => p.bestStreak >= 7,
    ),
  ];

  static int unlockedCount(ProgressStore progress) =>
      catalog.where((d) => d.isUnlocked(progress)).length;
}

class TraceClue {
  final Tier targetTier;
  final String maskedPattern;
  final int letterCount;
  final int wordCount;

  const TraceClue({
    required this.targetTier,
    required this.maskedPattern,
    required this.letterCount,
    required this.wordCount,
  });

  String get summary =>
      '${targetTier.label} (+${targetTier.points} pts) • $maskedPattern ($letterCount letters${wordCount > 1 ? ', $wordCount words' : ''})';
}

/// Generates non-spoiler Signal Trace clues for rare answers in a prompt.
class TraceHintEngine {
  static TraceClue generate(PromptItem prompt, {bool revealLastLetter = false}) {
    final target = _pickTarget(prompt, preferApex: revealLastLetter);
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

    return TraceClue(
      targetTier: target.tier,
      maskedPattern: maskedWords,
      letterCount: letterCount,
      wordCount: words.length,
    );
  }

  static AnswerEntry _pickTarget(PromptItem prompt, {required bool preferApex}) {
    if (preferApex) return prompt.gem;
    for (final tier in const [Tier.abyssal, Tier.pearl, Tier.shoal]) {
      final list = prompt.tiers[tier];
      if (list != null && list.isNotEmpty) {
        return list.first;
      }
    }
    return prompt.gem;
  }
}
