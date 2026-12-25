import 'package:flutter/material.dart';
import '../../app/audio_service.dart';
import '../../data/progress.dart';
import '../theme.dart';
import '../vault_scene.dart';
import '../widgets/vault_widgets.dart';

class WardrobeScreen extends StatelessWidget {
  final ProgressStore progress;
  final AudioService audio;

  const WardrobeScreen({
    super.key,
    required this.progress,
    required this.audio,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: VaultScene(
        blocks: 1600,
        child: SafeArea(
          child: AnimatedBuilder(
            animation: progress,
            builder: (context, _) {
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 16, 8),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Emblem Rings',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const Spacer(),
                        SignalPill(
                          icon: Icons.local_fire_department_rounded,
                          label: 'Best ${progress.bestStreak}d',
                          color: VaultColors.gold,
                        ),
                      ],
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 18),
                    child: Text(
                      'Keep your Daily Vault streak alive to unlock neon aura rings around your VaultKey emblem.',
                      style: TextStyle(
                        color: VaultColors.slateLight,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: GridView.count(
                      padding: const EdgeInsets.all(16),
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.85,
                      children: [
                        for (final theme in EmblemTheme.values)
                          _EmblemCard(
                            theme: theme,
                            unlocked: progress.isEmblemUnlocked(theme),
                            selected: progress.selectedEmblem == theme,
                            onTap: () {
                              if (!progress.isEmblemUnlocked(theme)) return;
                              audio.play('audio/tap.wav');
                              progress.selectEmblem(theme);
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _EmblemCard extends StatelessWidget {
  final EmblemTheme theme;
  final bool unlocked;
  final bool selected;
  final VoidCallback onTap;

  const _EmblemCard({
    required this.theme,
    required this.unlocked,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return VaultGlassCard(
      elevatedGlow: selected,
      accentColor: selected
          ? VaultColors.gold
          : (unlocked ? theme.auraColor : VaultColors.slateLight),
      padding: const EdgeInsets.all(12),
      onTap: unlocked ? onTap : null,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Opacity(
            opacity: unlocked ? 1.0 : 0.35,
            child: VaultEmblem(
              size: 76,
              borderColor: theme.auraColor,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            theme.label,
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          SignalPill(
            label: selected
                ? 'Equipped'
                : unlocked
                    ? 'Tap to equip'
                    : '${theme.requiredStreak}-day streak',
            color: selected
                ? VaultColors.gold
                : unlocked
                    ? theme.auraColor
                    : VaultColors.slateLight,
          ),
        ],
      ),
    );
  }
}
