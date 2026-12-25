import 'package:flutter/material.dart';
import '../ui/theme.dart';

enum Tier {
  bubble,
  herring,
  shoal,
  pearl,
  abyssal,
  gem;

  String get label => switch (this) {
        Tier.bubble => 'Common',
        Tier.herring => 'Decoy',
        Tier.shoal => 'Masked',
        Tier.pearl => 'Cipher',
        Tier.abyssal => 'Phantom',
        Tier.gem => 'Apex Key',
      };

  int get points => switch (this) {
        Tier.bubble => 10,
        Tier.herring => 15,
        Tier.shoal => 30,
        Tier.pearl => 60,
        Tier.abyssal => 85,
        Tier.gem => 100,
      };

  int get blocks => points * 10;

  IconData get icon => switch (this) {
        Tier.bubble => Icons.circle_outlined,
        Tier.herring => Icons.warning_amber_rounded,
        Tier.shoal => Icons.visibility_off_rounded,
        Tier.pearl => Icons.enhanced_encryption_rounded,
        Tier.abyssal => Icons.auto_fix_high_rounded,
        Tier.gem => Icons.vpn_key_rounded,
      };

  String get audioAsset => switch (this) {
        Tier.bubble => 'audio/tier_1.wav',
        Tier.herring => 'audio/tier_2.wav',
        Tier.shoal => 'audio/tier_3.wav',
        Tier.pearl => 'audio/tier_4.wav',
        Tier.abyssal => 'audio/tier_5.wav',
        Tier.gem => 'audio/tier_6.wav',
      };

  Color get color => switch (this) {
        Tier.bubble => VaultColors.cyanPulse,
        Tier.herring => VaultColors.coral,
        Tier.shoal => VaultColors.slateLight,
        Tier.pearl => VaultColors.magenta,
        Tier.abyssal => VaultColors.violet,
        Tier.gem => VaultColors.gold,
      };

  static Tier? fromKey(String key) => switch (key.toLowerCase()) {
        'common' || 'bubble' => Tier.bubble,
        'decoy' || 'herring' => Tier.herring,
        'masked' || 'shoal' => Tier.shoal,
        'cipher' || 'pearl' => Tier.pearl,
        'phantom' || 'abyssal' => Tier.abyssal,
        'apex' || 'gem' => Tier.gem,
        _ => null,
      };
}

class SecurityLayer {
  final String name;
  final String description;
  final int minBlocks;
  final Color topColor;
  final Color bottomColor;
  final Color accent;

  const SecurityLayer({
    required this.name,
    required this.description,
    required this.minBlocks,
    required this.topColor,
    required this.bottomColor,
    required this.accent,
  });

  static const List<SecurityLayer> layers = [
    SecurityLayer(
      name: 'Sector 01 • Outer Grid',
      description: 'Public signal relay near the archive entry',
      minBlocks: 0,
      topColor: Color(0xFF0A2A3B),
      bottomColor: Color(0xFF050A14),
      accent: VaultColors.emerald,
    ),
    SecurityLayer(
      name: 'Sector 02 • Firewall',
      description: 'Filtered prompts with decoy traffic',
      minBlocks: 400,
      topColor: Color(0xFF0D2246),
      bottomColor: Color(0xFF050A14),
      accent: VaultColors.cyanPulse,
    ),
    SecurityLayer(
      name: 'Sector 03 • Subnet',
      description: 'Hidden relays unlocked by clever answers',
      minBlocks: 1200,
      topColor: Color(0xFF1A1847),
      bottomColor: Color(0xFF060A16),
      accent: VaultColors.violet,
    ),
    SecurityLayer(
      name: 'Sector 04 • Core Relay',
      description: 'High-clearance encrypted trivia nodes',
      minBlocks: 2400,
      topColor: Color(0xFF2B1245),
      bottomColor: Color(0xFF070814),
      accent: VaultColors.magenta,
    ),
    SecurityLayer(
      name: 'Sector 05 • Black Box',
      description: 'Phantom-grade archive vaults',
      minBlocks: 3800,
      topColor: Color(0xFF34142E),
      bottomColor: Color(0xFF06070F),
      accent: VaultColors.coral,
    ),
    SecurityLayer(
      name: 'Sector 06 • Apex Vault',
      description: 'Maximum cryptographic clearance reached',
      minBlocks: 5200,
      topColor: Color(0xFF2D220D),
      bottomColor: Color(0xFF05070D),
      accent: VaultColors.gold,
    ),
  ];

  static SecurityLayer forBlocks(int blocks) {
    SecurityLayer current = layers.first;
    for (final z in layers) {
      if (blocks >= z.minBlocks) {
        current = z;
      }
    }
    return current;
  }

  static String runSummaryTitle(int score) {
    if (score >= 550) return 'Apex Vault Breached!';
    if (score >= 350) return 'Phantom Clearance';
    if (score >= 180) return 'Cipher Decoded';
    if (score > 0) return 'Signal Locked In';
    return 'Outer Grid Active';
  }
}
